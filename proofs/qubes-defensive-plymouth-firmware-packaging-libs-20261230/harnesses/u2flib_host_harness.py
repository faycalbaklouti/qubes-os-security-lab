#!/usr/bin/env python3
"""Runs the unit tests of old-qubes-python-u2flib-host against the sources in REPO_DIR.

The checkout has no yubicommon, which is a git submodule, so the two files of
it that the package needs come from the real python-u2flib-host 3.0.3 sdist
(checked against its SHA-256). Two stand-ins make the tests runnable here: a
module hid without devices, so the tests that need a real U2F key are skipped,
and a signer() method for the elliptic curve keys of cryptography, which
dropped it in version 37 and which the soft token still calls. The sources
come from REPO_DIR and the tests from TESTS_DIR, so that the tests of the
patched tree can be run against the sources of the base commit.

REPO_DIR    checkout of old-qubes-python-u2flib-host
TESTS_DIR   directory of the tests (default: test in REPO_DIR)
U2F_SDIST   optional path of python-u2flib-host-3.0.3.tar.gz, otherwise it is fetched
VERIFY_TMP  scratch directory
"""
import hashlib
import os
import shutil
import sys
import tarfile
import tempfile
import unittest
import urllib.request

repo = os.environ["REPO_DIR"]
tests = os.environ.get("TESTS_DIR") or os.path.join(repo, "test")
SDIST_URL = ("https://files.pythonhosted.org/packages/source/p/python-u2flib-host/"
             "python-u2flib-host-3.0.3.tar.gz")
SDIST_SHA256 = "ab678b9dc29466a779efcaa2f0150dce35059a7d17680fc26057fa599a53fc0a"
VENDORED = "python-u2flib-host-3.0.3/u2flib_host/yubicommon/"

HID_STAND_IN = '''def enumerate(vendor_id=0, product_id=0):
    return []


class device(object):
    pass
'''


def error(text):
    print("    ERROR  %s" % text)
    sys.exit(2)


def install_signer():
    from cryptography.hazmat.primitives import serialization
    from cryptography.hazmat.primitives.asymmetric import ec

    if hasattr(ec.generate_private_key(ec.SECP256R1()), "signer"):
        return

    class Signer(object):
        def __init__(self, key, algorithm):
            self.key, self.algorithm, self.data = key, algorithm, b""

        def update(self, data):
            self.data += data

        def finalize(self):
            return self.key.sign(self.data, self.algorithm)

    class Key(object):
        def __init__(self, key):
            self.key = key

        def __getattr__(self, name):
            return getattr(self.key, name)

        def signer(self, algorithm):
            return Signer(self.key, algorithm)

    generate, load = ec.generate_private_key, serialization.load_pem_private_key
    ec.generate_private_key = lambda *a, **k: Key(generate(*a, **k))
    serialization.load_pem_private_key = lambda *a, **k: Key(load(*a, **k))


def build_package(work):
    pkg = os.path.join(work, "pkg")
    os.makedirs(os.path.join(pkg, "u2flib_host", "yubicommon"))
    for name in os.listdir(os.path.join(repo, "u2flib_host")):
        if name.endswith(".py"):
            shutil.copy(os.path.join(repo, "u2flib_host", name), os.path.join(pkg, "u2flib_host"))
    shutil.copytree(tests, os.path.join(pkg, "test"))
    with open(os.path.join(pkg, "hid.py"), "w") as f:
        f.write(HID_STAND_IN)
    sdist = os.environ.get("U2F_SDIST")
    if not sdist:
        sdist = os.path.join(work, "sdist.tar.gz")
        try:
            urllib.request.urlretrieve(SDIST_URL, sdist)
        except OSError as e:
            error("cannot fetch %s: %s" % (SDIST_URL, e))
    with open(sdist, "rb") as f:
        if hashlib.sha256(f.read()).hexdigest() != SDIST_SHA256:
            error("the sdist does not match its SHA-256")
    with tarfile.open(sdist) as tar:
        for name in ("__init__.py", "compat.py"):
            data = tar.extractfile(VENDORED + name).read()
            with open(os.path.join(pkg, "u2flib_host", "yubicommon", name), "wb") as f:
                f.write(data)
    return pkg


class Result(unittest.TestResult):
    def report(self, status, test, err=None):
        print("    %s   %s" % (status, test.id()))
        if err:
            print("         %s: %s" % (err[0].__name__, str(err[1]).splitlines()[0] if str(err[1]) else ""))

    def addSuccess(self, test):
        self.report("ok  ", test)

    def addFailure(self, test, err):
        super().addFailure(test, err)
        self.report("FAIL", test, err)

    def addError(self, test, err):
        super().addError(test, err)
        self.report("FAIL", test, err)

    def addSkip(self, test, reason):
        super().addSkip(test, reason)
        print("    skip   %s (%s)" % (test.id(), reason))


work = tempfile.mkdtemp(prefix="u2flib", dir=os.environ.get("VERIFY_TMP") or None)
try:
    pkg = build_package(work)
    install_signer()
    sys.path.insert(0, pkg)
    suite = unittest.TestLoader().discover(os.path.join(pkg, "test"), top_level_dir=pkg)
    result = Result()
    suite.run(result)
finally:
    shutil.rmtree(work, ignore_errors=True)

failed = len(result.failures) + len(result.errors)
print("    %d of %d tests failed" % (failed, result.testsRun) if failed else "    all %d tests passed" % result.testsRun)
sys.exit(1 if failed else 0)
