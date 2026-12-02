#!/usr/bin/env python3
"""Render an original chamber fantasy score from pinned VSCO 2 CE (CC0) recordings.

Offline: NumPy, SciPy, FFmpeg/libvorbis. Input WAVs are not included in the game.
Run with --samples pointing at the checked sample manifest and WAVs (see credits).
"""
import argparse
from dataclasses import dataclass
import hashlib
import json
import math
from pathlib import Path
import re
import subprocess as sp

import numpy as np
from scipy import signal

RATE = 32000
MAJOR = "C C# D D# E F F# G G# A A# B".split()
SEED = 90477
VSO_COMMIT = "440300901dfe9275fd84e0b7763af1f8443ae62e"

# F–A–G–D is an original singable phrase stated with the cellist's answer.
# Chords aren't played as a block: each column supplies one independent line.
WOODLAND = [(50, 57, 65, 69), (48, 55, 64, 67), (46, 53, 62, 65), (45, 55, 60, 64),
            (50, 57, 64, 69), (53, 60, 65, 69), (48, 55, 64, 67), (45, 57, 62, 64)]
THEME = [
    [(0., 65, .71, .90), (.81, 69, 1.02, 1.0), (1.93, 67, .57, .81), (2.53, 62, 1.19, .90)],
    [(0., 60, .89, .78), (1.03, 62, .57, .83), (1.57, 65, .97, .94), (2.72, 64, .81, .78)],
    [(0., 65, 1.32, .91), (1.46, 62, .49, .85), (2.0, 60, 1.59, .70)],
    [(0., 57, 2.22, .84), (2.48, 60, .43, .73), (3.02, 64, .71, .84)],
    [(0., 65, .72, .82), (.73, 69, 1.12, .94), (1.99, 72, .43, .98), (2.48, 74, 1.29, .91)],
    [(0., 72, 1.42, .94), (1.57, 69, .64, .86), (2.28, 65, 1.28, .74)],
    [(0., 67, .9, .88), (1.06, 64, .73, .78), (1.84, 62, .91, .86), (3.0, 60, .73, .72)],
    [(0., 57, 1.42, .82), (1.62, 62, 1.86, .73)],
]
PAN = {"flute": -.22, "clarinet": .14, "violin": -.34, "cello": .28,
       "harp": -.48, "horn": .33, "timpani": .11}


def note_number(label):
    m = re.fullmatch(r"([A-G]#?)([0-8])", label)
    return MAJOR.index(m[1]) + 12 * (int(m[2]) + 1)


def frequency(midi):
    return 440.0 * 2.0 ** ((midi - 69.) / 12.)


def amp(db):
    return 10 ** (db / 20)


@dataclass
class Sample:
    name: str
    tone: float | None
    data: np.ndarray


