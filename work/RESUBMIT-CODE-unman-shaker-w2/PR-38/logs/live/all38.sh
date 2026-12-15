#!/bin/bash
set -u
D=/root/e2e/RCUSW2; cd $D; mkdir -p logs
B=$(cat /proc/sys/kernel/random/boot_id)
note() { echo "$(date -u +%FT%TZ) RESUBMIT-CODE-unman-shaker-w2 $*" >> /root/e2e/SWAP.log; }
v=$(rpm -q qubes-core-dom0)
if [ "$v" != "qubes-core-dom0-4.3.53-1.fc41.noarch" ]; then echo "dom0 runs $v, not the stock package: not starting"; date -u +%FT%TZ > $D/DONE; exit 1; fi
note "NOTE START: throwaway qubes e2e-rcw2-git, e2e-rcw2-fc, e2e-rcw2-deb (debian-13-xfce, fedora-44-xfce, no netvm), /srv/salt/git and /etc/qubes/policy.d/29-e2e-rcw2-git.policy during qubesctl runs for the unman/shaker#38 test, under /root/e2e/LOCK; no package change (boot_id $B)"
finish() { bash $D/sg2.sh cleanup > logs/cleanup.log 2>&1; note "NOTE END: e2e-rcw2-git, e2e-rcw2-fc, e2e-rcw2-deb, their disp-mgmt-* qubes, the policy file and /srv/salt/git removed; no package change (boot_id $B)"; date -u +%FT%TZ > $D/DONE; }
trap finish EXIT
installed() {
  want=$(sha256sum < $D/xfer/$1/srv/salt/git/git-qrexec | cut -d' ' -f1)
  for q in e2e-rcw2-fc e2e-rcw2-deb; do
    got=$(qvm-run -q --pass-io --no-gui -u user $q 'sha256sum < ~/bin/git-qrexec' 2>/dev/null | cut -d' ' -f1)
    [ "$got" = "$want" ] || { echo "$(date -u +%T) apply $1 did not install the packaged git-qrexec in $q (got '$got'): stopping"; return 1; }
  done
  qvm-run -q --pass-io --no-gui -u root e2e-rcw2-git 'test -x /etc/qubes-rpc/qubes.Git' || { echo "$(date -u +%T) the server has no /etc/qubes-rpc/qubes.Git: stopping"; return 1; }
}
bash sg2.sh setup > logs/setup.log 2>&1
bash sg2.sh env > logs/env.log 2>&1
bash sg2.sh repos > logs/repos.log 2>&1
for arm in main pr38 rev38; do
  echo "$(date -u +%T) arm $arm"
  bash sg2.sh apply $arm > logs/apply-$arm.log 2>&1
  installed $arm || exit 1
  bash sg2.sh test $arm > logs/test-$arm.log 2>&1
  [ $arm = rev38 ] || bash sg2.sh loop $arm > logs/loop-$arm.log 2>&1
done
echo "$(date -u +%T) all arms done"
