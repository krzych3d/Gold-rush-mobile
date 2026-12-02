"""Render authored campaign pages offline with Piper and package one ZIP per chapter/language."""

import argparse
from array import array
from collections import defaultdict
from concurrent.futures import ProcessPoolExecutor, ThreadPoolExecutor
from dataclasses import dataclass, field, replace
from hashlib import sha256
import json
from pathlib import Path
import re
import unicodedata
import subprocess
import sys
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
    # No effect on raw PCM, only on the space around each clipped beat. Keep
    # it out of the PCM cache key: the same voice/words synthesize once.
    directed: bool = field(default=False, repr=False)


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


# Hand-directed beats for the performance turning points. Each row is the full
# localized speaker line and one direction per sentence. The cue is never spoken
# or put in the game text; lookup and archive filenames still use the raw page.
DIRECTIONS = {
    "dwarf_bells": (
        (
            "Thorgar: Nad zachodnią wieżą była gwiazda. Pamiętam, jak pokazywałem ją Eirze. Dziś jest tam pustka.",
            "Thorgar: There was a star above the western tower. I remember showing it to Eira. Tonight there is nothing.",
            ("memory", "warm", "held"),
        ),
        (
            "Borin: Trzynasty. Nasz mechanizm ma tylko dwanaście dzwonów. Ten dźwięk dochodzi spod kamienia.",
            "Borin: Thirteen. Our mechanism has only twelve bells. That sound is coming from beneath the stone.",
            ("startled", "tight", "dark"),
        ),
        (
            "Thorgar: Zabezpieczyć trzy drogi. Najpierw odprowadzić rodziny od bram.",
            "Thorgar: Secure all three roads. Get the families away from the gates first.",
            ("command", "command"),
        ),
        (
            "Thorgar: Eira nosiła taki dzwoneczek. Zgubiła go przed pogrzebem.",
            "Thorgar: Eira wore a little bell like that. It went missing before her funeral.",
            ("warm", "held"),
        ),
        (
            "Borin: Nie idź tam sam. Jeśli padnie skarbiec, upadnie ostatnia zamknięta brama między zmarłymi a rodzinami. Utrzymamy ją razem. Potem sprawdzimy, kto dzwoni.",
            "Borin: You are not going in alone. If the vault falls, so does the last sealed gate between the dead and the families. We hold it together. Then we find out who is ringing.",
            ("warm", "tight", "resolve", "resolve"),
        ),
    ),
    "dwarf_oath": (
        (
            "Eira: Pamiętaj tylko, o co prosiłam. To, że mnie słyszysz, nie znaczy, że chcę wrócić.",
            "Eira: Just remember what I asked. Hearing me does not mean I want to return.",
            ("warm", "resolve"),
        ),
        (
            "Thorgar: Wszystko, co należy do mnie. Przez lata nie pytałem, czyje życie wpisuję do rachunku.",
            "Thorgar: Anything that is mine to give. For years I never asked whose life I was entering in the account.",
            ("resolve", "admit"),
        ),
        (
            "Eira: Tato. Teraz słyszysz także ich.",
            "Eira: Father. Now you can hear them too.",
            ("warm_hold", "resolve"),
        ),
        (
            "Eira: Nie musisz mnie znowu oddawać królowi. Nie musisz też stać się nim dla mnie.",
            "Eira: You do not have to give me to the king again. You do not have to become him for me either.",
            ("warm", "resolve"),
        ),
        (
            "Eira: Teraz możesz mnie pamiętać.",
            "Eira: Now you may remember me.",
            ("warm_hold",),
        ),
    ),
    "goblin_last_thread": (
        (
            "Rikk: Po lewej nitki przecinają kamień. Nie tędy z workami.",
            "Rikk: The threads are cutting the stone on the left. Keep the sacks off that road.",
            ("tight", "command"),
        ),
        (
            "Rikk: Jeżeli odpowiem, chociaż mnie nie widać, oddaj dzwon dzieciom.",
            "Rikk: If I answer and you cannot see me, give the bell to the children.",
            ("tight",),
        ),
        (
            "Rikk: Nix, nie zamykaj warsztatu. Ktoś będzie musiał zrobić im drzwi.",
            "Rikk: Nix, keep the workshop open. Someone has to build them a door.",
            ("held", "warm"),
        ),
        (
            "Nix: Zrobię. I zapiszę, kto podarował pierwszy zawias.",
            "Nix: I will. I will write down who gave us the first hinge.",
            ("warm_hold", "resolve"),
        ),
        (
            "Nix: Nie wiemy też, co zrobimy jutro. Mam własne ręce. To więcej niż przepowiednia.",
            "Nix: We do not know what we will do tomorrow either. My hands are mine. That is worth more than a prophecy.",
            ("tight", "resolve", "relief"),
        ),
    ),
    "elf_white_grove": (
        (
            "Aelirya: Chcieli zabrać po roku od każdego dziecka w mieście. Kiedy złodziej otworzył skarbiec, przecięłam korzeń. Myślałam, że ziemia wreszcie puści ich wolno. Puściła miasto całe. Nie wiem, gdzie spadło.",
            "Aelirya: They were going to take a year from every child in the city. When the thief opened the vault I cut the root. I thought the earth would let the children go. It let go of the whole city. I don't know where it fell.",
            ("tight", "admit", "memory", "startled", "held"),
        ),
        (
            "Jaruna: Gdy zasnęłaś w chłodzie, trzymałam twoją rękę. Lekarz powiedział, że noc potrwa dłużej niż twój oddech. Miałam niby patrzeć? Otworzyłam szufladę.",
            "Jaruna: When you fell asleep in the cold, I held your hand. The doctor said the night would outlast your breathing. Was I meant to watch? I opened the drawer.",
            ("memory", "held", "plea", "admit"),
        ),
        (
            "Aelirya: I dotąd jej nie zamknęłaś.",
            "Aelirya: And you've never shut it.",
            ("resolve",),
        ),
        (
            "Jaruna: Bo twoje ręce wreszcie były ciepłe.",
            "Jaruna: Because at last your hands were warm.",
            ("warm_hold",),
        ),
        (
            "Jaruna: Nie każ mi ich pochować drugi raz.",
            "Jaruna: Don't make me bury them a second time.",
            ("plea",),
        ),
        (
            "Aelirya: Przestań nazywać to pochówkiem, jeżeli ciągle muszą za nas żyć.",
            "Aelirya: Stop calling it burial if they still have to live for us.",
            ("resolve",),
        ),
    ),
    "elf_eternity": (
        (
            "Aelirya: Podpisywałaś to za cudze matki. Oddaj pióro.",
            "Aelirya: You signed it for other mothers. Give me the pen.",
            ("resolve", "command"),
        ),
        (
            "Jaruna: Mogę zatrzymać jedną zimę. Wtedy jeszcze raz usiądziemy obok siebie. Nie powiesz mi chyba, że jedna zima nie robi różnicy.",
            "Jaruna: I can hold one winter. Then we can sit together once more. Don't tell me one winter makes no difference.",
            ("resolve", "memory", "plea"),
        ),
        (
            "Aelirya: Nie chcę patrzeć, jak się zmieniasz.",
            "Aelirya: I don't want to watch you change.",
            ("held",),
        ),
        (
            "Mila: Wiem. I tak popatrzysz. To przecież ja.",
            "Mila: I know. You'll look anyway. It's me.",
            ("warm", "resolve", "warm_hold"),
        ),
        (
            "Jaruna: Przyniosłam ci trochę soli.",
            "Jaruna: I brought you a little salt.",
            ("warm_hold",),
        ),
        (
            "Aelirya: Mamo, usiądź. Opowiedz, co zrobiłaś. Zapiszę twoje słowa, ale nie podpiszę się pod nimi.",
            "Aelirya: Mother, sit. Tell me what you did. I'll write down your words, but I won't sign them.",
            ("warm", "admit", "resolve"),
        ),
    ),
    "void_last_shore": (
        (
            "Nema: Pamiętasz smak mleka?",
            "Nema: Do you remember how milk tasted?",
            ("warm_hold",),
        ),
        (
            "Ka'Zareth: Nie.",
            "Ka'Zareth: No.",
            ("held",),
        ),
        (
            "Nema: Dobrze. Niczego więcej nie musisz mi udowadniać.",
            "Nema: Good. You've nothing left to prove to me.",
            ("warm_hold", "warm"),
        ),
        (
            "Nema: Nie ma rubryki na dobrą odpowiedź. Ja tym razem nie trzymam pióra.",
            "Nema: There's no box for the right answer. And I don't have the pen this time.",
            ("resolve", "warm_hold"),
        ),
    ),
    "convergence_table": (
        (
            "Nema: Moja mała stanęła wtedy na palcach. Jeszcze jej nagadałam, że oszukuje.",
            "Nema: My little girl stood on tiptoe for that one. I even told her off for cheating.",
            ("memory", "warm_hold"),
        ),
        (
            "Bezimienny: Zawsze pytaliście, który dom ma zostać. Nikt nas dotąd nie zapytał, czy chcemy się przeprowadzić. Zawieście dzwon. Niech sami przyjdą.",
            "Nameless One: You always asked which house should stay. Nobody ever asked us whether we wanted to move. Hang the bell. Let people come for themselves.",
            ("dark", "admit", "command", "resolve"),
        ),
        (
            "Aelirya: To ja przecięłam korzeń pod Vargheim. Wiedziałam, że pod miastem są domy. Nie wiedziałam, że w nich wciąż ktoś mieszka.",
            "Aelirya: I cut the root beneath Vargheim. I knew there were houses under the city. I didn't know people still lived in them.",
            ("admit", "tight", "held"),
        ),
        (
            "Nema: Gdybyś wiedziała, po której stronie byś wtedy stanęła?",
            "Nema: If you had, whose side would you have taken?",
            ("edge",),
        ),
        (
            "Aelirya: Nie wiem. Nie będę ci teraz wymyślać lepszej siebie.",
            "Aelirya: I don't know. I'm not going to invent a better version of myself for you.",
            ("held", "resolve"),
        ),
        (
            "Nema: To obiecaj, że przeczytasz im także drobny druk.",
            "Nema: Then promise you'll read them the small print too.",
            ("edge",),
        ),
        (
            "Nema: To popłyniemy, kiedy ktoś będzie chciał. Nie wtedy, kiedy nam się spieszy.",
            "Nema: Then we'll cross when somebody wants to. Not when we're in a hurry.",
            ("warm", "resolve"),
        ),
    ),
}
DIRECTED = {
    (chapter, language, utterance): cues
    for chapter, rows in DIRECTIONS.items()
    for pl, en, cues in rows
    for language, utterance in (("pl", pl), ("en", en))
}
# The names describe the reading rather than anything the speaker says.
DIRECTOR_PROFILES = {
    "memory": (-0.35, 1.11, 0.34, 0.92),
    "warm": (0.32, 1.10, 0.25, 0.85),
    "warm_hold": (0.12, 1.16, 0.48, 0.82),
    "held": (-0.72, 1.13, 0.47, 0.84),
    "tight": (0.06, 0.96, 0.24, 0.99),
    "startled": (0.58, 0.98, 0.37, 1.02),
    "dark": (-0.55, 1.09, 0.36, 0.91),
    "command": (0.70, 0.88, 0.18, 1.12),
    "resolve": (-0.16, 0.96, 0.23, 1.05),
    "admit": (-0.41, 1.12, 0.39, 0.90),
    "plea": (0.55, 1.11, 0.41, 0.92),
    "edge": (0.42, 0.96, 0.29, 1.03),
    "relief": MOODS["relief"],
}


