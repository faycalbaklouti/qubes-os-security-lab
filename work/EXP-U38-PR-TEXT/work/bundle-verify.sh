set -e
B=/srv/qubes-lab/runs/completion-20261212/EXP-U38-FABLE-PATCH/bundles/qubes-manager-escape-rich-text.bundle
S=/srv/qubes-lab/runs/completion-20261212/EXP-U38-PR-TEXT/work/qm-verify.git
rm -rf "$S"; git init -q --bare "$S"
echo /srv/qubes-lab/repos/qubes-manager/.git/objects > "$S/objects/info/alternates"
git -C /srv/qubes-lab/repos/qubes-manager bundle verify "$B" 2>&1 | tail -3
git bundle list-heads "$B"
git -C "$S" fetch -q "$B" 'refs/heads/*:refs/heads/*'
git -C "$S" for-each-ref
git -C "$S" rev-parse fix/escape-rich-text-qube-strings 'fix/escape-rich-text-qube-strings^{tree}' 'fix/escape-rich-text-qube-strings^'
git -C "$S" log -1 --format='%an <%ae>%n%cn <%ce>%n%G?' fix/escape-rich-text-qube-strings
git -C "$S" diff --shortstat 55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b fix/escape-rich-text-qube-strings
git -C /srv/qubes-lab/repos/qubes-manager rev-parse origin/main origin/HEAD 2>/dev/null || true
git -C /srv/qubes-lab/repos/qubes-manager log -3 --format='%H %cI %s' origin/main
