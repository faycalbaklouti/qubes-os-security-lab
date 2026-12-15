#!/bin/bash
set -u
A="e2e-exp-u35-gnt-a"
B="e2e-exp-u35-gnt-b"
cleanup() {
  for vm in "$A" "$B"; do qvm-kill "$vm" >/dev/null 2>&1 || true; qvm-remove -f "$vm" >/dev/null 2>&1 || true; done
  rm -f /root/e2e-exp-u35-bundle2.tar.gz /root/e2e-exp-u35-granter.out /root/e2e-exp-u35-run2.sh
}
trap cleanup EXIT
echo "WORKING: EXP-U35 - two-domain live Xen grant-lifetime run"
date -u +%FT%TZ; hostname; cat /proc/sys/kernel/random/boot_id; xl info | grep -E '^xen_version'
for vm in "$A" "$B"; do
  qvm-kill "$vm" >/dev/null 2>&1 || true; qvm-remove -f "$vm" >/dev/null 2>&1 || true
  qvm-create --class AppVM --template fedora-44-xfce --label red --property virt_mode=pvh --property memory=700 --property maxmem=700 --property vcpus=2 --property netvm="" "$vm"
  qvm-start "$vm"
  qvm-run -u root --pass-io "$vm" 'mkdir -p /tmp/exp-u35 && tar -C /tmp/exp-u35 -xzf -' < /root/e2e-exp-u35-bundle2.tar.gz
done
DA=$(xl domid "$A"); DB=$(xl domid "$B")
echo "granting qube (stands in for the guest): $A domid=$DA"
echo "mapping qube (runs the device-server code): $B domid=$DB"
qvm-run -u root --pass-io "$B" 'uname -r; cat /proc/sys/kernel/random/boot_id' < /dev/null
for bin in xen-iovec-live-stock xen-iovec-live-fixed; do
  for mode in plain reuse unref; do
    echo "============================================================"
    rm -f /root/e2e-exp-u35-granter.out
    qvm-run -u root --pass-io "$A" "/tmp/exp-u35/granter $DB 20" < /dev/null > /root/e2e-exp-u35-granter.out 2>&1 &
    GPID=$!
    GREF=""
    for i in $(seq 1 100); do
      GREF=$(grep -o 'GREF=[0-9]*' /root/e2e-exp-u35-granter.out 2>/dev/null | cut -d= -f2)
      [ -n "$GREF" ] && break
      sleep 0.2
    done
    echo "RUN: $bin mode=$mode remote_domid=$DA gref=$GREF"
    qvm-run -u root --pass-io "$B" "cd /tmp/exp-u35 && LD_LIBRARY_PATH=/tmp/exp-u35 timeout 15 ./$bin $DA $mode $GREF; echo EXIT_CODE=\$?" < /dev/null
    wait "$GPID"
    echo "--- granting qube after the run:"
    cat /root/e2e-exp-u35-granter.out
  done
done
echo "=== guest kernel messages (mapping qube) ==="
qvm-run -u root --pass-io "$B" 'dmesg | tail -15' < /dev/null || true
cleanup
trap - EXIT
qvm-ls --raw-list | grep -E '^e2e-exp-u35' || echo "CLEAN: no e2e-exp-u35 qubes remain"
