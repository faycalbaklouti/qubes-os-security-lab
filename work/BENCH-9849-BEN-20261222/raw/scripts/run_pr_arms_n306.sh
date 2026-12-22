#!/bin/bash
set -euo pipefail

SP=/usr/lib/python3.13/site-packages
U=$(id -u user)
X="sudo -u user env DISPLAY=:0 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$U/bus"
OUT=/tmp/bench9849/arms
mkdir -p "$OUT"
chmod 777 "$OUT"

if [ ! -f /opt/bench9849/orig-site-packages.tar ]; then
  tar -cf /opt/bench9849/orig-site-packages.tar -C "$SP" qubesadmin/app.py qubes
fi

restore_stock() {
  tar -xf /opt/bench9849/orig-site-packages.tar -C "$SP"
  find "$SP/qubes" "$SP/qubesadmin" -name '*.pyc' -delete 2>/dev/null || true
}

restart_qubesd_wait() {
  systemctl restart qubesd
  for i in $(seq 1 60); do
    if qvm-ls --raw-list >/dev/null 2>&1; then
      return 0
    fi
    sleep 1
  done
  echo "QUBESD_RESTART_TIMEOUT" >&2
  return 1
}

profile_qubesd_once() {
  local tag="$1"
  local mode_flag="$2"
  local qlog="$OUT/qubesd_${tag}.jsonl"
  rm -f "$qlog"
  systemctl stop qubesd
  python3 /opt/bench9849/scripts/profile_qubesd_server.py "$qlog" >/tmp/bench9849/qubesd_prof.out 2>&1 &
  local qpid=$!
  for i in $(seq 1 60); do
    if qvm-ls --raw-list >/dev/null 2>&1; then
      break
    fi
    sleep 0.5
  done
  $X python3 /opt/bench9849/scripts/profile_updater_gui.py --templates fedora-44-xfce $mode_flag --out "$OUT/prof_qprof_${tag}_t1.json"
  kill -TERM "$qpid" 2>/dev/null || true
  wait "$qpid" 2>/dev/null || true
  systemctl start qubesd
  for i in $(seq 1 60); do
    if qvm-ls --raw-list >/dev/null 2>&1; then
      break
    fi
    sleep 0.5
  done
}

echo "=== QUBESD SERVER PROFILE: ARM A (STOCK, WARM) ==="
restore_stock
profile_qubesd_once "armA_stock_fixev" "--fix-events-loop"

echo "=== ARM B: +client#541 ONLY ==="
restore_stock
python3 /opt/bench9849/scripts/apply_udiff.py "$SP" /opt/bench9849/patches/QubesOS__qubes-core-admin-client__541.diff
for t in 1 2 3; do
  $X python3 /opt/bench9849/scripts/profile_updater_gui.py --templates fedora-44-xfce --fix-events-loop --out "$OUT/prof_armB_c541_fixev_1tmpl_t${t}.json"
done
for t in 1 2; do
  $X python3 /opt/bench9849/scripts/profile_updater_gui.py --templates fedora-44-xfce,bench-tmpl-2 --fix-events-loop --out "$OUT/prof_armB_c541_fixev_2tmpl_t${t}.json"
done
$X python3 /opt/bench9849/scripts/profile_updater_gui.py --templates fedora-44-xfce --out "$OUT/prof_armB_c541_shipped_t1.json"

echo "=== ARM C: +core-admin #1046+#1047+#1049+#1050+#1051 (STOCK CLIENT) ==="
restore_stock
for p in 1046 1047 1049 1050 1051; do
  echo "--- applying core-admin #$p ---"
  python3 /opt/bench9849/scripts/apply_udiff.py "$SP" "/opt/bench9849/patches/QubesOS__qubes-core-admin__${p}.diff"
done
restart_qubesd_wait
qvm-ls --raw-list >/dev/null
for t in 1 2 3; do
  $X python3 /opt/bench9849/scripts/profile_updater_gui.py --templates fedora-44-xfce --fix-events-loop --out "$OUT/prof_armC_ca_fixev_1tmpl_t${t}.json"
done
$X python3 /opt/bench9849/scripts/profile_updater_gui.py --templates fedora-44-xfce --disable-cache --out "$OUT/prof_armC_ca_nocache_1tmpl_t1.json"
$X python3 /opt/bench9849/scripts/profile_updater_gui.py --templates fedora-44-xfce --out "$OUT/prof_armC_ca_shipped_t1.json"

echo "=== ARM D: +client#541 + core-admin #1046+#1047+#1049+#1050+#1051 ==="
python3 /opt/bench9849/scripts/apply_udiff.py "$SP" /opt/bench9849/patches/QubesOS__qubes-core-admin-client__541.diff
for t in 1 2 3; do
  $X python3 /opt/bench9849/scripts/profile_updater_gui.py --templates fedora-44-xfce --fix-events-loop --out "$OUT/prof_armD_all_fixev_1tmpl_t${t}.json"
done
for t in 1 2; do
  $X python3 /opt/bench9849/scripts/profile_updater_gui.py --templates fedora-44-xfce,bench-tmpl-2 --fix-events-loop --out "$OUT/prof_armD_all_fixev_2tmpl_t${t}.json"
done
$X python3 /opt/bench9849/scripts/profile_updater_gui.py --templates fedora-44-xfce --out "$OUT/prof_armD_all_shipped_t1.json"

echo "=== QUBESD SERVER PROFILE: ARM D (ALL OPEN PERF PRS) ==="
profile_qubesd_once "armD_all_fixev" "--fix-events-loop"

echo "=== RESTORE STOCK ==="
restore_stock
restart_qubesd_wait
rpm -V qubes-core-dom0 python3-qubesadmin qubes-desktop-linux-manager || true
echo "ARMS_N306_DONE"
