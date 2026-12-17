#!/bin/bash
set -e
cp /w/obs/qubes-r43.repo /etc/yum.repos.d/
for f in fedora-updates-testing.repo fedora-updates-archive.repo; do
    [ -f /etc/yum.repos.d/$f ] && sed -i '0,/^enabled=0/s//enabled=1/' /etc/yum.repos.d/$f
done
dnf5 -y -q install python3-rpm >/dev/null 2>&1 || true
dnf5 -q makecache --releasever=41 >/dev/null 2>&1 || true
dnf5 -q repolist --releasever=41 > /w/obs/repolist.txt
out=/w/obs/dump
mkdir -p $out
for repo in fedora updates updates-testing updates-archive q43-current q43-current-testing q43-security-testing q43-unstable; do
    grep -q "^$repo " /w/obs/repolist.txt || { echo "skip $repo (not configured)"; continue; }
    dnf5 -q repoquery --releasever=41 --repo="$repo" --qf '@@%{full_nevra}|%{vendor}\n%{obsoletes}\n' '*' > $out/$repo.obs 2>$out/$repo.err || echo "repoquery $repo failed rc=$?"
    dnf5 -q repoquery --releasever=41 --repo="$repo" --qf '%{name}|%{epoch}|%{version}|%{release}|%{arch}\n' '*' > $out/$repo.pkgs 2>>$out/$repo.err || true
    echo "$repo: $(grep -c '^@@' $out/$repo.obs) packages, $(grep -v '^@@' $out/$repo.obs | grep -c .) obsoletes lines"
done
python3 /w/obs/match.py
