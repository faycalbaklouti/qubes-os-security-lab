#!/usr/bin/env python3
import pathlib, re, subprocess

work = pathlib.Path("/srv/qubes-lab/runs/completion-20261212/EXP-U17-rev/work")
out = work / "rpms"
out.mkdir(parents=True, exist_ok=True)

ver = (work / "salt-r43/version").read_text().strip()
spec = (work / "salt-r43/rpm_spec/qubes-mgmt-salt.spec.in").read_text()
spec = spec.replace("@VERSION@", ver).replace(
    "@CHANGELOG@",
    "* Sun Dec 13 2026 faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> - 4.2.4-2.u17rev\n"
    "- Create a fresh unique management DispVM per salt_call()\n"
)
spec = re.sub(r"^Release:\s*.*$", "Release: 2.u17rev%{?dist}", spec, flags=re.M)
(work / "rpmbuild/SPECS/qubes-mgmt-salt.spec").write_text(spec)

subprocess.run([
    "podman", "run", "--rm",
    "-v", f"{work}/rpmbuild:/rpmbuild:Z",
    "localhost/l1-f41-build:latest",
    "rpmbuild", "--nodeps", "--define", "_topdir /rpmbuild",
    "-bb", "/rpmbuild/SPECS/qubes-mgmt-salt.spec"
], check=True)

for rpm in (work / "rpmbuild/RPMS/noarch").glob("*.rpm"):
    subprocess.run(["cp", str(rpm), str(out / rpm.name)], check=True)
    print("BUILT:", rpm.name)
