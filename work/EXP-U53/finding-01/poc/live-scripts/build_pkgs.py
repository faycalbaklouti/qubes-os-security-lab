#!/usr/bin/env python3
import shutil
import subprocess
import sys
from pathlib import Path

variant = sys.argv[1]
work = Path("/srv/lanes/EXP-U53/work")
repo = work / f"repo-{variant}"
ver = (repo / "version").read_text().strip()
rel = "1" if variant == "stock" else "2.fix"
pkg_out = work / f"pkg-{variant}"
pkg_out.mkdir(parents=True, exist_ok=True)
rpmtop = work / f"rpmbuild-{variant}"
for d in ("BUILD", "RPMS", "SOURCES", "SPECS", "SRPMS"):
    (rpmtop / d).mkdir(parents=True, exist_ok=True)

tarball = rpmtop / "SOURCES" / f"qubes-split-browser-{ver}.tar.gz"
with open(tarball, "wb") as f:
    subprocess.run(
        ["git", "-C", str(repo), "archive", "--format=tar.gz", f"--prefix=qubes-split-browser-{ver}/", "HEAD"],
        stdout=f,
        check=True,
    )

spec_in = (repo / "rpm_spec/qubes-split-browser.spec.in").read_text()
spec = (
    spec_in.replace("@VERSION@", ver)
    .replace("Release:        1%{?dist}", f"Release:        {rel}%{{?dist}}")
    .replace("@CHANGELOG@", f"* Mon Dec 14 2026 audit <audit@local> - {ver}-{rel}\n- {variant} build\n")
    .replace("gmake ", "make ")
)
spec_path = rpmtop / "SPECS/qubes-split-browser.spec"
spec_path.write_text(spec)

subprocess.run(["rpmbuild", "--nodeps", "--define", f"_topdir {rpmtop}", "--define", "dist .fc44", "-bb", str(spec_path)], check=True)
for rpm in (rpmtop / "RPMS/noarch").glob("*.rpm"):
    shutil.copy2(rpm, pkg_out / rpm.name)

deb_ver = f"{ver}-{rel}"
for pkg, tgt, deps in [
    ("qubes-split-browser", "install-persist", "libnotify-bin, python3, rofi, systemd"),
    ("qubes-split-browser-disp", "install-disp", "socat, systemd"),
]:
    stage = work / f"deb-{variant}" / pkg
    if stage.exists():
        shutil.rmtree(stage)
    (stage / "DEBIAN").mkdir(parents=True)
    subprocess.run(["make", "-C", str(repo / "vm"), "PREFIX=/usr", f"DESTDIR={stage}", tgt], check=True)
    control = (
        f"Package: {pkg}\n"
        f"Version: {deb_ver}\n"
        "Architecture: all\n"
        "Maintainer: Rusty Bird <rustybird@net-c.com>\n"
        f"Depends: {deps}\n"
        f"Description: Split Browser for Qubes OS ({variant})\n"
    )
    (stage / "DEBIAN/control").write_text(control)
    subprocess.run(
        ["dpkg-deb", "--root-owner-group", "--build", str(stage), str(pkg_out / f"{pkg}_{deb_ver}_all.deb")],
        check=True,
    )

print(f"BUILT {variant} PACKAGES:")
for p in sorted(pkg_out.iterdir()):
    print(" ", p.name, p.stat().st_size)
