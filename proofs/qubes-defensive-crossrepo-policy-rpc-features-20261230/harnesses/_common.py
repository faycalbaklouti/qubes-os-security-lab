"""Helpers shared by the harnesses.

Each harness gets the checkouts it composes in environment variables
(CORE_ADMIN, CORE_QREXEC, ...), set by verify.sh. A harness exits with 0
only when the behavior after the fix holds.
"""

import os
import sys


def checkout(name):
    """Add the checkout named by the environment variable to sys.path."""
    path = os.environ[name]
    sys.path.insert(0, path)
    return path


def read(root, relative):
    with open(os.path.join(root, relative), encoding="utf-8") as stream:
        return stream.read()


def expect(condition, ok, failed):
    """Print the decisive line and return whether the check held."""
    print(("ok: " if condition else "FAIL: ") + (ok if condition else failed))
    return bool(condition)


def finish(results):
    good = all(results)
    print("VERDICT: " + ("pass" if good else "fail"))
    sys.exit(0 if good else 1)
