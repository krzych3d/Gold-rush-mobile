"""Render authored campaign pages offline with Piper and package one ZIP per chapter/language."""

import argparse
from collections import defaultdict
from concurrent.futures import ProcessPoolExecutor, ThreadPoolExecutor
from dataclasses import dataclass, replace
from hashlib import sha256
import json
from pathlib import Path
import re
import unicodedata
import subprocess
import tempfile
import zipfile

VOICE_REVISION = "7d1912925c997866f80a3948d2122926c87a6058"
RENDER_REVISION = "temperament-v3"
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
    pause: float = 0.12
    level: float = 1.0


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
        "Ka'Zareth": Voice(POLISH_LOW, semitones=-2.2, length=1.16),
        "Nema": Voice(POLISH_HIGH, semitones=-2.9, length=1.03),
        "Aelirya": Voice(POLISH_HIGH, semitones=-0.1, length=0.98),
        "Mila": Voice(POLISH_HIGH, semitones=1.6, length=0.88),
        "Mother": Voice(POLISH_HIGH, semitones=-3.7, length=1.12),
        "Noonwraith": Voice(POLISH_HIGH, semitones=-1.6, length=1.20),
        "Nameless": Voice(POLISH_LOW, semitones=-4.5, length=1.14),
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
        "Ka'Zareth": Voice(ENGLISH, "p922", -2.6, 1.13),
        "Nema": Voice(ENGLISH, "p6544", -2.2, 0.96),
        "Aelirya": Voice(ENGLISH, "p3922", -0.5, 0.97),
        "Mila": Voice(ENGLISH, "p3615", 1.7, 0.89),
        "Mother": Voice(ENGLISH, "p6544", -3.1, 1.13),
        "Noonwraith": Voice(ENGLISH, "p3922", -1.7, 1.19),
        "Nameless": Voice(ENGLISH, "p8848", -3.2, 1.13),
    },
}
ALIASES = {
    "Kronikarz": "Narrator",
    "Jaruna": "Mother", "Matka": "Mother",
    "Południca": "Noonwraith", "Bezimienny": "Nameless", "Nameless One": "Nameless", "The Nameless One": "Nameless",
    "Strażnik": "Guard", "Kapłan": "Guard", "Priest": "Guard",
    "Ostatni król": "King", "Last King": "King",
    "Król bez twarzy": "King", "Faceless King": "King",
    "Nieznajoma": "Stranger", "Kupczyni": "Stranger", "Merchant": "Stranger",
    "Głos": "Echo", "Voice": "Echo", "Głos z prasy": "Echo", "Voice from the press": "Echo",
}


# Preserve the original page for ZIP lookup; normalize only the spoken content.
def normalize_speech(text: str) -> str:
    text = unicodedata.normalize("NFC", text)
    text = text.translate(str.maketrans({
        "«": "", "»": "", "‹": "", "›": "", '"': "", "„": "", "“": "",
        "”": "", "‟": "", "〝": "", "〞": "", "<": "", ">": "",
        "★": " ", "☆": " ", "•": " ", "◆": " ", "◇": " ",
        "…": "...", "–": ", ", "—": ", ", "−": "-",
        "\u200b": "", "\ufeff": "", "\u00a0": " ",
    }))
    # English contractions/possessives must retain their apostrophes.
    text = re.sub(r"(?<=\w)[‘’](?=\w)", "'", text)
    text = text.replace("‘", "").replace("’", "").replace("‚", "")
    text = re.sub(r"\.{3,}\s*$", ".", text)
    text = re.sub(r"\.{3,}", ", ", text)
    text = re.sub(r"\s+", " ", text)
    text = re.sub(r"\s+([,.!?;:])", r"\1", text)
    text = re.sub(r",\s*,+", ",", text)
    text = re.sub(r"([!?])\.", r"\1", text)
    return text.strip(" ,")


