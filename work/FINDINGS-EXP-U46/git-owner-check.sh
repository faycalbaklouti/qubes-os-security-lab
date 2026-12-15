#!/bin/sh
# The third check of advisory 75 runs `git status` on the checkout of the trigger API, which another user owns.
# This makes such a checkout and runs the command as root and as the owner. Run as root on a scratch machine.
set -u
D=$(mktemp -d /tmp/git-owner-check.XXXXXX)
mkdir -p "$D/qubesos/api"
git -C "$D/qubesos" init -q
printf 'x\n' > "$D/qubesos/api/gitlab_api.py"
git -C "$D/qubesos" add api/gitlab_api.py
git -C "$D/qubesos" -c user.email=check@example.invalid -c user.name=check commit -q -m add
rm "$D/qubesos/api/gitlab_api.py"
chown -R nobody:nogroup "$D/qubesos"
chmod 755 "$D"

echo "date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "boot_id: $(cat /proc/sys/kernel/random/boot_id)"
echo "$(git --version)"
echo "checkout owner: $(stat -c %U "$D/qubesos")"
echo
echo "=== as root"
git -C "$D/qubesos" status --short --untracked-files=no
echo "exit status: $?"
echo "=== as the owner of the checkout"
runuser -u nobody -- git -C "$D/qubesos" status --short --untracked-files=no
echo "exit status: $?"
rm -rf "$D"
