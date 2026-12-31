#!/usr/bin/env python3
"""Check the qubes-mgmt-salt changes against the real files of the repository.

usage: check_mgmt_salt.py PATH_TO_qubes-mgmt-salt PATH_TO_qubes-mgmt-salt-base-config

Prints one line per check. Exit status 0 means every check holds.
"""
import json
import re
import shutil
import stat
import subprocess
import sys
import tempfile
from pathlib import Path

import yaml


def check_state_tops(salt, base_config):
    """yaml-dumper keeps the state-tops of the base-config FORMULA."""
    dumped = subprocess.run(
        [sys.executable, str(salt / "yaml-dumper"),
         str(base_config / "FORMULA")],
        check=True, capture_output=True, text=True).stdout
    with tempfile.TemporaryDirectory(prefix="vars.") as tmp:
        makefile = Path(tmp) / "Makefile.vars"
        makefile.write_text(dumped)
        value = subprocess.run(
            ["make", "-s", "-f", str(makefile), "-f", "-"],
            input="show:\n\t@echo '$(MGMT_STATE_TOPS)'\n",
            check=True, capture_output=True, text=True).stdout.strip()
        version = subprocess.run(
            ["make", "-s", "-f", str(makefile), "-f", "-"],
            input="show:\n\t@echo '$(MGMT_VERSION)'\n",
            check=True, capture_output=True, text=True).stdout.strip()
    expected = {"base": {"enable": ["qubes.directories", "qubes.user-dirs"]}}
    return (value and json.loads(value) == expected and version == "4.1.2",
            f"MGMT_STATE_TOPS={value!r} MGMT_VERSION={version!r}")


def check_reactors(salt):
    """Every reactor file named in f_defaults.conf is installed by the package."""
    conf = yaml.safe_load(
        (salt / "etc/salt/minion.d/f_defaults.conf").read_text())
    paths = [path for entry in conf["reactor"]
             for paths in entry.values() for path in paths]
    missing = [p for p in paths if not (salt / p.lstrip("/")).is_file()]
    return not missing, f"reactor files {paths}, missing {missing}"


def check_man_page_mode(salt):
    """Build the main %files section of the real spec and read the mode."""
    if not shutil.which("rpmbuild"):
        return True, "SKIP rpmbuild not installed"
    spec = (salt / "rpm_spec/qubes-mgmt-salt.spec.in").read_text()
    section = re.search(r"^%files\n(.*?)^%files ", spec, re.S | re.M).group(1)
    with tempfile.TemporaryDirectory(prefix="rpm.") as tmp:
        tmp = Path(tmp)
        (tmp / "t.spec").write_text(
            "Name: t\nVersion: 1\nRelease: 1\nSummary: t\nLicense: GPL\n"
            "BuildArch: noarch\n%description\nt\n%install\n"
            "mkdir -p %{buildroot}%{_mandir}/man1\n"
            "echo .TH T 1 > %{buildroot}%{_mandir}/man1/qubesctl.1\n"
            "%files\n" + section)
        subprocess.run(
            ["rpmbuild", "-bb", "--define", f"_topdir {tmp}/top",
             str(tmp / "t.spec")],
            check=True, capture_output=True)
        rpm = next((tmp / "top/RPMS/noarch").glob("t-1-1.noarch.rpm"))
        listing = subprocess.run(
            ["rpm", "-qp", "--queryformat", "[%{FILEMODES} %{FILENAMES}\\n]",
             str(rpm)],
            check=True, capture_output=True, text=True).stdout.split()
    mode = int(listing[0]) & 0o7777
    path = listing[1]
    return (path.endswith("qubesctl.1.gz") and not mode & stat.S_IWOTH
            and mode == 0o644), f"{path} mode {mode:04o}"


def main():
    salt, base_config = (Path(arg).resolve() for arg in sys.argv[1:3])
    failed = False
    for name, check in (
            ("state-tops kept by yaml-dumper",
             lambda: check_state_tops(salt, base_config)),
            ("reactor files exist", lambda: check_reactors(salt)),
            ("qubesctl man page mode", lambda: check_man_page_mode(salt))):
        ok, detail = check()
        print(f"{'ok  ' if ok else 'FAIL'} {name}: {detail}")
        failed |= not ok
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
