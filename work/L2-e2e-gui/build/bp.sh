L=/srv/qubes-lab/runs/completion-20261212/L2-e2e-gui
cd $L/src
git config --global user.email l2e@example.invalid; git config --global user.name l2e
bp(){ r=$1 n=$2 tag=$3
 cd $L/src/$r
 echo "== $r#$n release4.3=$(git rev-parse --short origin/release4.3) ver=$(git show origin/release4.3:version) installed-tag=v$tag diff-vs-tag: $(git diff --stat v$tag origin/release4.3 -- . ':!version' 2>&1 | tail -1)"
 git checkout -q -f -B bp$n origin/release4.3
 mb=$(git merge-base pr$n origin/main)
 if git cherry-pick -x $(git rev-list --reverse $mb..pr$n) >/dev/null 2>&1; then echo "  cherry-pick OK: $(git rev-list --count origin/release4.3..bp$n) commits"; git diff --stat origin/release4.3 bp$n | tail -1; else echo "  CONFLICT"; git status --short | head; git cherry-pick --abort; fi
}
bp qubes-desktop-linux-manager 363 4.3.26
bp qubes-desktop-linux-manager 365 4.3.26
bp qubes-desktop-linux-manager 366 4.3.26
bp qubes-manager 484 4.3.25
bp qubes-core-admin-client 544 4.3.36
bp qubes-core-admin-linux 250 4.3.26
bp qubes-video-companion 48 4.3.5
bp qubes-video-companion 49 4.3.5
bp qubes-mgmt-salt-dom0-virtual-machines 101 4.3.19
bp qubes-gui-daemon 193 4.3.20
