#!/bin/bash
set -u
RL=/srv/qubes-lab/runs/completion-20261212/EXP-U36-01-FABLE
T=$(mktemp -d)
cp "$RL/finalize.sh" "$RL/issue.md" "$RL/pr.md" "$RL/fix.bundle" "$T/"
cd "$T" || exit 9
U=https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0123456789abcdef0123456789abcdef01234567/proofs/QubesOS__qubes-core-admin__deferred-template-tags/README.md
bash finalize.sh proof "$U"; echo "proof rc=$?"
bash finalize.sh issue 11999; echo "issue rc=$?"
grep -n "^Fixes" pr.md
git bundle list-heads fix.bundle
grep -c -E "PROOF_URL|ISSUE_NUMBER" pr.md issue.md
cd / && rm -rf "$T"
echo "scratch removed: $(test -e "$T" && echo no || echo yes)"
