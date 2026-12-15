#!/bin/bash
# EXP-U29 finding-01 live demo: libxl disk eject watch trusts the guest's frontend directory.
# Lab u29 dom0 (Qubes OS 4.3.2 nested, KSM on at L0). Guest = e2e-u29-app (PVH), disk xvdi (loop0 from sys-usb).
set -u
cd /root/completion-20261212/EXP-U29/eject
FE=e2e-u29-app
LOG=eject-demo.log
exec > >(tee -a $LOG) 2>&1
ts() { date -u +%FT%T.%3NZ; }
echo "=== eject demo $(ts) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rpm -q xen-libs xen-runtime; sha256sum /usr/lib64/libxenlight.so.4.19.0 fixlib/libxenlight.so.4.19.0 u29-eject-probe
D=$(xl domid $FE); USB=$(xl domid sys-usb); FW=$(xl domid sys-firewall)
DEVID=51840
echo "FE domid=$D sys-usb=$USB sys-firewall=$FW devid=$DEVID (xvdi)"
FEP=/local/domain/$D/device/vbd/$DEVID
echo "# permissions of the frontend dir and its backend pointer (guest owns them):"
xenstore-ls -fp $FEP | grep -E "^$FEP( |/backend |/backend-id |/state )" | cut -c1-160
echo "# the toolstack's own copy:"; xenstore-ls -fp /libxl/$D/device/vbd/$DEVID | grep -E '/(backend|dev|frontend) ' | cut -c1-160
ORIG=$(xenstore-read $FEP/backend)
run() {
  local label=$1 envset=$2
  echo; echo "##### $label @ $(ts)"
  rm -f probe.out
  env $envset ./u29-eject-probe $D xvdi 90 insert > probe.out 2> probe.err &
  local pid=$!
  for i in $(seq 1 40); do grep -q READY probe.out 2>/dev/null && break; sleep 0.5; done
  cat probe.out
  echo "[$(ts)] guest (root in $FE) rewrites its own frontend nodes:"
  timeout 120 qvm-run -q -u root --pass-io $FE "xenstore-write $FEP/backend /local/domain/$FW/backend/qdisk/$D/$DEVID && xenstore-write $FEP/eject eject && echo wrote: backend=\$(xenstore-read $FEP/backend)"
  wait $pid; echo "probe exit=$?"
  echo "--- probe stdout"; cat probe.out
  echo "--- probe stderr (libxl log)"; grep -v '^$' probe.err | tail -8 | cut -c1-250
  echo "[$(ts)] restoring the original backend pointer"
  timeout 120 qvm-run -q -u root --pass-io $FE "xenstore-write $FEP/backend $ORIG; xenstore-read $FEP/backend; xenstore-read $FEP/eject"
  ls -la /proc/$(pgrep -x virtxend)/exe >/dev/null && echo "virtxend still running pid $(pgrep -x virtxend)"
}
run "BEFORE: shipped libxenlight (xen-libs 4.19.6-7)" "U29=stock"
run "AFTER: same 4.19.6 + Qubes tree with the one-line fix" "LD_LIBRARY_PATH=/root/completion-20261212/EXP-U29/eject/fixlib"
echo "=== end $(ts)"
