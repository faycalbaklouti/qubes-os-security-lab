#!/usr/bin/env python3
"""
Runs the part of dom0-updates/qubes-dom0-update that downloads updates
through the UpdateVM with --just-print-progress, for an UpdateVM whose template
is older than Qubes 4.4. qvm-run is a stand-in that fails, like it does when
the UpdateVM has no network or its repository is broken.

Before the fix the script goes on as if the download worked. After it, the
script reports an error and stops.

Environment: CORE_ADMIN_LINUX is a checkout of qubes-core-admin-linux.
"""
import os
import subprocess
import sys
import tempfile

SCRIPT = os.path.join(os.environ["CORE_ADMIN_LINUX"], "dom0-updates", "qubes-dom0-update")
START = 'if [ "$PROGRESS_REPORTING" == "1" ] && [ "$OLD_VERSION" == "0" ]; then'
END = "# Wait for download completed"

with open(SCRIPT, encoding="utf-8") as script:
    lines = script.read().splitlines()
start = next(i for i, line in enumerate(lines) if line == START)
end = next(i for i, line in enumerate(lines) if line == END)
fragment = "\n".join(lines[start:end])

PRELUDE = """
UPDATEVM=updatevm
QVMRUN_OPTS=(--quiet --pass-io)
UPDATEVM_OPTS=()
PROGRESS_REPORTING=1
OLD_VERSION=1
REMOTE_ONLY=
CHECK_ONLY=
"""
EPILOGUE = """
echo "the script went on to receive the updates"
exit 0
"""


def stand_in(directory, name, text):
    path = os.path.join(directory, name)
    with open(path, "w", encoding="utf-8") as stub_file:
        stub_file.write("#!/bin/sh\n" + text)
    os.chmod(path, 0o755)


def run(qvm_run_status):
    with tempfile.TemporaryDirectory() as tmp:
        stand_in(
            tmp,
            "qvm-run",
            "echo 'qvm-run: updatevm is not reachable' >&2\n"
            "echo 'download output'\nexit %d\n" % qvm_run_status,
        )
        stand_in(tmp, "hostname", "echo dom0\n")
        env = dict(os.environ, PATH=tmp + ":" + os.environ["PATH"])
        return subprocess.run(
            ["bash", "-c", PRELUDE + fragment + EPILOGUE],
            env=env,
            capture_output=True,
            text=True,
            check=False,
            stdin=subprocess.DEVNULL,
        )


failures = 0

failed = run(1)
print("qvm-run fails: exit status", failed.returncode)
for line in (failed.stdout + failed.stderr).splitlines():
    print("   ", line)
if failed.returncode != 1 or "went on" in failed.stdout:
    print("FAIL: a failed download of the updates is reported as a success")
    failures += 1
else:
    print("ok: a failed download stops the script with exit status 1")

worked = run(0)
print("qvm-run works: exit status", worked.returncode)
if worked.returncode != 0 or "went on" not in worked.stdout:
    print("FAIL: a working download does not go on")
    failures += 1
else:
    print("ok: a working download goes on")

sys.exit(1 if failures else 0)