# Small prosody changes keep the same actor recognizable. They are not a
# substitute for a human actor or an emotion-conditioned neural model.
# Values: semitone offset, relative length, trailing pause, relative volume.
MOODS = {
    "neutral": (0.0, 1.00, 0.16, 1.00),
    "grief": (-0.8, 1.16, 0.35, 0.82),
    "tension": (-0.3, 1.08, 0.26, 0.90),
    "urgent": (0.8, 0.89, 0.22, 1.12),
    "question": (0.35, 1.04, 0.24, 0.98),
    "reassure": (-0.2, 1.09, 0.27, 0.88),
    "defiant": (0.65, 0.94, 0.24, 1.09),
    "relief": (0.5, 1.06, 0.26, 0.94),
}
# The same cue produces a restrained answer from the clerk, a clipped
# reaction from Nema, or a more animated one from Rikk. Slower is not always
# sadder: each actor keeps their own base register, attack and rhythms.
TEMPERAMENT = {
    # pitch range, pace response, pause bias, volume response
    "Narrator": (0.73, 0.84, 0.025, 0.78),
    "Thorgar": (0.64, 0.86, 0.065, 0.71),
    "Borin": (0.93, 1.08, -0.015, 0.95),
    "Eira": (1.21, 1.09, 0.038, 0.89),
    "Rikk": (1.35, 1.18, -0.015, 1.17),
    "Nix": (0.85, 1.03, 0.050, 0.83),
    "Ka'Zareth": (0.53, 0.83, 0.075, 0.62),
    "Nema": (0.87, 1.17, -0.010, 1.04),
    "Aelirya": (1.09, 1.09, 0.025, 1.02),
    "Nameless": (0.51, 0.92, 0.090, 0.68),
    "Mother": (0.73, 1.05, 0.060, 0.82),
}
GRIEF = {
    "pl": ("miało ich uwolnić", "nie chciałem", "nie chciałam", "wybacz", "przepraszam",
           "moja wina", "nie żyje", "umarła", "umarł", "pogrzeb", "ostatni raz"),
    "en": ("supposed to free them", "meant to free them", "forgive me", "i'm sorry",
           "my fault", "is dead", "funeral", "last time", "never meant"),
}
TENSION = {
    "pl": ("szept", "cisza", "milczy", "nie ruszaj", "nie odwracaj", "boję się",
           "nie widzi ciał", "nie ma ciał", "nieznajoma", "ciemność"),
    "en": ("whisper", "silence", "silent", "don't move", "don't turn",
           "i'm afraid", "no bodies", "sees no bodies", "darkness"),
}


REASSURE = {
    "pl": ("jestem z tobą", "nie jesteś sam", "nie jesteś sama", "trzymaj mnie", "oddychaj"),
    "en": ("i am with you", "i'm with you", "you are not alone", "hold my hand", "breathe with me"),
}
DEFIANT = {
    "pl": ("nie oddam", "nie pozwolę", "nie dostaniesz", "nie wydam"),
    "en": ("i will not give", "i will not let", "you don't get to", "i won't give"),
}
RELIEF = {
    "pl": ("udało się", "wróciłeś", "wróciłaś", "nic ci nie jest", "są bezpieczni"),
    "en": ("we made it", "you came back", "you made it", "you're safe", "they are safe"),
}


def mood_for(text: str, language: str) -> str:
    lower = text.casefold()
    if "!" in text:
        return "urgent"
    if any(word in lower for word in GRIEF[language]):
        return "grief"
    if "?" in text:
        return "question"
    for mood, markers in (("reassure", REASSURE), ("defiant", DEFIANT), ("relief", RELIEF), ("tension", TENSION)):
        if any(word in lower for word in markers[language]):
            return mood
    return "neutral"


