#!/bin/sh
# Reproduces the publisher steps: git apply --3way, git status, git add -A, then shows what is staged.
set -e
T=/srv/qubes-lab/runs/completion-20261212/FINDINGS-EXP-U42/tmp-lfs-test
rm -rf "$T/repo"
mkdir -p "$T/repo"
cd "$T/repo"
git init -q
git config user.email t@example.invalid
git config user.name t
cp "$T/gitattributes" .gitattributes
git add .gitattributes
git commit -q -m base
git apply --3way --whitespace=nowarn "$T/png.patch"
echo "status lines: $(git status --porcelain | wc -l)"
git add -A
for f in $(git diff --cached --name-only); do
  first=$(git cat-file -p ":$f" | head -c 40 | tr -d '\0' | tr '\n' ' ')
  echo "$f -> $first"
done
echo "lfs objects: $(find .git/lfs/objects -type f 2>/dev/null | wc -l)"
git lfs ls-files | head -12
