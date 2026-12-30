#!/usr/bin/env python3
"""
Checks for securedrop-workstation. Usage: securedrop-workstation.py REPO_DIR

1. copy_admin_config() with a vault that lists a name with a path in it.
   It runs the real function with a qvm-run that runs commands locally.
2. confirm_submission_privkey_fingerprint() with a real key whose user ID
   looks like a fingerprint line. It runs the real gpg2.
Exit status is 1 when a check fails.
"""

import os
import shutil
import subprocess
import sys
import tempfile
import types
from pathlib import Path

sys.dont_write_bytecode = True
repo = Path(sys.argv[1]).resolve()
sys.path.insert(0, str(repo))
os.chdir(repo)

from tests import dom0_stubs  # noqa: E402,F401  (stubs for the dom0 only modules)

from securedrop_manage import tails_import  # noqa: E402
from securedrop_manage.config_types import ValidationError  # noqa: E402
from securedrop_manage.validate import JournalistConfigValidator  # noqa: E402

failed = 0


def report(ok: bool, text: str) -> None:
    global failed
    print(("PASS: " if ok else "FAIL: ") + text)
    if not ok:
        failed += 1


def check_vault_file_names() -> None:
    tmp = Path(tempfile.mkdtemp(prefix="sdw-names-"))
    try:
        bin_dir = tmp / "bin"
        bin_dir.mkdir()
        usb = tmp / "TailsData/securedrop-admin"
        usb_ssh = tmp / "TailsData/openssh-client"
        staging = tmp / "sd-admin/.securedrop-admin-import"
        staging.parent.mkdir()
        usb.mkdir(parents=True)
        usb_ssh.mkdir()
        (usb_ssh / "id_rsa").write_text("private\n")
        (usb_ssh / "id_rsa.pub").write_text("public\n")
        (usb / "site-specific").write_text("app_hostname: app\n")
        # A file that a compromised vault wants to write into sd-admin
        (tmp / "escape").write_text("from vault\n")
        # qvm-run [--pass-io] VM COMMAND: run the command here. The listing that
        # vault prints for `find` is the one a compromised vault would print.
        (bin_dir / "qvm-run").write_text(
            "#!/bin/sh\n"
            'while [ "${1#-}" != "$1" ]; do shift; done\n'
            "shift\n"
            'case "$*" in\n'
            "  find*) printf '../../escape\\nsite-specific\\n' ;;\n"
            '  *) exec sh -c "$*" ;;\n'
            "esac\n"
        )
        (bin_dir / "qvm-run").chmod(0o755)
        (bin_dir / "securedrop-set-site-specific").write_text("#!/bin/sh\nexit 0\n")
        (bin_dir / "securedrop-set-site-specific").chmod(0o755)

        old_path = os.environ["PATH"]
        os.environ["PATH"] = f"{bin_dir}:{old_path}"
        tails_import.TAILS_ADMIN_CONFIG_PATH = usb
        tails_import.TAILS_SSH_PATH = usb_ssh
        tails_import.SD_ADMIN_STAGING_PATH = str(staging)
        tails_import.SD_ADMIN_CONFIG_PATH = str(tmp / "sd-admin/config")
        tails_import.SD_ADMIN_SSH_PATH = str(tmp / "sd-admin/ssh")
        raised = None
        try:
            tails_import.copy_admin_config()
        except tails_import.ManageException as err:
            raised = err
        except Exception as err:  # noqa: BLE001
            print(f"info: unexpected {type(err).__name__}: {err}")
        finally:
            os.environ["PATH"] = old_path

        escaped = tmp / "sd-admin/escape"
        print(f"info: file written outside the staging directory: {escaped.exists()}")
        report(not escaped.exists(), "a name with a path does not leave the staging directory")
        report(raised is not None, "a name with a path is refused with a ManageException")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


def check_fingerprint_in_user_id() -> None:
    home = Path(tempfile.mkdtemp(prefix="sdw-gpg-"))
    home.chmod(0o700)
    try:
        env = dict(os.environ, GNUPGHOME=str(home))
        spoof = "A" * 40
        params = (
            "Key-Type: eddsa\nKey-Curve: ed25519\nKey-Usage: sign\n"
            f"Name-Real: spoof      {spoof}\nExpire-Date: 0\n%no-protection\n%commit\n"
        )
        subprocess.run(
            ["gpg", "--batch", "--quiet", "--generate-key"],
            input=params,
            text=True,
            env=env,
            check=True,
            stderr=subprocess.DEVNULL,
        )
        key = home / "key.sec"
        key.write_text(
            subprocess.check_output(["gpg", "--armor", "--export-secret-keys"], env=env, text=True)
        )
        colons = subprocess.check_output(
            ["gpg", "--with-colons", "--list-secret-keys"], env=env, text=True
        )
        real = next(
            line.split(":")[9] for line in colons.splitlines() if line.startswith("fpr:")
        )
        # keep gpg2 away from the real ~/.gnupg
        os.environ["GNUPGHOME"] = str(home)

        validator = object.__new__(JournalistConfigValidator)
        validator.secret_key_filepath = str(key)

        validator.config = types.SimpleNamespace(submission_key_fpr=spoof)
        try:
            validator.confirm_submission_privkey_fingerprint()
            spoof_result = "accepted"
        except ValidationError:
            spoof_result = "rejected"
        print(f"info: configured fingerprint from the user ID: {spoof_result}")
        report(spoof_result == "rejected", "a fingerprint copied into a user ID is rejected")

        validator.config = types.SimpleNamespace(submission_key_fpr=real)
        try:
            validator.confirm_submission_privkey_fingerprint()
            real_result = "accepted"
        except ValidationError:
            real_result = "rejected"
        print(f"info: configured fingerprint of the key: {real_result}")
        report(real_result == "accepted", "the real fingerprint of the key is accepted")
    finally:
        shutil.rmtree(home, ignore_errors=True)


check_vault_file_names()
check_fingerprint_in_user_id()
print(f"checks failed: {failed}")
sys.exit(1 if failed else 0)