def expressive_parts(voice: Voice, text: str, language: str, role: str = "Narrator") -> list[tuple[Voice, str]]:
    text = normalize_speech(text)
    if not any(char.isalnum() for char in text):
        return []
    parts = []
    for sentence in re.split(r"(?<=[.!?])\s+", text):
        if not any(char.isalnum() for char in sentence):
            continue
        pitch, speed, pause, level = MOODS[mood_for(sentence, language)]
        range_, response, rest, intensity = TEMPERAMENT.get(role, (1.0, 1.0, 0.0, 1.0))
        style = replace(voice, semitones=round(voice.semitones + pitch * range_, 3),
                        length=round(voice.length * (1.0 + (speed - 1.0) * response), 3),
                        pause=round(max(0.1, pause + rest), 3),
                        level=round(1.0 + (level - 1.0) * intensity, 3))
        if parts and parts[-1][0] == style:
            parts[-1] = (style, parts[-1][1] + " " + sentence)
        else:
            parts.append((style, sentence))
    return parts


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
            parts.extend(expressive_parts(cast[role], words.strip(), language, role))
        else:
            parts.extend(expressive_parts(cast["Narrator"], line, language))
    return parts


def clip_key(voice: Voice, text: str) -> str:
    return sha256(f"{VOICE_REVISION}\n{RENDER_REVISION}\n{voice}\n{text}".encode()).hexdigest()


def render_batch(model: str, items: list, models_dir: Path, cache: Path) -> int:
    import numpy as np
    import onnxruntime as ort
    from piper import PiperConfig, PiperVoice, SynthesisConfig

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
            utterance.append(np.zeros(round(SAMPLE_RATE * voice.pause)))
        if not utterance:
            raise ValueError(f"Piper produced no speech for {model}: {text[:80]}")
        samples = np.concatenate(utterance)
        active = samples[np.abs(samples) > 0.025]
        if active.size == 0:
            raise ValueError(f"Piper produced silence for {model}: {text[:80]}")
        rms = np.sqrt(np.mean(active ** 2))
        gain = min(0.93 / np.max(np.abs(samples)), 0.16 * voice.level / rms)
        clip = cache / digest
        temporary = clip.with_suffix(".tmp")
        temporary.write_bytes((samples * gain * 32767).astype("<i2").tobytes())
        temporary.replace(clip)
    return len(items)


def render_pack(chapter: dict, cache: Path, output: Path) -> tuple[int, int]:
    name = f"{chapter['id']}-{chapter['language']}.zip"
    stage = output / (name + ".tmp")
    frames = 0
    silence = bytes(round(SAMPLE_RATE * 0.06) * 2)
    pages = list(dict.fromkeys(chapter["pages"]))
    with zipfile.ZipFile(stage, "w", compression=zipfile.ZIP_STORED) as pack:
        for page in pages:
            segments = split_cast(page, chapter["language"])
            if not segments:
                raise ValueError(f"No speakable content in {name}: {page[:80]}")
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


def verify_packs(chapters: list, directory: Path) -> int:
    if not chapters:
        raise ValueError("Empty campaign voice plan")
    expected = {}
    for chapter in chapters:
        name = f"{chapter['id']}-{chapter['language']}.zip"
        pages = {sha256(page.encode()).hexdigest() + ".mp3" for page in chapter["pages"]}
        if name in expected or not pages:
            raise ValueError(f"Duplicate or empty campaign chapter in the plan: {name}")
        expected[name] = pages
    found = {path.name for path in directory.glob("*.zip")}
    if found != expected.keys():
        raise ValueError(f"Voice packs missing={sorted(expected.keys() - found)}, extra={sorted(found - expected.keys())}")
    for name, pages in expected.items():
        with zipfile.ZipFile(directory / name) as pack:
            contents = pack.infolist()
            if len(contents) != len(pages) or {item.filename for item in contents} != pages:
                raise ValueError(f"Voice pages do not match the campaign text: {name}")
            if any(item.file_size <= 0 for item in contents) or pack.testzip() is not None:
                raise ValueError(f"Corrupt or empty spoken page: {name}")
    return len(expected)


