#!/bin/bash
# verify-cmd-check.sh <mirrors dir>: run install.sh's old and new check commands, as the resources qube runs them,
# on a real GitHub clone through the URL install.sh uses, and on the two mirrors
m=$1; t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
for src in https://github.com/ElliotKillick/qvm-create-windows-qube "file://$m/genuine.git" "file://$m/tampered.git"; do
  for check in old new; do
    d=$t/$check-$(basename "$src"); export GNUPGHOME=$(mktemp -d -p "$t")
    git clone -q "$src" "$d" 2>&1
    echo "=== $check check, clone of $src, HEAD $(git -C "$d" rev-parse --short HEAD)"
    if [ $check = old ]; then cmd='gpg --import maintainers.asc && git verify-commit $(git rev-list --max-parents=0 HEAD)'
    else cmd='gpg --import maintainers.asc && git verify-commit HEAD'; fi
    echo "$ $cmd"
    (cd "$d" && bash -c "$cmd" 2>&1 | grep -E 'Signature made|Good signature|BAD|no signature|error|using' ; echo "exit code: ${PIPESTATUS[0]}")
  done
done
