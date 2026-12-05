#!/usr/bin/env python3
"""Fail if a supposedly test-only preview is not a signed, demo-only update."""
import argparse
import hashlib
from pathlib import Path
import re
import subprocess
import zipfile

PREVIEW_PACKAGE = "com.krzych3d.goldrushmobile.preview055"
SAMPLE_APP = "ca-app-pub-3940256099942544~3347511713"
SAMPLE_UNIT = "ca-app-pub-3940256099942544/5224354917"
AD_ID = re.compile(rb"ca-app-pub-[0-9]{16}[~/][0-9]{10}")
ROOT = Path(__file__).resolve().parents[1]


def checked(command):
    return subprocess.check_output(command, text=True)


def certificate(tools, apk):
    result = checked([tools / "apksigner", "verify", "--print-certs", apk])
    match = re.search(r"Signer #1 certificate SHA-256 digest: ([0-9a-f]{64})", result)
    if not match:
        raise ValueError(f"Missing certificate on {apk}")
    return match[1]


def manifest(tools, apk):
    return checked([tools / "aapt2", "dump", "xmltree", apk, "--file", "AndroidManifest.xml"])


def badging(tools, apk):
    output = checked([tools / "aapt2", "dump", "badging", apk])
    package = re.search(r"^package: name='([^']+)' versionCode='(\d+)' versionName='([^']+)'", output, re.M)
    if not package:
        raise ValueError(f"Missing APK package metadata: {apk}")
    return package[1], int(package[2]), package[3], output


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("apk", type=Path)
    cli.add_argument("previous", type=Path)
    cli.add_argument("--tools", type=Path, required=True)
    args = cli.parse_args()
    package, version_code, version, badges = badging(args.tools, args.apk)
    previous_package, previous_code, _, _ = badging(args.tools, args.previous)
    assert package == previous_package == PREVIEW_PACKAGE and version_code > previous_code
    assert "native-code: 'arm64-v8a' 'armeabi-v7a'" in badges
    assert certificate(args.tools, args.apk) == certificate(args.tools, args.previous)
    subprocess.run([args.tools / "zipalign", "-c", "4", args.apk], check=True)
    xml = manifest(args.tools, args.apk)
    for symbol in (
        "android.permission.INTERNET", "android.permission.ACCESS_NETWORK_STATE",
        "com.google.android.gms.ads.APPLICATION_ID", SAMPLE_APP,
        "org.godotengine.plugin.v2.VaultWarsAds", "org.godotengine.plugin.v2.VaultWarsProgress",
        "allowBackup(0x01010280)=false",
    ):
        assert symbol in xml, symbol
    assert set(AD_ID.findall(xml.encode())) == {SAMPLE_APP.encode()}
    with zipfile.ZipFile(args.apk) as archive:
        assert archive.testzip() is None
        paths = archive.namelist()
        assert all(not name.startswith("assets/ci/") and name != "assets/export_presets.cfg" for name in paths)
        assert len([name for name in paths if name.startswith("assets/assets/audio/campaign/") and name.endswith(".zip")]) >= 58
        config = archive.read("assets/config/rewarded_ads.cfg")
        assert b"enable_live_ads=false" in config and b"preview_test_ads=true" in config
        assert not AD_ID.search(config), "Publisher IDs must not be in the preview config"
        for path in (ROOT / "scripts").glob("*.gd"):
            assert archive.read("assets/" + path.relative_to(ROOT).as_posix()) == path.read_bytes(), path
        packed_ads = archive.read("assets/scripts/rewarded_ads_config.gd")
        assert set(AD_ID.findall(packed_ads)) == {SAMPLE_APP.encode(), SAMPLE_UNIT.encode()}
        dex = b"".join(archive.read(p) for p in paths if re.fullmatch(r"classes\d*\.dex", p))
        for symbol in (b"VaultWarsAds", b"VaultWarsProgress", b"RewardedAd", b"UserMessagingPlatform", b"reward_earned"):
            assert symbol in dex, symbol
        # Google's UMP 4.0.0 ships this all-zero placeholder in its own classes.
        # Any non-sample publisher ID, anywhere in the shipped DEX, is still rejected.
        allowed = {SAMPLE_APP.encode(), SAMPLE_UNIT.encode(), b"ca-app-pub-0000000000000000~0000000000"}
        assert set(AD_ID.findall(dex)) <= allowed
    with args.apk.open("rb") as apk:
        digest = hashlib.file_digest(apk, "sha256").hexdigest()
    print(f"Verified demo-only APK {version} ({version_code}), {package}, compatible preview signer, SHA256 {digest}")


if __name__ == "__main__":
    main()
