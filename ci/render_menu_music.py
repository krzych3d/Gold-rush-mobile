#!/usr/bin/env python3
"""Verify the bundled score before Android import (legacy workflow entry point).

Run ci/compose_vault_score.py deliberately to refresh the pre-rendered tracks.
This build step needs neither synthesizer dependencies nor network access.
"""
from pathlib import Path
import hashlib
import struct

CUES = {
    "menu": (24.0, 27.0), "battle": (28.0, 32.0), "finale": (14.5, 16.0),
    "win": (4.8, 6.1), "loss": (4.8, 6.1), "draw": (4.8, 6.1),
}
TOTAL_LIMIT = 1024 * 1024
ROOT = Path(__file__).resolve().parents[1] / "assets/audio/score"


def info(data):
    pos = 0
    last_frame = -1
    end = False
    track_id = None
    channels = rate = 0
    while pos < len(data):
        if len(data) - pos < 27 or data[pos:pos + 5] != b"OggS\x00" or end:
            raise ValueError("invalid or chained Ogg page")
        flags = data[pos + 5]
        granule, serial = struct.unpack_from("<QI", data, pos + 6)
        segments = data[pos + 26]
        body = pos + 27 + segments
        if body > len(data):
            raise ValueError("truncated Ogg lacing")
        stop = body + sum(data[pos + 27:body])
        if stop > len(data):
            raise ValueError("truncated Ogg payload")
        if pos == 0:
            track_id = serial
            if not flags & 2 or stop < body + 30 or data[body:body + 7] != b"\x01vorbis":
                raise ValueError("expected a Vorbis identification packet")
            channels, rate = struct.unpack_from("<BI", data, body + 11)
        elif serial != track_id:
            raise ValueError("unexpected multiplexed stream")
        if granule < 2**64 - 1:
            if granule < last_frame:
                raise ValueError("non-monotonic sound sample position")
            last_frame = granule
        end = bool(flags & 4)
        pos = stop
    if not end or last_frame <= 0 or channels != 2 or rate != 32000:
        raise ValueError("expected a complete 32 kHz stereo cue")
    return last_frame / rate


def verify(root=ROOT):
    total = 0
    fingerprints = set()
    for cue, (lo, hi) in CUES.items():
        path = root / (cue + ".ogg")
        size = path.stat().st_size
        if not 8192 <= size < TOTAL_LIMIT:
            raise ValueError(f"{cue}: unexpected encoded size")
        raw = path.read_bytes()
        length = info(raw)
        digest = hashlib.sha256(raw).digest()
        if not lo <= length <= hi or digest in fingerprints:
            raise ValueError(f"{cue}: length outside approved range or duplicated cue")
        fingerprints.add(digest)
        total += size
        print(f"{cue}: 32 kHz stereo, {length:.2f} s, {size} bytes")
    if total > TOTAL_LIMIT:
        raise ValueError(f"score size exceeds {TOTAL_LIMIT} bytes")
    print(f"Verified the bundled original vault score: {total} bytes.")


if __name__ == "__main__":
    verify()
