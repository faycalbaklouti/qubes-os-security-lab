#!/usr/bin/env python3
"""
Check for the log saver of securedrop-client. Usage: securedrop-client-log.py REPO_DIR

It runs the real log_saver.main() with a small stand-in for the redis client. The
second message cannot be decoded, so the saver has to clean up and exit.
"""

import atexit
import io
import os
import shutil
import sys
import tempfile
import types
from contextlib import redirect_stderr
from pathlib import Path

sys.dont_write_bytecode = True
repo = Path(sys.argv[1]).resolve() / "log"
sys.path.insert(0, str(repo))

TMP = tempfile.mkdtemp(prefix="sdc-log-")
atexit.register(shutil.rmtree, TMP, ignore_errors=True)
os.environ["HOME"] = TMP


class FakeRedis:
    messages = [b"vm::first line", b"\xff\xfe not utf-8"]

    def blpop(self, name):
        return name, self.messages.pop(0)


sys.modules["redis"] = types.SimpleNamespace(Redis=FakeRedis)

from log_server import log_saver  # noqa: E402

errors = io.StringIO()
status = None
try:
    with redirect_stderr(errors):
        log_saver.main()
except SystemExit as err:
    status = err.code
except Exception as err:
    status = f"{type(err).__name__}: {err}"

print(f"info: result of main(): {status!r}")
print(f"info: first line of stderr: {errors.getvalue().splitlines()[0] if errors.getvalue() else ''!r}")
if status == 1:
    print("PASS: the saver cleans up and exits with status 1 after a bad message")
    print("checks failed: 0")
    sys.exit(0)
print("FAIL: the saver cleans up and exits with status 1 after a bad message")
print("checks failed: 1")
sys.exit(1)
