#!/usr/bin/env python3
"""Builds the real input-proxy-receiver with ASan and runs it with --name.

The receiver frees the device name at exit. With --name, the name was a
pointer into argv, so the program has to end without an ASan report.

Environment: INPUT_PROXY is a checkout of qubes-app-linux-input-proxy.
"""
import os
import subprocess
import sys
import tempfile

SRC = os.path.join(os.environ["INPUT_PROXY"], "src")


def main():
    with tempfile.TemporaryDirectory() as tmp:
        binary = os.path.join(tmp, "input-proxy-receiver")
        build = subprocess.run(
            ["cc", "-g", "-Wall", "-Wextra", "-Werror", "-std=gnu99",
             "-Wno-missing-braces", "-Wno-missing-field-initializers",
             "-fsanitize=address,undefined", "-fno-omit-frame-pointer",
             "-o", binary,
             os.path.join(SRC, "input-proxy-receiver.c"),
             os.path.join(SRC, "common.c")])
        if build.returncode != 0:
            return 2
        # no capabilities arrive on stdin, so the receiver stops right after
        # parsing its options and goes through the cleanup at the end
        run = subprocess.run(
            [binary, "--keyboard", "--name", "Test device"],
            stdin=subprocess.DEVNULL, capture_output=True, text=True,
            env=dict(os.environ, ASAN_OPTIONS="detect_leaks=1"))
    if "Sanitizer" in run.stderr:
        print("FAIL: sanitizer report with --name")
        print(run.stderr.splitlines()[1] if len(run.stderr.splitlines()) > 1 else "")
        return 1
    print("ok: input-proxy-receiver --name ended without a sanitizer report")
    return 0


if __name__ == "__main__":
    sys.exit(main())
