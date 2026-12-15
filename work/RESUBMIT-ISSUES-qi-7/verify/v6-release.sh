#!/bin/bash
set -u
REPOS=/srv/qubes-lab/repos
T=/srv/qubes-lab/tracker
echo "host: $(hostname) boot_id: $(cat /proc/sys/kernel/random/boot_id) date: $(date -u +%FT%TZ)"
cd $REPOS/qubes-qubes-release
echo '--- commits that mention 8632 or 10973'
git log --all --format='%h %ad %s%n%b' --date=short | grep -n -B3 -E '8632|10973' | head -30
echo '--- rpm --import / rpm -e lines in the spec at v4.3-6'
git ls-tree --name-only -r v4.3-6 | grep -i -E 'spec|RPM-GPG' 
f=$(git ls-tree --name-only -r v4.3-6 | grep -E '\.spec(\.in)?$' | head -1)
echo "spec: $f"
git show v4.3-6:$f | grep -n -E 'rpm --import|rpm -e|gpg-pubkey|rpm-gpg|%post|%triggerin' | head -40
echo '--- what b2387d6 changed in the spec'
git show b2387d6 --stat | tail -8
git show b2387d6 -- "$f" | grep -E '^[+-]' | grep -v -E '^(\+\+\+|---)' | head -40
echo '--- tracker mentions of 8632'
grep -rn -E '#?8632' $T/advisories $T/docs 2>/dev/null | cut -c1-260 | head -8
