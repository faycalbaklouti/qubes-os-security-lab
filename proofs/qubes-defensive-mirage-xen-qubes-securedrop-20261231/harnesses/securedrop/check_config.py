#!/usr/bin/env python3
"""Checks for configure_onion_service.py and the MIME handling files.

Usage: check_config.py <securedrop-client tree> <securedrop-workstation tree>
"""

import importlib.util
import os
import sys
import tempfile
from pathlib import Path

client = Path(sys.argv[1])
workstation = Path(sys.argv[2])
failures = 0


def check(name, ok):
    global failures
    print(f"{'PASS' if ok else 'FAIL'}: {name}")
    if not ok:
        failures += 1


# The script imports qubesdb unless it runs under pytest
os.environ.setdefault("PYTEST_VERSION", "1")
spec = importlib.util.spec_from_file_location(
    "configure_onion_service", client / "proxy" / "configure_onion_service.py"
)
onion = importlib.util.module_from_spec(spec)
spec.loader.exec_module(onion)


def auth_entry(origin):
    with tempfile.TemporaryDirectory() as tmp:
        onion.setup_journalist_access(Path(tmp) / "authdir", "KEY", origin)
        return (Path(tmp) / "authdir" / onion.CTOR_KEY_FILENAME).read_text()


for origin in ("http://abc.onion", "https://abc.onion", "abc.onion", "http://abc.onion/"):
    check(
        f"origin {origin!r} gives the entry for abc.onion",
        auth_entry(origin) == "abc.onion:descriptor:x25519:KEY",
    )


def default_applications(path):
    lines = path.read_text().splitlines()
    assert lines[0] == "[Default Applications]"
    return dict(line.split("=", 1) for line in lines[1:] if line and not line.startswith("#"))


sd_devices = default_applications(client / "workstation-config" / "mimeapps.list.sd-devices")
fixture = default_applications(workstation / "tests" / "vars" / "sd-devices.mimeapps")
for mime in (
    "application/msword",
    "application/vnd.rar",
    "image/avif",
    "image/heic",
    "image/heif",
    "image/vnd.djvu",
):
    check(
        f"sd-devices opens {mime} in a disposable qube",
        sd_devices.get(mime) == "open-in-dvm.desktop;",
    )
    check(
        f"the workstation test fixture for sd-devices expects {mime}",
        fixture.get(mime) == "open-in-dvm.desktop;",
    )

sys.exit(1 if failures else 0)