def recorded_note(data, label):
    """Estimate root within the source's note name (including octave convention)."""
    mono = data.mean(axis=1)
    n = min(len(mono), RATE * 2)
    if n < RATE // 6:
        raise ValueError(f"{label}: sustained sample too short to identify pitch")
    # Start beyond the transient; score several equal-tempered octaves of the
    # documented pitch class using fundamental prominence and harmonic support.
    off = min(RATE // 4, len(mono) - n)
    mono = mono[off:off+n]
    transform = np.abs(np.fft.rfft(mono * np.hanning(n), n=RATE * 4))
    bounds = []
    stated = note_number(label)
    for midi in (stated - 12, stated, stated + 12):
        hz = frequency(midi)
        f = int(round(4 * hz))
        radius = max(4, round(f * .021))
        a, b = max(2, f-radius), f+radius+1
        spec = transform[a:b]
        p = a + int(np.argmax(spec))
        # Mix grand spectrum with direct fundamental; penalize accidental
        # lower estimates if only their even harmonics carry any energy.
        strength = float(transform[p])
        harmonics = sum(float(np.max(transform[max(2, k*p-5):k*p+6])) / (k ** .85)
                        for k in range(2, 6) if k*p+6 < len(transform))
        bounds.append((strength + .24 * min(harmonics, strength * 2), p / 4))
    f = max(bounds)[1]
    result = 69 + 12 * math.log2(f / 440)
    near = min((stated - 12, stated, stated + 12), key=lambda n: abs(n-result))
    if abs(result - near) > .37:
        raise ValueError(f"{label}: pitch is not supported by the verified label")
    return result


class Instruments:
    def __init__(self, base):
        manifest = json.loads((base / "manifest.json").read_text())
        if manifest["commit"] != VSO_COMMIT or manifest["license"] != "CC0-1.0":
            raise ValueError("Wrong pinned CC0 source manifest")
        self.notes = {}
        for item in manifest["samples"]:
            path = base / item["file"]
            content = path.read_bytes()
            if hashlib.sha1(f"blob {len(content)}\0".encode()+content).hexdigest() != item["git_blob_sha1"]:
                raise ValueError(f"Unverified sample: {path.name}")
            raw = sp.check_output(["ffmpeg","-v","error","-i",str(path),"-ar",str(RATE),"-ac","2","-f","f32le","-"])
            d = np.frombuffer(raw, dtype="<f4").reshape(-1,2).astype(np.float64)
            kind = item["instrument"]
            # Keep stereo field of original recording; clean DC and unusable rumble.
            d = signal.sosfilt(signal.butter(2, 40 if kind == "timpani" else 60, "highpass", fs=RATE, output="sos"), d, axis=0)
            threshold = np.max(np.abs(d)) * (.012 if kind in {"harp","timpani"} else .025)
            crosses = np.flatnonzero(np.max(np.abs(d),axis=1) > threshold)
            if not len(crosses):
                raise ValueError(f"Empty sample {path.name}")
            start = max(0, crosses[0] - round(RATE * .015))
            d = d[start:]
            tone = recorded_note(d, item["source_note"]) if kind != "timpani" else None
            window = RATE // 9
            blocks = d[:len(d) // window * window].reshape(-1,window,2)
            rms = np.sqrt(np.mean(blocks ** 2, axis=(1,2)))
            if kind in {"harp","timpani"}:
                reference = float(np.max(rms))
            else:
                reference = float(np.quantile(rms, .75))
            d *= min(8.0, .107 / max(.0025, reference))
            print(f"{kind:8} {item['source_note']:3} -> {'untuned hit' if tone is None else round(tone, 2)}")
            self.notes.setdefault(kind, []).append(Sample(path.name,tone,d))

    def play(self, kind, pitch, seconds, swell, alternative=0):
        if kind == "timpani":
            note = self.notes[kind][alternative % len(self.notes[kind])]
            return note.data[:round(min(2.4,seconds + 1.1) * RATE)].copy()
        pool = self.notes[kind]
        near = min(pool,key=lambda item: abs(item.tone-pitch))
        ratio = 2 ** ((pitch-near.tone) / 12)
        release = {"harp": 1.08, "cello": .34, "violin": .35, "horn": .29, "clarinet": .32, "flute": .26}[kind]
        end = min(round((seconds + release) * RATE),round((len(near.data)-2) / ratio))
        src_index = np.arange(end) * ratio
        # Fractional resampling, with a proper low-pass before upward pitch shifts.
        src = near.data
        if ratio > 1.12:
            src = signal.sosfilt(signal.butter(4, RATE*.42/ratio,"lowpass",fs=RATE,output="sos"),src,axis=0)
        x = np.arange(len(src))
        result = np.stack([np.interp(src_index,x,src[:,ch]) for ch in range(2)],axis=1)
        t = np.arange(end) / RATE
        attack = .012 if kind == "harp" else {"violin": .10,"cello": .087,"horn": .10,"clarinet":.057,"flute":.074}[kind]
        minimum = min(seconds, (end-1)/RATE - .018)
        fade_from = min(minimum,(end-1)/RATE - min(.22,release))
        fade_end = max(.01,(end-1)/RATE)
        enter = np.sin(np.clip(t / attack, 0,1)*math.pi*.5)
        leave = np.sin(np.clip((fade_end - t)/max(.016,fade_end-fade_from),0,1)*math.pi*.5)**1.5
        expression = .84 + swell * np.sin(math.pi * np.minimum(1,t/max(.1,seconds))) ** .9
        if kind == "harp":
            expression = np.exp(-t*.33)
        return result * (enter*leave*expression)[:,None]


class Mix:
    def __init__(self, orchestra, duration, seed, loop=False):
        self.orchestra = orchestra
        self.n = round(duration*RATE)
        self.dry = np.zeros((self.n,2))
        self.seed = seed
        self.loop = loop
        self.rng = np.random.default_rng(seed)

    def m(self, instrument, at, duration, pitch, gain, swell=.16, alternative=0, pan=None):
        data = self.orchestra.play(instrument,pitch,duration,swell,alternative)
        pan = PAN[instrument] if pan is None else pan
        center = data.mean(axis=1)
        left = center * .36 + data[:,0] * .64
        right = center * .36 + data[:,1] * .64
        weights = np.array([math.cos((pan+1)*math.pi/4), math.sin((pan+1)*math.pi/4)]) * math.sqrt(2)
        data = np.column_stack((left,right)) * weights * gain
        start = round(max(0.,at) * RATE)
        head = max(0,min(self.n-start,len(data)))
        if head:
            self.dry[start:start+head] += data[:head]
        if self.loop and head < len(data) and start < self.n:
            tail = min(self.n,len(data)-head)
            self.dry[:tail] += data[head:head+tail]

    def render(self, level):
        t = np.arange(round(1.46*RATE)) / RATE
        ir = self.rng.normal(size=(len(t),2))
        eq = signal.butter(2,[130,6100],"bandpass",fs=RATE,output="sos")
        ir = signal.sosfilt(eq, ir, axis=0) * (np.exp(-5.4*t) * np.minimum(t/.12,1.))[:,None]
        ir *= .265 / np.sqrt(np.sum(ir * ir,axis=0))
        for at, level_, ch in [(.031,.085,0),(.043,.074,1),(.061,.047,1),(.076,.056,0),(.109,.041,1)]:
            p = round(at*RATE)
            ir[p,ch] += level_
        pcm = self.dry.copy()
        for ch in range(2):
            stem = self.dry[:,ch]*.76 + self.dry[:,1-ch]*.24
            wet = signal.fftconvolve(stem,ir[:,ch])
            pcm[:,ch] += wet[:self.n]
            if self.loop:
                pcm[:len(wet)-self.n,ch] += wet[self.n:]
        centered = signal.sosfilt(signal.butter(2,55,"highpass",fs=RATE,output="sos"),pcm,axis=0)
        centered *= amp(level) / max(.0001,float(np.sqrt(np.mean(centered**2))))
        peak = float(np.max(np.abs(centered)))
        if peak > amp(-2.6):
            centered *= amp(-2.6)/peak
        start = round(RATE * (.025 if self.loop else .013))
        end = round(RATE * (.027 if self.loop else .37))
        centered[:start] *= np.sin(np.linspace(0,math.pi/2,start))[:,None]**2
        centered[-end:] *= np.sin(np.linspace(math.pi/2,0,end))[:,None]**2
        return np.round(centered * 32767).astype("<i2")


def loop_score(orchestra, name):
    tempo,bars,level,seed = {"menu":(74.,8,-21.0,1),"battle":(100.,12,-19.9,2),
                            "finale":(124.,8,-18.7,3)}[name]
    beat = 60./tempo
    mix = Mix(orchestra,bars * beat * 4,SEED+seed,True)
    for bar in range(bars):
        start = bar * 4 * beat
        root,fifth,third,top = WOODLAND[bar%8]
        if name == "menu":
            mix.m("cello", start+.013,beat*3.68,root,.49,.21)
            if bar in {0,2,4,5,7}:
                mix.m("violin", start+beat*.46,beat*3.18,third,.24,.21)
            if bar in {1,3,6}:
                mix.m("cello", start+beat*2.52,beat*1.25,fifth,.25,.18,pan=.12)
            for phase,pitch,length,shape in THEME[bar]:
                mix.m("flute" if bar not in {2,3} else "clarinet",start+max(0,phase*beat+mix.rng.uniform(-.014,.016)),
                      beat*length,pitch,.83*shape,.21 if length > .75 else .13)
            for phase,pitch,gain in ((.08,fifth+12,.35),(1.84,top+12,.23),(3.10,third+12,.20)):
                if phase < 3 or bar in {0,3,5,7}:
                    mix.m("harp",start+phase*beat,beat*.58,pitch,gain)
        else:
            urgent = name == "finale"
            mix.m("cello",start,.50 if urgent else 1.02,root,.73 if urgent else .55,.15)
            mix.m("cello",start+beat*(1.63 if urgent else 2.18),beat*(1.95 if urgent else 1.55),
                  fifth-12 if bar%2==0 else root,.53 if urgent else .46,.17)
            if urgent or bar in {1,4,5,7,10}:
                mix.m("violin",start+beat*.12,beat*3.54,third+12 if urgent else third,.33,.23)
            if bar % (1 if urgent else 2) == 0:
                mix.m("timpani",start+.014,.42,None,.56 if urgent else .29,alternative=bar)
            if urgent and bar in {0,2,5,7}:
                mix.m("timpani",start+beat*2.72,.24,None,.31,alternative=1)
            if bar%4 in {0,1} or urgent:
                lead = "horn" if urgent or bar in {0,1,6,8,9} else "clarinet"
                stem = THEME[bar%8]
                for i,(phase,pitch,length,shape) in enumerate(stem):
                    if not urgent and i == 2 and bar % 2:
                        continue
                    mix.m(lead,start+phase*beat+.017,beat*length,pitch-12 if lead == "horn" else pitch,
                          (.68 if urgent else .75)*shape,.23)
            else:
                mix.m("clarinet",start+beat*.43,beat*1.64,third,.55,.18)
                mix.m("violin",start+beat*2.10,beat*1.8,fifth+12,.37,.22)
    return mix.render(level)


def result(orchestra, name):
    sounds = {
        "win": (5.66,-17.5,[(.09,53,.34),(.47,57,.48),(.99,62,.70),(1.74,66,1.20),(2.98,69,1.32)],
                [(50,57,65),(55,59,67),(50,57,66)],"horn"),
        "loss": (5.50,-21.0,[(.08,65,.56),(.65,64,.55),(1.20,60,.75),(1.94,57,.89),(2.9,50,1.39)],
                 [(50,57,65),(46,53,62),(50,57,65)],"clarinet"),
        "draw": (5.41,-20.3,[(.10,57,.50),(.62,62,.48),(1.10,65,.57),(1.72,64,1.02),(2.87,57,1.40)],
                 [(50,57,62),(48,55,64),(50,57,64)],"flute"),
    }
    length, level, melody, chords, instrument = sounds[name]
    mix = Mix(orchestra,length,SEED+37+len(name)+(2 if name=="draw" else 0))
    for at,pitch,l in melody:
        mix.m(instrument,at,l,pitch,.76 if name=="win" else .62,.25)
        if name=="win":
            mix.m("violin",at+.028,l,pitch+12,.33,.17)
    for i, chord in enumerate(chords):
        at = (0.,1.23,2.77)[i]
        mix.m("cello",at,1.24 if i<2 else 1.66,chord[0],.46,.19)
        mix.m("violin",at+.09,1.18 if i<2 else 1.59,chord[1]+12,.27,.25)
        mix.m("harp",at+.35,.36,chord[2]+12,.19,.15)
    if name!="draw":
        mix.m("timpani",.009,.61,None,.49 if name=="win" else .30,alternative=1)
    if name=="win":
        mix.m("timpani",2.80,.71,None,.52)
    return mix.render(level)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--samples",required=True,type=Path)
    parser.add_argument("--out",type=Path,default=Path("assets/audio/score"))
    args = parser.parse_args()
    args.out.mkdir(parents=True,exist_ok=True)
    orchestra = Instruments(args.samples)
    for cue in ("menu","battle","finale","win","loss","draw"):
        pcm = loop_score(orchestra,cue) if cue in {"menu","battle","finale"} else result(orchestra,cue)
        out = args.out/(cue+".ogg")
        sp.run(["ffmpeg","-v","error","-y","-f","s16le","-ar",str(RATE),"-ac","2","-i","-",
                "-c:a","libvorbis","-q:a","2.85","-map_metadata","-1","-metadata","album=Ballad of the Golden Pass",
                "-metadata",f"title={cue}",str(out)],input=pcm.tobytes(),check=True)
        print(f"{cue}: {len(pcm)/RATE:.2f} seconds, {out.stat().st_size} bytes",flush=True)


if __name__=="__main__":
    main()
