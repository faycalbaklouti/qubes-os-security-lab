#!/bin/bash
# Why the development templates still point at the R4.3 package repositories:
# the repository definitions on main, and which release directories exist.
# Usage: source-checks.sh <directory holding the upstream clones>
# Read-only for the clones (no fetch, no checkout); three HTTP HEAD requests.
# Section 4 shows where the development repository definition comes from.
set -u
A=$1/qubes-core-agent-linux
echo "date=$(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "### 1. qubes-core-agent-linux origin/main=$(git -C "$A" rev-parse --short=12 origin/main): package-managers/yum-qubes-r4.repo.in"
git -C "$A" log -1 --format='last change: %h %ad %s' --date=short origin/main -- package-managers/yum-qubes-r4.repo.in
git -C "$A" show origin/main:package-managers/yum-qubes-r4.repo.in | grep -E '^\[|^baseurl|^gpgkey|^enabled'
echo "### 2. package-managers/apt-qubes-r4.list.in: lines that are not comments"
git -C "$A" log -1 --format='last change: %h %ad %s' --date=short origin/main -- package-managers/apt-qubes-r4.list.in
git -C "$A" show origin/main:package-managers/apt-qubes-r4.list.in | grep -v -E '^\s*(#|$)'
echo "### 3. release directories on the package servers (HTTP status)"
for u in https://yum.qubes-os.org/r4.3/ https://yum.qubes-os.org/r4.4/ https://deb.qubes-os.org/r4.4/; do
  printf '%s %s\n' "$(curl -s -m 30 -o /dev/null -I -w '%{http_code}' "$u")" "$u"
done
M=$1/qubes-meta-packages
echo "### 4. qubes-meta-packages origin/main=$(git -C "$M" rev-parse --short=12 origin/main): the add-on package that defines the development repository in a template"
git -C "$M" show origin/main:rpm_spec/qubes-vm-meta-packages.spec.in | sed -n '79,85p'
echo "--- repos/qubes-devel-vm.repo-fedora"
git -C "$M" show origin/main:repos/qubes-devel-vm.repo-fedora | grep -E '^\[|^metalink|^enabled|^gpgkey'
echo "--- repos/qubes-devel-debian.sources.in"
git -C "$M" show origin/main:repos/qubes-devel-debian.sources.in
echo "--- first commit of that definition"
git -C "$M" log --reverse --format='%h %ad %an: %s' --date=short origin/main -- repos/qubes-devel-vm.repo-fedora | head -1
