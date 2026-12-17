#!/bin/bash
set -euo pipefail
dnf5 -y -q install python3 createrepo_c rpm-build >/dev/null 2>&1
mkdir -p /tmp/sctl/{SPECS,RPMS,SRPMS,BUILD,SOURCES,root,repo1,repo2}
cat > /tmp/sctl/SPECS/base1.spec << "SPEC"
Name: test-base
Version: 1.0
Release: 1
Summary: base v1
License: MIT
BuildArch: noarch
%description
base v1
%files
SPEC
cat > /tmp/sctl/SPECS/base2.spec << "SPEC"
Name: test-base
Version: 2.0
Release: 1
Summary: base v2
License: MIT
BuildArch: noarch
%description
base v2
%files
SPEC
cat > /tmp/sctl/SPECS/addon-unver.spec << "SPEC"
Name: test-addon-unver
Version: 1.0
Release: 1
Summary: unversioned supplement
License: MIT
BuildArch: noarch
Supplements: test-base
%description
addon
%files
SPEC
cat > /tmp/sctl/SPECS/addon-ver.spec << "SPEC"
Name: test-addon-ver
Version: 1.0
Release: 1
Summary: versioned supplement
License: MIT
BuildArch: noarch
Supplements: test-base >= 2.0
%description
addon-ver
%files
SPEC
for sp in base1 base2 addon-unver addon-ver; do
    rpmbuild --define "_topdir /tmp/sctl" -bb "/tmp/sctl/SPECS/$sp.spec" >/dev/null 2>&1
done
rpm --root=/tmp/sctl/root --initdb
rpm --root=/tmp/sctl/root -ivh --nodeps /tmp/sctl/RPMS/noarch/test-base-1.0-1.noarch.rpm
cp /tmp/sctl/RPMS/noarch/test-base-2.0-1.noarch.rpm /tmp/sctl/RPMS/noarch/test-addon-unver-1.0-1.noarch.rpm /tmp/sctl/repo1/
cp /tmp/sctl/RPMS/noarch/test-base-2.0-1.noarch.rpm /tmp/sctl/RPMS/noarch/test-addon-ver-1.0-1.noarch.rpm /tmp/sctl/repo2/
createrepo_c -q /tmp/sctl/repo1
createrepo_c -q /tmp/sctl/repo2
set +e
echo "--- A: unversioned Supplements: test-base WITH autodetect=0 (positive control) ---"
dnf5 --installroot=/tmp/sctl/root --repofrompath=r,file:///tmp/sctl/repo1 --repo=r \
    --setopt=gpgcheck=0 --setopt=install_weak_deps=1 --setopt=exclude_from_weak_autodetect=0 upgrade --assumeno
echo "rc_A=$?"
echo "--- B: versioned Supplements: test-base >= 2.0 WITH autodetect=1 (default dom0) ---"
dnf5 --installroot=/tmp/sctl/root --repofrompath=r,file:///tmp/sctl/repo2 --repo=r \
    --setopt=gpgcheck=0 --setopt=install_weak_deps=1 --setopt=exclude_from_weak_autodetect=1 upgrade --assumeno
echo "rc_B=$?"
set -e
echo "--- C: scan all dumped *.supp for versioned Supplements matching any stock dom0 package name ---"
python3 - << "PY"
import glob, os, re
installed = set()
for line in open("/w/logs/perf2bm-provides.txt"):
    if line.startswith("@@"):
        n = line[2:].split("|")[0]
        if n != "gpg-pubkey":
            installed.add(n)
hits = []
for p in sorted(glob.glob("/w/dump/*.supp")):
    repo = os.path.basename(p)[:-5]
    cur = None
    for line in open(p):
        line = line.rstrip("\n")
        if line.startswith("@@"):
            cur = line[2:].split("|")[0]
        elif line and any(op in line for op in (" >", " <", " =")):
            pkg_name = cur.rsplit("-", 2)[0]
            if pkg_name in installed:
                continue
            toks = re.findall(r"[A-Za-z0-9._+-]+", line)
            matched = [t for t in toks if t in installed]
            if matched:
                hits.append((repo, cur, line, matched))
print(f"Versioned Supplements referencing installed dom0 pkg names: {len(hits)}")
for h in hits[:40]:
    print(" ", h)
PY
