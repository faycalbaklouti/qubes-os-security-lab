#!/bin/bash
# r44-audit: check the R4.4 development signing keys against QubesOS/qubes-secpack (read-only use of the shared clone).
# stdin: QMSK + marmarek core-dev keys from the secpack, then the "Qubes security pack" key fetched from keyserver.ubuntu.com.
set -u
S=/srv/qubes-lab/repos/qubes-secpack
export GNUPGHOME=$(mktemp -d /srv/qubes-lab/runs/completion-20261212/r44-audit/work/gnupg.XXXX)
echo "host=$(hostname) date=$(date -u +%FT%TZ) secpack origin/main=$(git -C $S rev-parse origin/main) ($(git -C $S log -1 --format=%cd --date=short origin/main))"
gpg --batch -q --import 2>&1 | tail -1
echo "427F11FD0FAA4B080123F01CDDFA1A3E36879494:6:" | gpg --batch -q --import-ownertrust
gpg --batch --check-trustdb >/dev/null 2>&1
echo "### certifications on the secpack commit signer key"
gpg --batch --check-sigs 2D1771FE4D767EDC76B089FAD655A4F21830E06A 2>&1 | grep -E "^(pub|uid|sig)|^ +[0-9A-F]{40}"
for c in 761ada72b6b6bb0ca8021c3b6adb3b263b60c21b eded22ec18c0d862b78e876175ae9ace17847fcd; do
  echo "### git verify-commit $c"
  git -C $S log -1 --format="%H %ad %an: %s" --date=short $c
  git -C $S verify-commit $c 2>&1 | grep -E "Signature made|using|Good|BAD"
  git -C $S show --stat --format= $c | sed 's/^/    /'
done
echo "### primary key fingerprints in every keys/**/*.asc at origin/main"
n=0
for f in $(git -C $S ls-tree -r --name-only origin/main keys | grep -E '\.asc$'); do
  git -C $S show origin/main:$f | gpg --batch --with-colons --import-options show-only --import 2>/dev/null \
    | awk -F: -v f=$f '/^pub/{p=1} /^fpr/ && p {print $10, f; p=0}'
  n=$((n+1))
done > $GNUPGHOME/fprs.txt
echo "key files: $n, primary keys: $(wc -l < $GNUPGHOME/fprs.txt)"
for k in 02B0F900BE18482CC01FA754C7ABBE591CBE626C E885D9295FB5E4BC272250498F47FD359B49524F BA9DEE012C07CF872F3CA5D40AB1373A9542E635 DFD63CA4C32878A9790820C3848BBDA99F30DDD4 9B7E61D3BB70C4B1335CE5B67B72A119CCCA57BB; do
  hit=$(grep -m1 "^$k " $GNUPGHOME/fprs.txt | cut -d' ' -f2)
  echo "$k: ${hit:-NOT IN SECPACK}"
done
rm -rf "$GNUPGHOME"
