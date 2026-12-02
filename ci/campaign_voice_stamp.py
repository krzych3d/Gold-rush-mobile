"""Use locally rendered campaign audio in builds only if source and bytes match."""
import argparse
from hashlib import sha256
import json
from pathlib import Path

from render_campaign_voices import verify_packs


def fingerprint(plan, folder):
    chapters = json.loads(plan.read_text(encoding="utf-8"))
    verify_packs(chapters, folder)
    stable = json.dumps(chapters, ensure_ascii=False, sort_keys=True, separators=(",", ":"))
    renderer = Path(__file__).with_name("render_campaign_voices.py")
    return {
        "version": 1,
        "renderer_sha256": sha256(renderer.read_bytes()).hexdigest(),
        "plan_sha256": sha256(stable.encode("utf-8")).hexdigest(),
        "archives_sha256": {p.name: sha256(p.read_bytes()).hexdigest() for p in sorted(folder.glob("*.zip"))},
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("plan", type=Path)
    parser.add_argument("folder", type=Path)
    parser.add_argument("--write", action="store_true", help="Stamp the freshly rendered complete set")
    args = parser.parse_args()
    stamp = args.folder / "voice-pack-revision.json"
    try:
        actual = fingerprint(args.plan, args.folder)
        if args.write:
            stamp.write_text(json.dumps(actual, indent=2) + "\n", encoding="utf-8")
        elif actual != json.loads(stamp.read_text(encoding="utf-8")):
            raise ValueError("Committed campaign voice revision does not match the shipped bytes")
    except (OSError, ValueError) as error:
        parser.exit(1, str(error) + "\n")
    print(f"Verified renderer, plan and {len(actual['archives_sha256'])} campaign voice archives.")


if __name__ == "__main__":
    main()
