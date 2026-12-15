#!/bin/bash
. "$(dirname "$0")/lib.sh"
NAME=$1; PKG=$2; shift 2
mkdir -p $L/logs
exec > >(tee -a $L/logs/window-$NAME.log) 2>&1
hdr
exec 9</root/pr50-test.lock
echo "$(date -u +%FT%TZ) waiting for /root/pr50-test.lock"
flock 9
echo "$(date -u +%FT%TZ) holding /root/pr50-test.lock"
if [ "$PKG" = display ]; then
  exec 8</root/pr50-test.display.lock
  flock 8
  echo "$(date -u +%FT%TZ) holding /root/pr50-test.display.lock"
  echo "$(date -u +%FT%TZ) $LANE START window $NAME (no dom0 package swap): qvm-backup-restore --paranoid-mode of a throwaway backup; its DispVM opens one terminal window on the screen; qubes ${PFX}*" >> /root/pr50-test-swap.log
  finish() {
    echo "$(date -u +%FT%TZ) $LANE END window $NAME: disp-backup-restore left: $(qvm-ls --raw-list | grep -c -x disp-backup-restore); packages unchanged ($(rpm -q qubes-mgmt-salt-admin-tools))" >> /root/pr50-test-swap.log
  }
else
  echo "$(date -u +%FT%TZ) $LANE SWAP START window $NAME: qubes-mgmt-salt-admin-tools 4.2.4-1 -> $(basename $PKG .noarch.rpm) (qubesctl only; throwaway qubes ${PFX}*)" >> /root/pr50-test-swap.log
  finish() {
    rpm -Uvh --oldpackage --replacepkgs $STOCK
    echo "$(date -u +%FT%TZ) $LANE SWAP END window $NAME: restored $(rpm -q qubes-mgmt-salt-admin-tools) sha256=$(sha256sum /usr/lib/python3.13/site-packages/qubessalt/__init__.py | cut -d' ' -f1) rpm-V=[$(rpm -V qubes-mgmt-salt-admin-tools 2>&1 | tr '\n' ' ')]; management DispVMs left: $(qvm-ls --raw-list | grep -c "^disp-mgmt-$PFX")" >> /root/pr50-test-swap.log
    tail -n 2 /root/pr50-test-swap.log
  }
fi
trap finish EXIT
if [ "$PKG" != display ]; then
  run_cmd "rpm -Uvh --oldpackage --replacepkgs $PKG"
  pkgs
  WANT=$(rpm -qp --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}' $PKG)
  [ "$(rpm -q qubes-mgmt-salt-admin-tools)" = "$WANT" ] || { echo "SWAP_FAILED: wanted $WANT"; exit 1; }
  run_cmd "rpm -V qubes-mgmt-salt-admin-tools"
fi
for s in "$@"; do
  step $(echo "$s" | tr ':' ' ')
done
echo "$(date -u +%FT%TZ) WINDOW_DONE $NAME"
