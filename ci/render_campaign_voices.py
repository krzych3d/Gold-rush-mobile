"""Render authored campaign pages offline with Piper and package one ZIP per chapter/language."""

import argparse
from collections import defaultdict
from concurrent.futures import ProcessPoolExecutor, ThreadPoolExecutor
from dataclasses import dataclass
from hashlib import sha256
import json
from pathlib import Path
import subprocess
import zipfile

import numpy as np
import onnxruntime as ort
from piper import PiperConfig, PiperVoice, SynthesisConfig


VOICE_REVISION = "7d1912925c997866f80a3948d2122926c87a6058"
SAMPLE_RATE = 22050
POLISH_LOW = "pl_PL-darkman-medium"
POLISH_HIGH = "pl_PL-gosia-medium"
ENGLISH = "en_US-libritts-high"


@dataclass(frozen=True)
class Voice:
    model: str
    speaker: str = ""
    semitones: float = 0.0
    length: float = 1.0


CAST = {
    "pl": {
        "Narrator": Voice(POLISH_LOW, semitones=-0.4, length=1.06),
        "Thorgar": Voice(POLISH_LOW, semitones=-3.0, length=1.08),
        "Borin": Voice(POLISH_LOW, semitones=1.8, length=0.94),
        "Eira": Voice(POLISH_HIGH, semitones=2.5, length=1.06),
        "Rikk": Voice(POLISH_LOW, semitones=4.5, length=0.88),
        "Nix": Voice(POLISH_HIGH, semitones=-1.7, length=0.92),
        "King": Voice(POLISH_LOW, semitones=-4.1, length=1.14),
        "Guard": Voice(POLISH_LOW, semitones=-1.1, length=0.94),
        "Stranger": Voice(POLISH_HIGH, semitones=-3.0, length=1.10),
        "Echo": Voice(POLISH_LOW, semitones=-3.6, length=1.13),
    },
    "en": {
        "Narrator": Voice(ENGLISH, "p922", -0.4, 1.02),
        "Thorgar": Voice(ENGLISH, "p4535", -2.0, 1.02),
        "Borin": Voice(ENGLISH, "p1638", 0.7, 0.94),
        "Eira": Voice(ENGLISH, "p3922", 2.0, 1.04),
        "Rikk": Voice(ENGLISH, "p6701", 2.0, 0.88),
        "Nix": Voice(ENGLISH, "p3615", -0.5, 0.92),
        "King": Voice(ENGLISH, "p8848", -2.0, 1.10),
        "Guard": Voice(ENGLISH, "p2531", -0.5, 0.94),
        "Stranger": Voice(ENGLISH, "p6544", -1.6, 1.05),
        "Echo": Voice(ENGLISH, "p4535", -3.6, 1.10),
    },
}
ALIASES = {
    "Kronikarz": "Narrator",
    "Strażnik": "Guard", "Kapłan": "Guard", "Priest": "Guard",
    "Ostatni król": "King", "Last King": "King",
    "Król bez twarzy": "King", "Faceless King": "King",
    "Nieznajoma": "Stranger", "Kupczyni": "Stranger", "Merchant": "Stranger",
    "Głos": "Echo", "Voice": "Echo", "Głos z prasy": "Echo", "Voice from the press": "Echo",
}


def split_cast(text: str, language: str) -> list[tuple[Voice, str]]:
    cast = CAST[language]
    parts = []
    for raw in text.splitlines():
        line = raw.strip()
        if not line:
            continue
        name, colon, words = line.partition(":")
        role = ALIASES.get(name, name)
        if colon and role in cast and words.strip():
            parts.append((cast[role], words.strip()))
        else:
            parts.append((cast["Narrator"], line))
    return parts


def clip_key(voice: Voice, text: str) -> str:
    return sha256(f"{VOICE_REVISION}\n{voice}\n{text}".encode()).hexdigest()


