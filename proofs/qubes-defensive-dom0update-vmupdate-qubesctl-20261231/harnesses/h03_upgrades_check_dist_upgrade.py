#!/usr/bin/env python3
"""
Runs the real package-managers/upgrades-installed-check on a Debian qube where
a new kernel is waiting. apt-get is a stand-in that behaves like apt: "upgrade"
holds the kernel back because it needs a new package, and "dist-upgrade"
installs it.

Before the fix the script prints "true" (all updates installed), and
upgrades-status-notify tells dom0 to clear updates-available. After it the
script prints "false".

Environment: CORE_AGENT_LINUX is a checkout of qubes-core-agent-linux.
"""
import os
import subprocess
import sys
import tempfile

SCRIPT = os.path.join(
    os.environ["CORE_AGENT_LINUX"], "package-managers", "upgrades-installed-check"
)
APT_GET = r"""#!/bin/sh
case "$*" in
*"-s upgrade"*)
    echo "The following packages have been kept back:"
    echo "  linux-image-amd64"
    echo "0 upgraded, 0 newly installed, 0 to remove and 1 not upgraded."
    ;;
*"-s dist-upgrade"*)
    echo "Inst linux-image-6.1.0-99-amd64 (6.1.99-1 Debian-Security:12/stable-security [amd64])"
    echo "Inst linux-image-amd64 [6.1.98-1] (6.1.99-1 Debian-Security:12/stable-security [amd64])"
    echo "1 upgraded, 1 newly installed, 0 to remove and 0 not upgraded."
    ;;
esac
"""

with tempfile.TemporaryDirectory() as tmp:
    os.makedirs(os.path.join(tmp, "etc"))
    os.makedirs(os.path.join(tmp, "bin"))
    open(os.path.join(tmp, "etc", "debian_version"), "w", encoding="utf-8").close()
    with open(os.path.join(tmp, "bin", "apt-get"), "w", encoding="utf-8") as apt:
        apt.write(APT_GET)
    os.chmod(os.path.join(tmp, "bin", "apt-get"), 0o755)
    # the script looks at /etc/debian_version, point it at the stand-in
    with open(SCRIPT, encoding="utf-8") as script:
        text = script.read().replace("/etc/", tmp + "/etc/")
    copy = os.path.join(tmp, "upgrades-installed-check")
    with open(copy, "w", encoding="utf-8") as out:
        out.write(text)
    env = dict(os.environ, PATH=os.path.join(tmp, "bin") + ":" + os.environ["PATH"])
    run = subprocess.run(
        ["bash", copy, "skip-refresh"],
        env=env,
        capture_output=True,
        text=True,
        check=False,
        stdin=subprocess.DEVNULL,
    )

print("exit status", run.returncode, "output", repr(run.stdout.strip()))
if run.stdout.strip() != "false":
    print("FAIL: the check says all updates are installed, a kernel is waiting")
    sys.exit(1)
print("ok: the check sees the update that needs dist-upgrade")
