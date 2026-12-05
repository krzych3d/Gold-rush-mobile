#!/usr/bin/env python3
"""Prepare the Godot4.2.2 Gradle template and compile the native rewarded bridge."""
import argparse
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import zipfile
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
GRADLE_SHA256 = "f397b287023acdba1e9f6fc5ea72d22dd63669d59ed4a289a29b1a76eee151c6"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--templates-dir", type=Path, default=Path.home() / ".local/share/godot/export_templates/4.2.2.stable")
    parser.add_argument("--gradle-distribution", type=Path, help="Use an already downloaded, pinned Gradle 8.11.1 distribution")
    parser.add_argument("--preview-no-backup", action="store_true", help="Keep test APK data out of Android backup")
    args = parser.parse_args()
    source = args.templates_dir / "android_source.zip"
    build = ROOT / "android/build"
    build.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(source) as archive:
        for member in archive.infolist():
            target = (build / member.filename).resolve()
            if not target.is_relative_to(build.resolve()):
                raise ValueError("Unsafe Android template member")
        archive.extractall(build)
    configuration = build / "config.gradle"
    text = configuration.read_text()
    replacements = {
        "androidGradlePlugin: '8.2.0'": "androidGradlePlugin: '8.9.2'",
        "compileSdk         : 34": "compileSdk         : 35",
        "minSdk             : 21": "minSdk             : 24",
        "buildTools         : '34.0.0'": "buildTools         : '35.0.0'",
        "kotlinVersion      : '1.9.20'": "kotlinVersion      : '2.1.21'",
    }
    for before, after in replacements.items():
        if before not in text:
            raise ValueError("Unexpected Godot template: " + before)
        text = text.replace(before, after)
    configuration.write_text(text)
    (ROOT / "android/.build_version").write_text("4.2.2.stable\n")
    gradle_properties = build / "gradle.properties"
    gradle_properties.write_text(gradle_properties.read_text().replace("-Xmx4536m", "-Xmx2048m"))
    app_build = build / "build.gradle"
    app_build.write_text(app_build.read_text().replace(
        "    packagingOptions {", "    packagingOptions {\n        jniLibs {\n            useLegacyPackaging true\n            keepDebugSymbols += ['**/*.so']\n        }", 1
    ))
    wrapper_config = build / "gradle/wrapper/gradle-wrapper.properties"
    distribution_url = "https\\://services.gradle.org/distributions/gradle-8.11.1-bin.zip"
    if args.gradle_distribution is not None:
        with args.gradle_distribution.open("rb") as distribution:
            if hashlib.file_digest(distribution, "sha256").hexdigest() != GRADLE_SHA256:
                raise ValueError("Gradle distribution does not match the pinned SHA256")
        distribution_url = args.gradle_distribution.resolve().as_uri()
    wrapper_config.write_text(
        "distributionBase=GRADLE_USER_HOME\n"
        "distributionPath=wrapper/dists\n"
        f"distributionUrl={distribution_url}\n"
        f"distributionSha256Sum={GRADLE_SHA256}\n"
        "networkTimeout=60000\n"
        "validateDistributionUrl=true\n"
        "zipStoreBase=GRADLE_USER_HOME\nzipStorePath=wrapper/dists\n"
    )
    wrapper = build / "gradlew"
    wrapper.chmod(0o755)
    (build / ".gdignore").touch()
    # Old editor scans can leave Godot sidecars beside generated splash/icons.
    # AAPT accepts only Android resources in res/, never *.png.import files.
    for sidecar in (build / "res").rglob("*.import"):
        sidecar.unlink()
    ET.register_namespace("android", "http://schemas.android.com/apk/res/android")
    ET.register_namespace("tools", "http://schemas.android.com/tools")
    manifest = build / "AndroidManifest.xml"
    document = ET.parse(manifest)
    application = document.getroot().find("application")
    prefix = "{http://schemas.android.com/apk/res/android}"
    backup_settings = {"allowBackup": "false"} if args.preview_no_backup else {
        "allowBackup": "true", "fullBackupContent": "@xml/vault_wars_backup_rules",
        "dataExtractionRules": "@xml/vault_wars_data_extraction_rules", "restoreAnyVersion": "false",
    }
    for key, value in backup_settings.items():
        application.set(prefix + key, value)
    document.write(manifest, encoding="utf-8", xml_declaration=True)
    native = ROOT / "native/rewarded_ads"
    sdk = os.environ.get("ANDROID_HOME", os.environ.get("ANDROID_SDK_ROOT", ""))
    if not sdk or not os.environ.get("JAVA_HOME"):
        raise ValueError("ANDROID_HOME and JAVA_HOME are required")
    (native / "local.properties").write_text("sdk.dir=" + str(Path(sdk).resolve()) + "\n")
    properties = native / "gradle.properties"
    properties.write_text("android.useAndroidX=true\norg.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8\n")
    subprocess.run([str(wrapper), "--no-daemon", "--console=plain", "--max-workers=2", "-p", str(native), "assembleDebug", "assembleRelease", ":progress:assembleDebug", ":progress:assembleRelease"], cwd=ROOT, check=True)
    output = ROOT / "addons/vault_wars_ads/bin"
    output.mkdir(parents=True, exist_ok=True)
    for variant in ["debug", "release"]:
        candidates = list((native / "build/outputs/aar").glob("*-" + variant + ".aar"))
        if len(candidates) != 1:
            raise ValueError("Missing compiled native rewarded bridge: " + variant)
        shutil.copyfile(candidates[0], output / ("rewarded_ads-" + variant + ".aar"))
        progress = list((ROOT / "native/progress/build/outputs/aar").glob("*-" + variant + ".aar"))
        if len(progress) != 1: raise ValueError("Missing native progress bridge")
        shutil.copyfile(progress[0], output / ("progress-" + variant + ".aar"))
    print("Native rewarded ads bridge compiled for Godot4.2.2")


if __name__ == "__main__":
    main()