def voice_sentences(text: str) -> list[str]:
    return [sentence for sentence in re.split(r"(?<=[.!?])\s+", normalize_speech(text))
            if any(char.isalnum() for char in sentence)]


def tune(voice: Voice, role: str, cue: tuple[float, float, float, float]) -> Voice:
    pitch, speed, pause, level = cue
    range_, response, rest, intensity = TEMPERAMENT.get(role, (1.0, 1.0, 0.0, 1.0))
    return replace(voice, semitones=round(voice.semitones + pitch * range_, 3),
                   length=round(voice.length * (1.0 + (speed - 1.0) * response), 3),
                   pause=round(max(0.1, pause + rest), 3),
                   level=round(1.0 + (level - 1.0) * intensity, 3))


def expressive_parts(voice: Voice, text: str, language: str, role: str = "Narrator",
                     directions: tuple[str, ...] = ()) -> list[tuple[Voice, str]]:
    sentences = voice_sentences(text)
    if directions:
        if len(sentences) != len(directions):
            raise ValueError(f"{role}: read {len(sentences)} sentences but got {len(directions)} acting cues")
        # Even two adjacent sentences with the same cue retain a directed pause.
        return [(replace(tune(voice, role, DIRECTOR_PROFILES[direction]), directed=True), sentence)
                for sentence, direction in zip(sentences, directions)]
    parts = []
    for sentence in sentences:
        style = tune(voice, role, MOODS[mood_for(sentence, language)])
        if parts and parts[-1][0] == style:
            parts[-1] = (style, parts[-1][1] + " " + sentence)
        else:
            parts.append((style, sentence))
    return parts


