#!/usr/bin/env python3
"""Fetch the pinned CC0 authoring samples. Not used in Android builds."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
from pathlib import Path, PurePosixPath
import re
from urllib.parse import quote
from urllib.request import urlopen

REVISION = "440300901dfe9275fd84e0b7763af1f8443ae62e"
PREFIX = f"https://raw.githubusercontent.com/sgossner/VSCO-2-CE/{REVISION}/"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out",type=Path,required=True)
    arg = parser.parse_args()
    manifest = Path(__file__).with_name("vault_score_vsco2_manifest.json")
    data = json.loads(manifest.read_text())
    if data["commit"] != REVISION or data["license"] != "CC0-1.0":
        raise ValueError("Unexpected sample origin or license")
    arg.out.mkdir(parents=True,exist_ok=True)

    def download(item):
        source = PurePosixPath(item["source_path"])
        if source.is_absolute() or ".." in source.parts or not re.fullmatch(r"[a-z]+-[A-Za-z0-9#]+\.wav",item["file"]):
            raise ValueError("Unexpected sample path")
        safe_limit = int(item["size"])
        if not 1024 <= safe_limit <= 10_000_000:
            raise ValueError("Source sample too large")
        dest = arg.out/item["file"]
        if dest.exists():
            raw = dest.read_bytes()
        else:
            with urlopen(PREFIX + quote(str(source),safe="/"),timeout=20) as res:
                raw = res.read(safe_limit+1)
        if len(raw) != safe_limit or hashlib.sha1(f"blob {len(raw)}\0".encode()+raw).hexdigest() != item["git_blob_sha1"]:
            raise ValueError("Source sample hash mismatch")
        if not dest.exists():
            with dest.open("xb") as f:
                f.write(raw)
        print(dest.name)

    with ThreadPoolExecutor(max_workers=8) as pool:
        list(pool.map(download,data["samples"]))
    (arg.out/"manifest.json").write_bytes(manifest.read_bytes())


if __name__=="__main__":
    main()
