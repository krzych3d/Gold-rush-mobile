#!/usr/bin/env python3
"""Use the publisher's persistent signing identity; never create a replacement."""
import base64
import json
import hashlib
import os
from pathlib import Path
import subprocess

NAMES = ["ANDROID_KEYSTORE_BASE64", "ANDROID_KEYSTORE_PASSWORD", "ANDROID_KEY_ALIAS", "ANDROID_KEY_PASSWORD"]


def main():
    if any(not os.environ.get(name) for name in NAMES):
        raise SystemExit("Configure all four ANDROID_KEYSTORE/KEY signing secrets. A new random key would prevent existing players from updating safely.")
    content = base64.b64decode(os.environ[NAMES[0]], validate=True)
    if not 100 <= len(content) <= 1024 * 1024:
        raise ValueError("Invalid signing keystore size")
    path = Path(os.environ["RUNNER_TEMP"]) / "vault-wars-signing.keystore"
    path.touch(mode=0o600)
    path.chmod(0o600)
    path.write_bytes(content)
    # Validate the keystore without putting passwords in command-line arguments.
    keytool = Path(os.environ["JAVA_HOME"]) / "bin/keytool"
    subprocess.run([str(keytool), "-list", "-keystore", str(path), "-alias", os.environ[NAMES[2]], "-storepass:env", NAMES[1]], check=True, stdout=subprocess.DEVNULL)
    certificate = subprocess.check_output([str(keytool), "-exportcert", "-keystore", str(path), "-alias", os.environ[NAMES[2]], "-storepass:env", NAMES[1]])
    expected = (Path(__file__).resolve().parents[1] / "config/android_signing_certificate.sha256").read_text().strip().lower()
    if hashlib.sha256(certificate).hexdigest() != expected:
        raise SystemExit("Signing certificate differs from the published app. Plan a save migration before replacing the signing identity.")
    # Godot4.2 uses one password for store and key. Rewrap the SAME signing key
    # in a temporary PKCS12 file without changing its certificate/identity.
    export_key = path.with_name("vault-wars-godot-export.p12")
    previous_umask = os.umask(0o077)
    try:
        subprocess.run([str(keytool), "-importkeystore", "-noprompt", "-srckeystore", str(path), "-srcalias", os.environ[NAMES[2]], "-srcstorepass:env", NAMES[1], "-srckeypass:env", NAMES[3], "-destkeystore", str(export_key), "-deststoretype", "PKCS12", "-destalias", os.environ[NAMES[2]], "-deststorepass:env", NAMES[3], "-destkeypass:env", NAMES[3]], check=True, stdout=subprocess.DEVNULL)
    finally:
        os.umask(previous_umask)
    preset = Path(__file__).resolve().parents[1] / "export_presets.cfg"
    data = preset.read_text()
    for key, value in {"keystore/debug": str(export_key), "keystore/debug_user": os.environ[NAMES[2]], "keystore/debug_password": os.environ[NAMES[3]]}.items():
        data += "\n" + key + "=" + json.dumps(value) + "\n"
    preset.write_text(data)
    print("Configured the persistent publisher signing identity")


if __name__ == "__main__":
    main()
