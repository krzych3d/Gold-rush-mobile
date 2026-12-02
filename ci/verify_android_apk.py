#!/usr/bin/env python3
"""Inspect the exported debug APK before it can replace the public download."""
import argparse
import hashlib
import os
from pathlib import Path
import re
import subprocess
import struct
import zipfile

ROOT = Path(__file__).resolve().parents[1]
BACKUP_FILES = {"account_progress.cfg", "account_progress.cfg.bak", "account_wallet.cfg", "account_wallet.cfg.bak", "wardrobe.cfg", "wardrobe.cfg.bak", "presentation.cfg"}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("apk", type=Path)
    parser.add_argument("--test-signature", action="store_true", help="Local QA only; never use for publishing an update")
    parser.add_argument("--preview", action="store_true", help="Separate full-game preview package")
    args = parser.parse_args()
    if args.preview and not args.test_signature:
        parser.error("Preview requires an explicit test signature")
    sdk = Path(os.environ.get("ANDROID_HOME", os.environ.get("ANDROID_SDK_ROOT", "")))
    tools = sdk / "build-tools/35.0.0"
    def xml(name):
        return subprocess.check_output([str(tools / "aapt2"), "dump", "xmltree", str(args.apk), "--file", name], text=True)
    manifest = xml("AndroidManifest.xml")
    preset = (ROOT / "export_presets.cfg").read_text()
    version = re.search(r'^version/name="([^"]+)"', preset, re.M)[1]
    code = re.search(r'^version/code=(\d+)', preset, re.M)[1]
    assert f'versionName(0x0101021c)="{version}"' in manifest
    assert f'versionCode(0x0101021b)={code}\n' in manifest
    expected_package = "com.krzych3d.goldrushmobile.preview050" if args.preview else "com.krzych3d.goldrushmobile"
    assert f'package="{expected_package}"' in manifest
    assert 'minSdkVersion(0x0101020c)=24\n' in manifest
    assert 'allowBackup(0x01010280)=true' in manifest
    assert 'restoreAnyVersion(0x010102ba)=false' in manifest
    for item in ["fullBackupContent", "dataExtractionRules", "org.godotengine.plugin.v2.VaultWarsProgress", "org.godotengine.plugin.v2.VaultWarsAds", "android.permission.INTERNET", "ca-app-pub-3940256099942544~3347511713", "DELAY_APP_MEASUREMENT_INIT"]:
        assert item in manifest, item
    for name, copies in [("res/xml/vault_wars_backup_rules.xml", 1), ("res/xml/vault_wars_data_extraction_rules.xml", 2)]:
        content = xml(name)
        for filename in BACKUP_FILES:
            assert content.count(f'="{filename}" (Raw:') == copies, filename
        assert content.count("E: include") == len(BACKUP_FILES) * copies
        assert ".pending" not in content
    with zipfile.ZipFile(args.apk) as archive:
        assert archive.testzip() is None
        paths = archive.namelist()
        assert not any(p.startswith("assets/ci/") or p == "assets/export_presets.cfg" for p in paths), "QA fixtures or signing configuration leaked into the APK"
        for script in (ROOT / "scripts").rglob("*.gd"):
            assert archive.read("assets/" + script.relative_to(ROOT).as_posix()) == script.read_bytes(), script
        assert archive.read("assets/config/rewarded_ads.cfg") == (ROOT / "config/rewarded_ads.cfg").read_bytes()
        voice_packs = sorted((ROOT / "assets/audio/campaign").glob("*.zip"))
        assert voice_packs, "No campaign voices prepared for export"
        expected_voice_paths = {"assets/" + pack.relative_to(ROOT).as_posix() for pack in voice_packs}
        packaged_voice_paths = {path for path in paths if path.startswith("assets/assets/audio/campaign/") and path.endswith(".zip")}
        assert packaged_voice_paths == expected_voice_paths, "Campaign voice inventory does not match the prepared packs"
        for pack in voice_packs:
            assert archive.read("assets/" + pack.relative_to(ROOT).as_posix()) == pack.read_bytes(), pack
        assert "assets/startup.tscn.remap" in paths, "Studio startup scene is absent"
        for filename, side in [("icon.png", 192), ("icon_foreground.png", 432), ("icon_background.png", 432)]:
            png = archive.read("res/mipmap-xxxhdpi-v4/" + filename)
            assert png[:8] == b"\x89PNG\r\n\x1a\n" and struct.unpack(">II", png[16:24]) == (side, side), "Wrong launcher asset: " + filename
        for image in ["dragonforge_emblem.png", "dragonforge_boot.png"]:
            assert any(p.startswith("assets/.godot/imported/" + image + "-") and p.endswith(".ctex") for p in paths), image
        assert b"restore_recovery_code" not in archive.read("assets/scripts/account_progress.gd")
        dex = b"".join(archive.read(p) for p in paths if re.fullmatch(r"classes\d*\.dex", p))
        for symbol in [b"VaultWarsAds", b"VaultWarsProgress", b"RewardedAd", b"UserMessagingPlatform"]:
            assert symbol in dex, symbol
    signature = subprocess.check_output([str(tools / "apksigner"), "verify", "--print-certs", str(args.apk)], text=True)
    certificate = re.search(r'Signer #1 certificate SHA-256 digest: ([0-9a-f]+)', signature)[1]
    if not args.test_signature:
        assert certificate == (ROOT / "config/android_signing_certificate.sha256").read_text().strip(), "APK signer does not match the published app"
    digest = hashlib.sha256(args.apk.read_bytes()).hexdigest()
    print(f"APK verified: {version} ({code}), {args.apk.stat().st_size} bytes, SHA256 {digest}; backup rules and shipping scripts match; " + ("LOCAL TEST SIGNATURE, not an upgrade" if args.test_signature else "published signing identity confirmed"))


if __name__ == "__main__":
    main()
