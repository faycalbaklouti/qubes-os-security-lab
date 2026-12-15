set -e
L=/srv/qubes-lab/runs/completion-20261212/L2-e2e-gui
mkdir -p $L/src $L/proof $L/rpms $L/logs
cd $L/src
for spec in "qubes-gui-daemon 190 191 193 195 196 197 198 199 200" "qubes-desktop-linux-manager 363 365 366" "qubes-manager 484" "qubes-core-admin-client 544" "qubes-core-admin-linux 250" "qubes-core-agent-linux 707" "qubes-gui-agent-wayland 1" "qubes-video-companion 48 49" "qubes-mgmt-salt-dom0-virtual-machines 101" "qubes-gui-agent-linux 280"; do
  set -- $spec; r=$1; shift
  [ -d $r ] || git clone -q --reference-if-able /srv/qubes-lab/repos/$r https://github.com/QubesOS/$r $r
  cd $r
  git fetch -q origin '+refs/heads/*:refs/remotes/origin/*' --tags
  for n in "$@"; do git fetch -q origin +pull/$n/head:pr$n; echo "$r#$n $(git rev-parse pr$n) base-mb $(git merge-base pr$n origin/$(git for-each-ref --format='%(refname:short)' refs/remotes/origin/HEAD | sed s,origin/,,) ) $(git log -1 --format=%cI pr$n)"; done
  cd ..
done
