#!/bin/bash
# Lane RESUBMIT-V3-unman-shaker-2 (from the published sg.sh of lane SG): unman/shaker git-qrexec stdin race, end to end on bare-metal Qubes OS 4.3.2.
# usage: sg.sh setup | apply stock|fixed | repos | test <label> | cleanup
set -u
D=/root/e2e/RV3SG2; S=e2e-rv3sg2-git; FC=e2e-rv3sg2-fc; DC=e2e-rv3sg2-deb; POL=/etc/qubes/policy.d/29-e2e-rv3sg2.policy
run() { echo "+ [$1] $2"; qvm-run -q --pass-io --no-gui -u "${3:-user}" "$1" "$2"; echo "  (rc=$?)"; }
case "$1" in
setup)
  # sys-git as git/create.sls makes it (debian-13-xfce, no netvm, 400/800 MB, 2 vcpus), under a lane name
  qvm-create -q --class AppVM --template debian-13-xfce --label gray $S
  qvm-prefs -q $S netvm ''; qvm-prefs -q $S memory 400; qvm-prefs -q $S maxmem 800; qvm-prefs -q $S vcpus 2
  qvm-features $S service.cups ''; qvm-features $S service.cups-browsed ''
  qvm-create -q --class AppVM --template fedora-44-xfce --label gray $FC
  qvm-create -q --class AppVM --template debian-13-xfce --label gray $DC
  for q in $S $FC $DC; do qvm-prefs -q $q netvm ''; qvm-prefs -q $q management_dispvm default-dvm; done
  for q in $S $FC $DC; do qvm-start -q $q || echo "start $q failed"; done
  qvm-run -q --pass-io -u root $FC "cat > /tmp/deps.tar && tar xf /tmp/deps.tar -C /tmp" < /root/e2e/K1b/pass/deps.tar
  run $FC 'git --version 2>/dev/null || (cd /tmp/deps && dnf -q -y --disablerepo="*" install ./git-core-*.rpm ./less-*.rpm ./openssh-clients-*.rpm ./openssh-1*.rpm ./libedit-*.rpm >/dev/null 2>&1; git --version)' root
  for q in $S $DC; do run $q 'git --version' root; done
  cat > $POL <<P
# temporary, lane RESUBMIT-V3-unman-shaker-2: git/README "Access control" rule (allow instead of ask), limited to the test qubes
qubes.Git  *  $FC  @anyvm  allow target=$S
qubes.Git  *  $DC  @anyvm  allow target=$S
P
  cat $POL
  ;;
apply)
  K=$2
  test -e /srv/salt/git && { echo "/srv/salt/git exists, refusing"; exit 1; }
  cp -a $D/xfer/$K /srv/salt/git
  sha256sum /srv/salt/git/git-qrexec
  if [ "$K" = stock ]; then
    echo "+ qubesctl --skip-dom0 --targets=$S state.apply git.install"
    qubesctl --skip-dom0 --show-output --targets=$S state.apply git.install 2>&1 | grep -E "Succeeded|Failed|Total|^$S" | head -10
  fi
  echo "+ qubesctl --skip-dom0 --targets=$FC,$DC state.apply git.install_client"
  qubesctl --skip-dom0 --show-output --targets=$FC,$DC state.apply git.install_client 2>&1 | grep -E "Succeeded|Failed|Total|^e2e" | head -12
  rm -rf /srv/salt/git
  for q in $FC $DC; do run $q 'sha256sum ~/bin/git-qrexec; grep -n tee ~/bin/git-qrexec; readlink -f /bin/sh'; done
  ;;
repos)
  # big: 5 commits x 20 random 100 kB files (about 10 MB); small: one README commit; push: empty, receives pushes
  run $S 'set -e; cd ~; rm -rf repos/big repos/small repos/push /tmp/seed
    for r in big small push; do git init -q --bare -b master repos/$r; done
    git init -q -b master /tmp/seed; cd /tmp/seed; echo small > README; git add README; git -c user.name=srv -c user.email=srv@e2e commit -qm small; git push -q ~/repos/small master
    for c in 1 2 3 4 5; do for f in $(seq 1 20); do head -c 100000 /dev/urandom > d$c-$f.bin; done; git add -A; git -c user.name=srv -c user.email=srv@e2e commit -qm "big $c"; done
    git push -q ~/repos/big master
    for r in big small; do echo "$r: $(git -C ~/repos/$r rev-parse master) $(du -sh ~/repos/$r | cut -f1)"; done'
  ;;
test)
  L=$2; N=${3:-5}
  for q in $FC $DC; do
    qvm-run -q --pass-io --no-gui -u user $q "cat > /tmp/client-test.sh" < $D/client-test.sh
    run $S "cd ~/repos/push && git for-each-ref --format='%(refname)' 'refs/heads/$L-${q#e2e-rv3sg2-}-*' | xargs -r -n1 git update-ref -d; echo push refs left: \$(git for-each-ref | wc -l)"
    echo "=== [$L] client $q  $(date -u +%T) UTC"
    qvm-run -q --pass-io --no-gui -u user $q "bash /tmp/client-test.sh $S $L-${q#e2e-rv3sg2-} $N"
    echo "=== [$L] server view of pushes from $q"
    run $S "git -C ~/repos/push for-each-ref --format='%(refname:short) %(objectname:short)' refs/heads/$L-${q#e2e-rv3sg2-}-*"
  done
  ;;
cleanup)
  for q in $S $FC $DC; do qvm-kill -q $q 2>/dev/null; qvm-remove -q -f $q; done
  rm -f $POL; rm -rf /srv/salt/git
  ;;
esac
