#!/bin/bash
. "$(dirname "$0")/lib.sh"
NAME=$1; PKG=$2; shift 2
mkdir -p $L/logs
exec > >(tee -a $L/logs/window-$NAME.log) 2>&1
hdr
exec 9</root/e2e/LOCK
echo "$(date -u +%FT%TZ) waiting for /root/e2e/LOCK"
flock 9
echo "$(date -u +%FT%TZ) holding /root/e2e/LOCK"
if [ "$PKG" = display ]; then
  exec 8</root/e2e/LOCK.display
  flock 8
  echo "$(date -u +%FT%TZ) holding /root/e2e/LOCK.display"
  echo "$(date -u +%FT%TZ) $LANE START window $NAME (no dom0 package swap): qvm-backup-restore --paranoid-mode of a throwaway backup; its DispVM opens one terminal window on the screen; qubes ${PFX}*" >> /root/e2e/SWAP.log
  finish() {
    echo "$(date -u +%FT%TZ) $LANE END window $NAME: disp-backup-restore left: $(qvm-ls --raw-list | grep -c -x disp-backup-restore); packages unchanged ($(rpm -q qubes-mgmt-salt-admin-tools))" >> /root/e2e/SWAP.log
  }
else
  echo "$(date -u +%FT%TZ) $LANE SWAP START window $NAME: qubes-mgmt-salt-admin-tools 4.2.4-1 -> $(basename $PKG .noarch.rpm) (qubesctl only; throwaway qubes ${PFX}*)" >> /root/e2e/SWAP.log
  finish() {
    rpm -Uvh --oldpackage --replacepkgs $STOCK
    echo "$(date -u +%FT%TZ) $LANE SWAP END window $NAME: restored $(rpm -q qubes-mgmt-salt-admin-tools) sha256=$(sha256sum /usr/lib/python3.13/site-packages/qubessalt/__init__.py | cut -d' ' -f1) rpm-V=[$(rpm -V qubes-mgmt-salt-admin-tools 2>&1 | tr '\n' ' ')]; management DispVMs left: $(qvm-ls --raw-list | grep -c "^disp-mgmt-$PFX")" >> /root/e2e/SWAP.log
    tail -n 2 /root/e2e/SWAP.log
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
