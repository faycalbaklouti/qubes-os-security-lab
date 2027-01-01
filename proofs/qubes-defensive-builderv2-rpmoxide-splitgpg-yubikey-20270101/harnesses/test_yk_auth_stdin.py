"""yk-auth must not hand the PAM password to the USB qube.

yk-auth is run on a copy whose configuration prefix points to a temporary
directory. `qvm-run` is a stand-in that records its standard input and, for the
YubiKey path, answers the challenge the way ykchalresp would. Nothing talks to
Qubes.  TREE is the checkout under test.
"""
import base64
import os
import subprocess
from pathlib import Path

import pytest

TREE = Path(os.environ["TREE"])
PASSWORD = b"typed-dom0-password\0"
SECRET_HEX = "00112233445566778899aabbccddeeff00112233"
NK3_SECRET = "abcdefghijklmnopqrst"  # 20 characters, as the script's comment


@pytest.fixture
def sandbox(tmp_path):
    prefix = tmp_path / "prefix"
    config = prefix / "etc/qubes/yk-keys"
    config.mkdir(parents=True)
    # the shipped defaults: comments only, so no login password is configured
    for name in ("login-pass", "login-pass-hashed.hex"):
        (config / name).write_text("# comment only\n")
    bin_dir = tmp_path / "bin"
    bin_dir.mkdir()
    seen = tmp_path / "qvm-run-stdin"
    stub = bin_dir / "qvm-run"
    stub.write_text(
        f"""#!/bin/bash
cat > "{seen}"
cmd="${{@: -1}}"
case "$cmd" in
    ykchalresp*)
        challenge=$(printf '%s' "$cmd" | sed -n "s/.* -x '\\(.*\\)'.*/\\1/p")
        printf '%s' "$challenge" | xxd -r -ps |
            openssl dgst -sha1 -macopt hexkey:{SECRET_HEX} -mac HMAC -r |
            cut -f1 -d ' '
        ;;
    *) echo 00000000 ;;
esac
"""
    )
    stub.chmod(0o755)
    sudo = bin_dir / "sudo"
    sudo.write_text("#!/bin/bash\ncat > /dev/null\n")
    sudo.chmod(0o755)
    script = tmp_path / "yk-auth"
    text = (TREE / "bin/yk-auth").read_text()
    assert text.count('PREFIX=""') == 1
    script.write_text(text.replace('PREFIX=""', f'PREFIX="{prefix}"'))
    script.chmod(0o755)

    def run():
        return subprocess.run(
            [str(script)],
            input=PASSWORD,
            capture_output=True,
            timeout=30,
            env={
                "PATH": f"{bin_dir}:/usr/bin:/bin",
                "YKAUTH_REXEC": "1",
            },
        )

    return config, seen, run


def test_yubikey_path_does_not_forward_password(sandbox):
    config, seen, run = sandbox
    (config / "yk-slot").write_text("2\n")
    (config / "yk-secret-key.hex").write_text(SECRET_HEX + "\n")
    result = run()
    assert seen.read_bytes() == b""
    # normal use: the correct response still unlocks
    assert result.returncode == 0, result.stderr


def test_nitrokey_path_does_not_forward_password(sandbox):
    config, seen, run = sandbox
    secret = base64.b32encode(NK3_SECRET.encode()).decode()
    (config / "nk-hotp-secret").write_text(secret + "\n")
    run()
    assert seen.read_bytes() == b""