def split_cast(text: str, language: str, chapter: str = "") -> list[tuple[Voice, str]]:
    cast = CAST[language]
    parts = []
    for raw in text.splitlines():
        line = raw.strip()
        if not line:
            continue
        name, colon, words = line.partition(":")
        role = ALIASES.get(name, name)
        if colon and role in cast and words.strip():
            directions = DIRECTED.get((chapter, language, line), ())
            parts.extend(expressive_parts(cast[role], words.strip(), language, role, directions))
        else:
            parts.extend(expressive_parts(cast["Narrator"], line, language))
    return parts


def verify_directions(chapters: list) -> None:
    if len(DIRECTED) != sum(len(rows) for rows in DIRECTIONS.values()) * 2:
        raise ValueError("Duplicate campaign direction")
    for chapter in chapters:
        name, language = chapter["id"], chapter["language"]
        if name not in DIRECTIONS:
            continue
        lines = {line.strip() for page in chapter["pages"] for line in page.splitlines()}
        for (mission, locale, utterance), cues in DIRECTED.items():
            if (mission, locale) != (name, language):
                continue
            if utterance not in lines:
                raise ValueError(f"Stale {name}/{language} actor direction: {utterance}")
            actor, colon, spoken = utterance.partition(":")
            if not colon or ALIASES.get(actor, actor) not in CAST[language]:
                raise ValueError(f"Unknown actor in {name}/{language} direction: {actor}")
            if len(voice_sentences(spoken)) != len(cues) or not all(cue in DIRECTOR_PROFILES for cue in cues):
                raise ValueError(f"Bad sentence cues in {name}/{language}: {utterance}")


