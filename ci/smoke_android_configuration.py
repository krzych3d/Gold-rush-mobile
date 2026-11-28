#!/usr/bin/env python3
"""Offline checks for the backup whitelist and publisher signing failure paths."""
import base64
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
FILES = {"account_progress.cfg", "account_progress.cfg.bak", "account_wallet.cfg", "account_wallet.cfg.bak", "wardrobe.cfg", "wardrobe.cfg.bak", "presentation.cfg"}


def main():
    resources = ROOT / "native/progress/src/main/res/xml"
    legacy = ET.parse(resources / "vault_wars_backup_rules.xml").getroot()
    modern = ET.parse(resources / "vault_wars_data_extraction_rules.xml").getroot()
    for group in [legacy, modern.find("cloud-backup"), modern.find("device-transfer")]:
        assert group is not None
        assert {entry.attrib["path"] for entry in group} == FILES
        assert all(entry.tag == "include" and entry.attrib["domain"] == "file" for entry in group)
    assert 'user_data_backup/allow=true' in (ROOT / "export_presets.cfg").read_text()
    pin = (ROOT / "config/android_signing_certificate.sha256").read_text().strip()
    assert len(bytes.fromhex(pin)) == 32
    keytool = shutil.which("keytool")
    assert keytool, "JDK keytool is needed to check signing configuration"
    with tempfile.TemporaryDirectory(prefix="vault-signing-test-") as temporary:
        fixture = Path(temporary)
        (fixture / "ci").mkdir()
        (fixture / "config").mkdir()
        shutil.copyfile(ROOT / "ci/configure_signing.py", fixture / "ci/configure_signing.py")
        keystore = fixture / "fixture.jks"
        env = dict(os.environ, JAVA_HOME=str(Path(keytool).resolve().parents[1]), RUNNER_TEMP=str(fixture), ANDROID_KEY_ALIAS="fixture", ANDROID_KEYSTORE_PASSWORD="test-store-pass", ANDROID_KEY_PASSWORD="test-key-pass")
        subprocess.run([keytool, "-genkeypair", "-noprompt", "-storetype", "JKS", "-keystore", str(keystore), "-alias", "fixture", "-storepass:env", "ANDROID_KEYSTORE_PASSWORD", "-keypass:env", "ANDROID_KEY_PASSWORD", "-dname", "CN=Offline fixture", "-keyalg", "RSA", "-keysize", "2048", "-validity", "1"], env=env, check=True, capture_output=True)
        certificate = subprocess.check_output([keytool, "-exportcert", "-keystore", str(keystore), "-alias", "fixture", "-storepass:env", "ANDROID_KEYSTORE_PASSWORD"], env=env, stderr=subprocess.DEVNULL)
        expected = hashlib.sha256(certificate).hexdigest()
        pin_file = fixture / "config/android_signing_certificate.sha256"
        pin_file.write_text(expected)
        env["ANDROID_KEYSTORE_BASE64"] = base64.b64encode(keystore.read_bytes()).decode()
        preset = fixture / "export_presets.cfg"
        original = '[preset.0]\nname="Android"\n[preset.0.options]\n'
        preset.write_text(original)
        result = subprocess.run(["python3", str(fixture / "ci/configure_signing.py")], env=env, capture_output=True, text=True)
        assert result.returncode == 0, result.stderr
        exported = fixture / "vault-wars-godot-export.p12"
        assert exported.stat().st_mode & 0o077 == 0, "Signing material has public permissions"
        exported_cert = subprocess.check_output([keytool, "-exportcert", "-keystore", str(exported), "-alias", "fixture", "-storepass:env", "ANDROID_KEY_PASSWORD"], env=env)
        assert certificate == exported_cert, "Rewrapping changed the signing identity"
        assert "keystore/debug_password=" in preset.read_text()
        for password in [env["ANDROID_KEY_PASSWORD"], env["ANDROID_KEYSTORE_PASSWORD"]]:
            assert password not in result.stdout + result.stderr
        preset.write_text(original)
        pin_file.write_text("00" * 32)
        result = subprocess.run(["python3", str(fixture / "ci/configure_signing.py")], env=env, capture_output=True)
        assert result.returncode != 0 and preset.read_text() == original, "An incompatible certificate can replace the published signing identity"
        env.pop("ANDROID_KEYSTORE_BASE64")
        result = subprocess.run(["python3", str(fixture / "ci/configure_signing.py")], env=env, capture_output=True)
        assert result.returncode != 0 and preset.read_text() == original, "Missing signing secrets generate a replacement key"
    print("Android configuration PASSED: exact backup whitelist, same-key conversion, private permissions, incompatible/missing signer rejected")


if __name__ == "__main__":
    main()