def render_batch(model: str, items: list, models_dir: Path, cache: Path) -> int:
    options = ort.SessionOptions()
    options.intra_op_num_threads = 1
    options.inter_op_num_threads = 1
    model_path = models_dir / f"{model}.onnx"
    config = PiperConfig.from_dict(json.loads(model_path.with_suffix(".onnx.json").read_text()))
    session = ort.InferenceSession(str(model_path), sess_options=options, providers=["CPUExecutionProvider"])
    engine = PiperVoice(session, config)
    for voice, text, digest in items:
        pitch = 2.0 ** (voice.semitones / 12.0)
        speaker = config.speaker_id_map[voice.speaker] if voice.speaker else None
        synthesis = SynthesisConfig(speaker_id=speaker, length_scale=voice.length * pitch)
        utterance = []
        for chunk in engine.synthesize(text, synthesis):
            wave = chunk.audio_float_array
            if wave.size == 0:
                continue
            step = chunk.sample_rate * pitch / SAMPLE_RATE
            utterance.append(np.interp(np.arange(0, wave.size, step), np.arange(wave.size), wave))
            utterance.append(np.zeros(round(SAMPLE_RATE * 0.12)))
        if not utterance:
            raise ValueError(f"Piper produced no speech for {model}: {text[:80]}")
        samples = np.concatenate(utterance)
        active = samples[np.abs(samples) > 0.025]
        if active.size == 0:
            raise ValueError(f"Piper produced silence for {model}: {text[:80]}")
        rms = np.sqrt(np.mean(active ** 2))
        gain = min(0.93 / np.max(np.abs(samples)), 0.16 / rms)
        clip = cache / digest
        temporary = clip.with_suffix(".tmp")
        temporary.write_bytes((samples * gain * 32767).astype("<i2").tobytes())
        temporary.replace(clip)
    return len(items)


def render_pack(chapter: dict, cache: Path, output: Path) -> tuple[int, int]:
    name = f"{chapter['id']}-{chapter['language']}.zip"
    stage = output / (name + ".tmp")
    frames = 0
    silence = bytes(round(SAMPLE_RATE * 0.16) * 2)
    pages = list(dict.fromkeys(chapter["pages"]))
    with zipfile.ZipFile(stage, "w", compression=zipfile.ZIP_STORED) as pack:
        for page in pages:
            segments = split_cast(page, chapter["language"])
            pcm = silence.join((cache / clip_key(voice, text)).read_bytes() for voice, text in segments)
            frames += len(pcm) // 2
            mp3 = subprocess.run(
                ["ffmpeg", "-hide_banner", "-loglevel", "error", "-f", "s16le", "-ac", "1",
                 "-ar", str(SAMPLE_RATE), "-i", "pipe:0", "-af", "highpass=f=65",
                 "-c:a", "libmp3lame", "-b:a", "24k", "-f", "mp3", "pipe:1"],
                input=pcm, stdout=subprocess.PIPE, check=True,
            ).stdout
            info = zipfile.ZipInfo(sha256(page.encode()).hexdigest() + ".mp3")
            pack.writestr(info, mp3)
    stage.replace(output / name)
    return len(pages), round(frames / SAMPLE_RATE)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("plan", type=Path)
    parser.add_argument("models", type=Path)
    parser.add_argument("cache", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--workers", type=int, default=6)
    args = parser.parse_args()
    if args.workers < 1:
        parser.error("--workers must be at least one")
    args.cache.mkdir(parents=True, exist_ok=True)
    args.output.mkdir(parents=True, exist_ok=True)
    chapters = json.loads(args.plan.read_text())
    to_render: dict[str, list] = defaultdict(list)
    visited = set()
    for chapter in chapters:
        for page in chapter["pages"]:
            for voice, words in split_cast(page, chapter["language"]):
                digest = clip_key(voice, words)
                if digest not in visited and not (args.cache / digest).is_file():
                    to_render[voice.model].append((voice, words, digest))
                visited.add(digest)
    print(f"Rendering {sum(map(len, to_render.values()))} spoken parts for {len(chapters)} packs.", flush=True)
    with ProcessPoolExecutor(max_workers=args.workers) as pool:
        futures = [
            pool.submit(render_batch, model, parts[start:start + 28], args.models, args.cache)
            for model, parts in to_render.items()
            for start in range(0, len(parts), 28)
        ]
        for future in futures:
            print(f"Synthesized {future.result()} parts.", flush=True)
    with ThreadPoolExecutor(max_workers=args.workers) as pool:
        results = list(pool.map(lambda chapter: render_pack(chapter, args.cache, args.output), chapters))
    print(f"Packaged {sum(pages for pages, _ in results)} spoken pages "
          f"({sum(seconds for _, seconds in results)} seconds).")


if __name__ == "__main__":
    main()
