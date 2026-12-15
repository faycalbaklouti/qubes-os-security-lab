#!/bin/bash
# Where the development signing keys come from, in the public sources.
# Usage: key-source-checks.sh <directory holding the upstream clones>
# Read-only: no fetch, no checkout. Commit signatures are not checked here
# (secpack-chain.sh checks the signature of 761ada7 and eded22e).
set -u
R=$1
S=$R/qubes-secpack
echo "date=$(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "### 1. qubes-secpack origin/main=$(git -C "$S" rev-parse origin/main): commit that added each development key file"
for f in keys/release-keys/qubes-release-devel.asc \
         keys/template-keys/qubes-devel-fedora.asc \
         keys/template-keys/qubes-devel-debian.asc \
         keys/template-keys/qubes-release-devel-templates-community.asc; do
  echo "$f"
  git -C "$S" log --diff-filter=A --format='    added by %H %ad %an: %s' --date=short origin/main -- "$f"
done
C=$R/qubes-release-configs
F=Rdevel/qubes-os-devel-iso-online-testing.yml
echo "### 2. qubes-release-configs origin/main=$(git -C "$C" rev-parse --short=12 origin/main): $F"
git -C "$C" log -1 --format='last change: %h %ad %an: %s' --date=short origin/main -- "$F"
git -C "$C" show origin/main:$F | grep -n -A1 -E '^(sign-key|repository-upload-remote-host):'
Q=$R/qubes-qubes-release
echo "### 3. qubes-qubes-release origin/main=$(git -C "$Q" rev-parse --short=12 origin/main): key files it ships, and the fingerprints of the two the package check took from it"
git -C "$Q" ls-tree --name-only origin/main | grep -E '^RPM-GPG-KEY'
for f in RPM-GPG-KEY-fedora-41-primary RPM-GPG-KEY-qubes-devel-templates-community; do
  printf '%s: ' "$f"
  git -C "$Q" show origin/main:$f | gpg --batch --with-colons --import-options show-only --import 2>/dev/null | awk -F: '/^fpr/ {print $10; exit}'
done
echo "### 4. the same community-templates key in qubes-secpack"
printf 'keys/template-keys/qubes-release-devel-templates-community.asc: '
git -C "$S" show origin/main:keys/template-keys/qubes-release-devel-templates-community.asc | gpg --batch --with-colons --import-options show-only --import 2>/dev/null | awk -F: '/^fpr/ {print $10; exit}'
