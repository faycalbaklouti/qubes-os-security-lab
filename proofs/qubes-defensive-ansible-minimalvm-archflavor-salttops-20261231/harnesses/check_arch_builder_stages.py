#!/usr/bin/env python3
"""Run the Arch template stage scripts against a stub chroot and report which
pacman commands they would run.

usage: check_arch_builder_stages.py PATH_TO_qubes-builder-archlinux

Exit status 0 means every expectation holds.
"""
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

PROXY = "http://127.0.0.1:8082/"

STUBS = {
    # arch-chroot-lite stand-in: record the command instead of running it
    "arch-chroot-lite": '#!/bin/sh\nprintf "%s\\n" "$*" >> "$STAGE_LOG"\n',
}
BIN_STUBS = {
    "su": '#!/bin/sh\nshift\nexec sh -c "$1"\n',
    "sudo": '#!/bin/sh\nexec "$@"\n',
    "bsdtar": '#!/bin/sh\nexec tar "$@"\n',
}


def run_stage(repo, stage, flavor, work):
    content = work / "content"
    if not content.exists():
        shutil.copytree(repo / "template_archlinux", content)
        (content / "arch-chroot-lite").write_text(STUBS["arch-chroot-lite"])
        (content / "arch-chroot-lite").chmod(0o755)
    bindir = work / "bin"
    bindir.mkdir(exist_ok=True)
    for name, text in BIN_STUBS.items():
        (bindir / name).write_text(text)
        (bindir / name).chmod(0o755)
    install = work / "install"
    for sub in ("etc/pacman.d", "etc/udev/rules.d", "lib/modules"):
        (install / sub).mkdir(parents=True, exist_ok=True)
    for name in ("etc/pacman.conf", "etc/pacman.d/mirrorlist", "etc/fstab",
                 "etc/locale.gen"):
        (install / name).touch()
    (work / "pkgs/pkgs").mkdir(parents=True, exist_ok=True)
    log = work / f"{stage}.{flavor or 'default'}.log"
    log.write_text("")
    env = dict(
        os.environ,
        PATH=f"{bindir}:{os.environ['PATH']}",
        STAGE_LOG=str(log),
        TEMPLATE_CONTENT_DIR=str(content),
        INSTALL_DIR=str(install),
        CACHE_DIR=str(work / "cache"),
        PACKAGES_DIR=str(work / "pkgs"),
        REPO_PROXY=PROXY,
        VERBOSE="0",
        DEBUG="0",
        TEMPLATE_FLAVOR=flavor,
    )
    subprocess.run(
        ["bash", str(content / stage)],
        env=env, check=True, stdout=subprocess.DEVNULL,
    )
    return log.read_text()


def main():
    repo = Path(sys.argv[1]).resolve()
    failures = []
    with tempfile.TemporaryDirectory(prefix="arch-stages.") as tmp:
        for flavor, want_recommended in (("", True), ("minimal", False)):
            work = Path(tmp) / (flavor or "default")
            work.mkdir()
            log = run_stage(repo, "04_install_qubes.sh", flavor, work)
            has = "qubes-vm-recommended" in log
            print(f"flavor={flavor or 'default'!r}: "
                  f"qubes-vm-recommended installed: {has}")
            if has != want_recommended:
                failures.append(f"flavor {flavor!r}: recommended={has}")
            log = run_stage(repo, "02_install_groups.sh", flavor, work)
            pacman = [ln for ln in log.splitlines() if "pacman -S" in ln]
            ok = all(f"https_proxy='{PROXY}'" in ln for ln in pacman)
            print(f"flavor={flavor or 'default'!r}: "
                  f"pacman calls with https_proxy set: {ok} ({len(pacman)})")
            if not ok or len(pacman) < 2:
                failures.append(f"flavor {flavor!r}: https_proxy missing")
    for failure in failures:
        print("FAIL", failure)
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
