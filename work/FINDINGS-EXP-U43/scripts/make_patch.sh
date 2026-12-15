#!/bin/sh
set -eu
export GIT_LFS_SKIP_SMUDGE=1
L=/srv/lanes/FINDINGS-EXP-U43
cd "$L/tracker"
git fetch -q origin
git merge -q --ff-only origin/main
git rev-parse HEAD > "$L/BASE.txt"
git add -N advisories/04-community-projects docs/audits proofs/alex-schose__qubes-mcp__audit-runs \
    proofs/alex-schose__qubes-mcp__lead-clone-firewall proofs/alex-schose__qubes-mcp__menu-items-png-retint \
    proofs/alex-schose__qubes-mcp__qube-name-probes proofs/alex-schose__qubes-mcp__whonix-gateway-policy \
    proofs/alex-schose__qubes-mcp__hidden-project-template-guard
printf '%s\n' '*.md' '*' > "$L/notes/orderfile"
git -c core.quotepath=off diff -O"$L/notes/orderfile" > "$L/docs.patch"
git -c core.quotepath=off diff --name-only | sort > "$L/FILES.txt"
git diff --shortstat
wc -c "$L/docs.patch"
wc -l "$L/FILES.txt"
git status --short | grep -v '^ A' || true
rm -rf "$L/applycheck"
git clone -q --no-checkout --shared . "$L/applycheck"
cd "$L/applycheck"
git checkout -q "$(cat "$L/BASE.txt")" -- . 2>/dev/null || git read-tree "$(cat "$L/BASE.txt")"
git apply --check "$L/docs.patch" && echo "APPLY-CHECK-OK on $(cat "$L/BASE.txt")"
cd "$L" && rm -rf "$L/applycheck"
