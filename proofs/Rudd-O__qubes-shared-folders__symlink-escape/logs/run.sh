#!/bin/bash
# K1b e2e: Rudd-O/qubes-shared-folders on bare-metal Qubes OS 4.3.2 (bare-metal host).
# usage: sf-run.sh dom0-install | setup | qube-pkg stock|patched | <test steps...> | cleanup
set -u
D=/root/e2e/K1b/sf; S=e2e-k1b-sfsrv; C=e2e-k1b-sfcli; C2=e2e-k1b-sfcli2
run() { echo "+ [$1] $2"; qvm-run -q --pass-io --no-gui -u "${3:-user}" "$1" "$2" < /dev/null; echo "  (rc=$?)"; }
case $1 in
dom0-install)
  ls /etc/qubes/policy.d/ > $D/policy.d-before.txt; rpm -q qubes-shared-folders-dom0
  rpm -ivh $D/rpm41/qubes-shared-folders-dom0-0.5.1-1.fc41.noarch.rpm 2>&1 | tail -2
  rpm -q qubes-shared-folders-dom0; rpm -ql qubes-shared-folders-dom0 | head -30
  ;;
dom0-remove)
  rpm -e qubes-shared-folders-dom0; rm -rf /etc/qubes/shared-folders /etc/qubes/policy.d/79-qubes-shared-folders.policy
  ls /etc/qubes/policy.d/ > $D/policy.d-after.txt; diff $D/policy.d-before.txt $D/policy.d-after.txt && echo "policy.d restored"; rpm -q qubes-shared-folders-dom0
  ;;
setup)
  for q in $S $C $C2; do qvm-create -q --class AppVM --template fedora-44-xfce --label orange $q; qvm-prefs -q $q netvm ''; qvm-start -q $q; done
  for q in $S $C $C2; do
    qvm-run -q --pass-io -u root $q 'cat > /tmp/sf.rpm' < $D/rpm44-stock/qubes-shared-folders-0.5.1-1.fc44.x86_64.rpm
    run $q 'rpm -ivh /tmp/sf.rpm 2>&1 | tail -1; rpm -q qubes-shared-folders; mkdir -p /mnt/a /mnt/x /mnt/y /mnt/s' root
  done
  run $S 'mkdir -p ~/shared/sub ~/shared/proj ~/outside/private && echo hello > ~/shared/sub/file.txt && echo proj > ~/shared/proj/p.txt && echo secret-outside > ~/outside/private/key.txt && echo top > ~/outside/top-marker.txt && ln -s ~/outside ~/shared/link && ls -la ~/shared'
  ;;
qube-pkg)
  K=$2
  qvm-run -q --pass-io -u root $S 'cat > /tmp/sf.rpm' < $D/rpm44-$K/qubes-shared-folders-0.5.1-1.fc44.x86_64.rpm
  run $S 'rpm -Uvh --replacepkgs --force /tmp/sf.rpm >/dev/null 2>&1; sha256sum /tmp/sf.rpm /etc/qubes-rpc/ruddo.ConnectToFolder /usr/bin/qfsd; grep -c "cd -P" /etc/qubes-rpc/ruddo.ConnectToFolder' root
  ;;
mount)  # mount <client> <folder> <mnt>
  run $2 "timeout 120 qvm-mount-folder $S $3 $4; echo mount-rc=\$?; mount | grep ' $4 ' ; ls -la $4" root
  ;;
c)  # c <qube> <cmd>  (root)
  run $2 "$3" root
  ;;
cleanup)
  for q in $S $C $C2; do qvm-kill -q $q 2>/dev/null; qvm-remove -q -f $q; done
  ;;
esac