def self_test() -> None:
    assert normalize_speech("Po drugiej stronie bramy ktoś krzyczy: «Złodziej!».") == "Po drugiej stronie bramy ktoś krzyczy: Złodziej!"
    assert normalize_speech("„Zażółć gęślą jaźń” • ★") == "Zażółć gęślą jaźń"
    assert normalize_speech("Nie… jeszcze — nie.") == "Nie, jeszcze, nie."
    assert normalize_speech("Eira’s coin — don't move!") == "Eira's coin, don't move!"
    assert normalize_speech("<<Złodziej!>>") == "Złodziej!"
    assert split_cast("★ •", "pl") == []
    page = "Rikk: To miało ich uwolnić.\nPo drugiej stronie bramy ktoś krzyczy: «Złodziej!». Nie widzi ciał."
    parts = split_cast(page, "pl")
    assert len(parts) == 3, parts
    assert parts[0][1] == "To miało ich uwolnić."
    assert parts[0][0].length > CAST["pl"]["Rikk"].length
    assert parts[1][0].level > parts[0][0].level
    assert parts[2][0].pause > 0.16
    assert all("«" not in words and "»" not in words for _, words in parts)
    english = split_cast("Rikk: I’m sorry. Run!", "en")
    assert len(english) == 2 and english[0][0].length > english[1][0].length
    for language, dialogue in [
        ("pl", "Ka'Zareth: Wrócę po ciebie.\nNema: Otwórz bramę!"),
        ("en", "Ka'Zareth: I will return for you.\nNema: Open the gate!"),
    ]:
        voices = split_cast(dialogue, language)
        assert len(voices) == 2 and voices[0][1] == dialogue.splitlines()[0].split(": ")[1]
        assert [voice.model for voice, _ in voices] == [CAST[language][role].model for role in ("Ka'Zareth", "Nema")]
        assert voices[0][0].semitones != voices[1][0].semitones and voices[0][0].length > voices[1][0].length
    with tempfile.TemporaryDirectory() as temp:
        path = Path(temp)
        page = "Original page"
        chapters = [{"id": "test", "language": "pl", "pages": [page]}]
        with zipfile.ZipFile(path / "test-pl.zip", "w") as pack:
            pack.writestr(sha256(page.encode()).hexdigest() + ".mp3", b"fixture")
        assert verify_packs(chapters, path) == 1
        try:
            verify_packs([dict(chapters[0], pages=["Edited page"])], path)
        except ValueError:
            pass
        else:
            raise AssertionError("A stale pack was unexpectedly accepted")
    clerk = expressive_parts(CAST["pl"]["Ka'Zareth"], "Stój!", "pl", "Ka'Zareth")[0][0]
    thief = expressive_parts(CAST["pl"]["Rikk"], "Stój!", "pl", "Rikk")[0][0]
    assert clerk.pause > thief.pause and clerk.level < thief.level
    assert split_cast("Jaruna: Oddychaj ze mną.", "pl")[0][1] == "Oddychaj ze mną."
    assert mood_for("They are safe.", "en") == "relief"
    print("Campaign speech normalization, prosody, cast and archive checks PASSED.", flush=True)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--self-test", action="store_true")
    parser.add_argument("--verify-packs", type=Path, help="Verify packs in this directory against the plan")
    parser.add_argument("plan", type=Path, nargs="?")
    parser.add_argument("models", type=Path, nargs="?")
    parser.add_argument("cache", type=Path, nargs="?")
    parser.add_argument("output", type=Path, nargs="?")
    parser.add_argument("--workers", type=int, default=6)
    args = parser.parse_args()
    if args.self_test:
        self_test()
        return
    if args.verify_packs is not None:
        if args.plan is None:
            parser.error("--verify-packs requires the campaign plan")
        count = verify_packs(json.loads(args.plan.read_text()), args.verify_packs)
        print(f"Verified {count} campaign voice packs.")
        return
    if any(value is None for value in (args.plan, args.models, args.cache, args.output)):
        parser.error("plan, models, cache and output are required for rendering")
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