def clip_key(voice: Voice, text: str) -> str:
    return sha256(f"{VOICE_REVISION}\n{RENDER_REVISION}\n{voice}\n{text}".encode()).hexdigest()


def render_batch(model: str, items: list, models_dir: Path, cache: Path) -> int:
    import numpy as np
    import onnxruntime as ort

    # Campaign synthesis processes unpublished lines locally. Never opt into
    # ONNX Runtime's provider telemetry.
    ort.disable_telemetry_events()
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


def apply_directed_pause(pcm: bytes, voice: Voice) -> bytes:
    if not voice.directed:
        return pcm
    # Piper already adds silence around its sentences. Layering a deliberate
    # acting pause on top of that produced distracting one-second gaps.
    # Retain soft onsets and endings with low gating (roughly -47 dBFS)
    # and keep 45/85 ms of margin; then lay down just the planned rest.
    waveform = array("h")
    waveform.frombytes(pcm)
    if sys.byteorder == "big":
        waveform.byteswap()
    threshold = max(120, max(map(abs, waveform), default=0) // 192)
    first = next((i for i, sample in enumerate(waveform) if abs(sample) > threshold), None)
    if first is None:
        raise ValueError(f"No audible samples for a directed take ({voice.model})")
    last = len(waveform) - next(i for i, sample in enumerate(reversed(waveform)) if abs(sample) > threshold)
    start = max(0, first - round(SAMPLE_RATE * 0.045))
    end = last + round(SAMPLE_RATE * 0.085)
    return pcm[start * 2:end * 2] + bytes(round(SAMPLE_RATE * voice.pause) * 2)


def render_pack(chapter: dict, cache: Path, output: Path) -> tuple[int, int]:
    name = f"{chapter['id']}-{chapter['language']}.zip"
    stage = output / (name + ".tmp")
    frames = 0
    silence = bytes(round(SAMPLE_RATE * 0.06) * 2)
    pages = list(dict.fromkeys(chapter["pages"]))
    with zipfile.ZipFile(stage, "w", compression=zipfile.ZIP_STORED) as pack:
        for page in pages:
            segments = split_cast(page, chapter["language"], chapter["id"])
            if not segments:
                raise ValueError(f"No speakable content in {name}: {page[:80]}")
            pcm = silence.join(apply_directed_pause((cache / clip_key(voice, text)).read_bytes(), voice)
                               for voice, text in segments)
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
    verify_directions(chapters)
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
    for language, utterance in [
        ("pl", "Eira: Tato. Teraz słyszysz także ich."),
        ("en", "Eira: Father. Now you can hear them too."),
    ]:
        unstyled = split_cast(utterance, language)
        staged = split_cast(utterance, language, "dwarf_oath")
        assert len(unstyled) == 1 and len(staged) == 2, staged
        assert staged[0][0].pause > staged[1][0].pause + 0.20
        assert staged[0][0].level < staged[1][0].level
        assert " ".join(words for _, words in staged) == unstyled[0][1]
        assert all(voice.model == unstyled[0][0].model and voice.speaker == unstyled[0][0].speaker
                   for voice, _ in staged), "A direction changed actor identity"
        assert split_cast(utterance, language, "dwarf_bells") == unstyled, "Cue leaked between chapters"
    # A directed pause replaces padding instead of stacking on top of it.
    waveform = bytes(SAMPLE_RATE) + bytes.fromhex("0020") * 1323 + bytes(SAMPLE_RATE)
    actor = replace(CAST["pl"]["Eira"], directed=True, pause=0.36)
    trimmed = apply_directed_pause(waveform, actor)
    assert 0.53 < len(trimmed) / (SAMPLE_RATE * 2) < 0.57
    assert trimmed.count(bytes.fromhex("0020")) == 1323
    assert apply_directed_pause(waveform, CAST["pl"]["Eira"]) == waveform
    try:
        verify_directions([{"id": "dwarf_oath", "language": "pl", "pages": ["Edited text"]}])
    except ValueError as error:
        assert "Stale" in str(error)
    else:
        raise AssertionError("A stale acting cue was unexpectedly accepted")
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
    verify_directions(chapters)
    for chapter in chapters:
        for page in chapter["pages"]:
            for voice, words in split_cast(page, chapter["language"], chapter["id"]):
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
