L=/srv/qubes-lab/runs/completion-20261212/L2-e2e-gui
cd $L/src/qubes-gui-daemon
git fetch -q origin
echo "release4.3=$(git rev-parse --short origin/release4.3) ver=$(git show origin/release4.3:version) diff-vs-v4.3.20: $(git diff --stat v4.3.20 origin/release4.3 -- . ':!version' 2>&1 | tail -1)"
git checkout -q -f -B bp198 origin/release4.3
mb=$(git merge-base pr198 origin/main)
git cherry-pick -x $(git rev-list --reverse $mb..pr198) >/dev/null 2>&1 && echo "cherry-pick OK $(git rev-parse --short HEAD): $(git diff --stat origin/release4.3 bp198 | tail -1)" || { echo CONFLICT; git status --short | head; git cherry-pick --abort; exit 1; }
podman run --rm -v $L:/w l2e-f41 bash /w/build/rpmb.sh qubes-gui-daemon bp198 rpm_spec/gui-daemon.spec.in qubes-gui-daemon gd43p198 > $L/logs/podman-gd43p198.log 2>&1
tail -3 $L/logs/podman-gd43p198.log | cut -c1-300
