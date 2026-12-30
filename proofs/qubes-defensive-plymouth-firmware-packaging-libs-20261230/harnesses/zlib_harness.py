#!/usr/bin/env python3
"""Builds the RPMs of zlib.spec.in in REPO_DIR and lists what they hold.

rpmbuild builds the real zlib tarball with the spec of REPO_DIR, once with the
default options and once with the option minizip. The tarball is checked against
the SHA-512 file of the repository. It comes from the GitHub release of the same
version, because zlib.net keeps only the newest version. --nodeps skips the
BuildRequires, which only name tools of the build host. Needs rpmbuild, rpm,
autoreconf, make and gcc.

REPO_DIR      checkout of qubes-zlib
VERIFY_TMP    scratch directory (the tarball is kept there)
ZLIB_TARBALL  optional path of zlib-VERSION.tar.xz
"""
import glob
import hashlib
import os
import shutil
import subprocess
import sys
import tempfile
import urllib.request

repo = os.environ["REPO_DIR"]
scratch = os.environ.get("VERIFY_TMP") or tempfile.gettempdir()
failed = 0


def error(text):
    print("    ERROR  %s" % text)
    sys.exit(2)


def read(name):
    with open(os.path.join(repo, name), encoding="utf-8") as f:
        return f.read()


def check(label, ok, detail=""):
    global failed
    print("    %s   %s" % ("ok  " if ok else "FAIL", label))
    if not ok:
        print("         %s" % detail)
        failed += 1


def fetch_tarball(version, name):
    path = os.environ.get("ZLIB_TARBALL") or os.path.join(scratch, name)
    if not os.path.exists(path):
        url = "https://github.com/madler/zlib/releases/download/v%s/%s" % (version, name)
        try:
            urllib.request.urlretrieve(url, path)
        except OSError as e:
            error("cannot fetch %s: %s" % (url, e))
    with open(path, "rb") as f:
        digest = hashlib.sha512(f.read()).hexdigest()
    if digest != read(name + ".sha512").split()[0]:
        error("%s does not match its SHA-512 file" % name)
    return path


def build(work, name, tarball, options):
    top = os.path.join(work, name)
    os.makedirs(os.path.join(top, "SOURCES"))
    os.makedirs(os.path.join(top, "SPECS"))
    shutil.copy(tarball, os.path.join(top, "SOURCES"))
    spec = os.path.join(top, "SPECS", "zlib.spec")
    with open(spec, "w", encoding="utf-8") as f:
        f.write(read("zlib.spec.in").replace("@VERSION@", read("version").strip())
                .replace("@REL@", read("rel").strip()).replace("@CHANGELOG@", ""))
    r = subprocess.run(["rpmbuild", "--nodeps", "--define", "_topdir " + top, "--define", "dist .fc32"]
                       + options + ["-bb", spec], capture_output=True, text=True)
    if r.returncode:
        error("rpmbuild %s failed: %s" % (" ".join(options), "".join(r.stdout.splitlines(True)[-5:]).strip()))
    return sorted(glob.glob(os.path.join(top, "RPMS", "*", "*.rpm")))


def query(rpm, fmt, *args):
    r = subprocess.run(["rpm", "-qp"] + list(args) + ["--qf", fmt, rpm], capture_output=True, text=True)
    if r.returncode:
        error("rpm -qp failed: %s" % r.stderr.strip())
    return r.stdout


def names(rpms):
    return sorted(query(r, "%{name}") for r in rpms)


def files(rpms):
    return [line for r in rpms for line in query(r, "[%{FILENAMES}\\n]").splitlines()]


version = read("version").strip()
work = tempfile.mkdtemp(prefix="zlib", dir=scratch)
try:
    tarball = fetch_tarball(version, "zlib-%s.tar.xz" % version)
    default = build(work, "default", tarball, [])
    default_names, default_files = names(default), files(default)
    optin_names = names(build(work, "optin", tarball, ["--with", "minizip"]))
finally:
    shutil.rmtree(work, ignore_errors=True)

minizip_libs = [name for name in default_files if "/libminizip" in name]
check("the default build makes zlib, zlib-devel and zlib-static only",
      default_names == ["zlib", "zlib-devel", "zlib-static"], "packages: " + " ".join(default_names))
check("the default build has no libminizip", not minizip_libs, "found: " + " ".join(minizip_libs))
check("the default build still has libz.so, libz.a, zlib.h and zlib.pc",
      all(any(name.endswith(suffix) for name in default_files)
          for suffix in ("/libz.so.%s" % version, "/libz.a", "/zlib.h", "/zlib.pc")),
      "files: " + " ".join(default_files))
check("a build with the option minizip makes minizip-compat and minizip-compat-devel",
      {"minizip-compat", "minizip-compat-devel"} <= set(optin_names), "packages: " + " ".join(optin_names))
print("    %d checks failed" % failed if failed else "    all checks passed")
sys.exit(1 if failed else 0)
