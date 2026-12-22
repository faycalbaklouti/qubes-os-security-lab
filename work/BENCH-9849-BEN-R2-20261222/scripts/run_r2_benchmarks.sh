#!/bin/bash
set -euo pipefail

SP=/usr/lib/python3.13/site-packages
U=$(id -u user)
X="sudo -u user env DISPLAY=:0 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$U/bus"
BASE=/opt/bench9849r2
OUT=/tmp/bench9849r2/results
mkdir -p "$OUT"
chmod 777 "$OUT"

if [ ! -f "$BASE/orig-site-packages.tar" ]; then
  tar -cf "$BASE/orig-site-packages.tar" -C "$SP" qubesadmin qubes
  cp -a /etc/qubes/policy.d/90-admin-default.policy "$BASE/orig-90-admin-default.policy"
  cp -a /etc/qubes/policy.d/91-admin-default-deny.policy "$BASE/orig-91-admin-default-deny.policy"
fi

restore_stock() {
  tar -xf "$BASE/orig-site-packages.tar" -C "$SP"
  find "$SP/qubes" "$SP/qubesadmin" -name '*.pyc' -delete 2>/dev/null || true
  rm -f /etc/qubes-rpc/admin.vm.GetAllData
  cp -a "$BASE/orig-90-admin-default.policy" /etc/qubes/policy.d/90-admin-default.policy
  cp -a "$BASE/orig-91-admin-default-deny.policy" /etc/qubes/policy.d/91-admin-default-deny.policy
}

install_1052_rpc_policy() {
  ln -sf ../../var/run/qubesd.sock /etc/qubes-rpc/admin.vm.GetAllData
  cp -a "$BASE/91-admin-default-deny.policy.pr1052" /etc/qubes/policy.d/91-admin-default-deny.policy
  if ! grep -q "admin.vm.GetAllData" /etc/qubes/policy.d/90-admin-default.policy; then
    echo "!include-service admin.vm.GetAllData * include/admin-global-ro" >> /etc/qubes/policy.d/90-admin-default.policy
  fi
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

profile_qubesd_arm() {
  local tag="$1"
  shift
  local qlog="$OUT/qubesd_${tag}.jsonl"
  rm -f "$qlog"
  systemctl stop qubesd
  python3 "$BASE/scripts/profile_qubesd_server.py" "$qlog" >"$OUT/qubesd_prof_${tag}.out" 2>&1 &
  local qpid=$!
  for i in $(seq 1 60); do
    if qvm-ls --raw-list >/dev/null 2>&1; then
      break
    fi
    sleep 0.5
  done
  $X python3 "$BASE/scripts/profile_updater_gui_r2.py" --templates fedora-44-xfce --fix-events-loop "$@" --out "$OUT/prof_qprof_${tag}_cold.json"
  $X python3 "$BASE/scripts/profile_updater_gui_r2.py" --templates fedora-44-xfce --fix-events-loop "$@" --out "$OUT/prof_qprof_${tag}_warm.json"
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

echo "=== VERIFY STOCK RPM INTEGRITY ==="
rpm -V qubes-core-dom0 python3-qubesadmin qubes-desktop-linux-manager || true
echo "dom0_ksm=$(cat /sys/kernel/mm/ksm/run) boot_id=$(cat /proc/sys/kernel/random/boot_id)"

echo "============================================================"
echo "=== ARM A: STOCK R4.4 BASELINE SANITY RE-CHECK ==="
echo "============================================================"
restore_stock
restart_qubesd_wait
$X python3 "$BASE/scripts/profile_updater_gui_r2.py" --templates fedora-44-xfce --fix-events-loop --out "$OUT/prof_armA_stock_cold.json"
for t in 1 2 3; do
  $X python3 "$BASE/scripts/profile_updater_gui_r2.py" --templates fedora-44-xfce --fix-events-loop --out "$OUT/prof_armA_stock_warm_t${t}.json"
done
python3 "$BASE/scripts/test_qvm_ls_and_policy.py" --tag armA_stock --trials 3 --save-stdout "$OUT/qvmls_armA_stock.txt" --out "$OUT/qvmls_armA_stock.json"

echo "============================================================"
echo "=== ARM D: OUR 6 PERF PRS ONLY (#1046-#1051 + #541) ==="
echo "============================================================"
restore_stock
tar -xzf "$BASE/overlays/armD_ca.tar.gz" -C "$SP"
tar -xzf "$BASE/overlays/armD_cli.tar.gz" -C "$SP"
find "$SP/qubes" "$SP/qubesadmin" -name '*.pyc' -delete 2>/dev/null || true
restart_qubesd_wait
$X python3 "$BASE/scripts/profile_updater_gui_r2.py" --templates fedora-44-xfce --fix-events-loop --out "$OUT/prof_armD_6prs_cold.json"
for t in 1 2 3; do
  $X python3 "$BASE/scripts/profile_updater_gui_r2.py" --templates fedora-44-xfce --fix-events-loop --out "$OUT/prof_armD_6prs_warm_t${t}.json"
done

echo "============================================================"
echo "=== ARM E: #1052 + #561 ONLY (STOCK + #1052 + #561) ==="
echo "============================================================"
restore_stock
tar -xzf "$BASE/overlays/armE_1052_ca.tar.gz" -C "$SP"
tar -xzf "$BASE/overlays/armE_561_cli.tar.gz" -C "$SP"
find "$SP/qubes" "$SP/qubesadmin" -name '*.pyc' -delete 2>/dev/null || true
install_1052_rpc_policy

echo "--- Arm E-verbatim (unmodified QubesUpdater, no prefetch_properties call) ---"
restart_qubesd_wait
$X python3 "$BASE/scripts/profile_updater_gui_r2.py" --templates fedora-44-xfce --fix-events-loop --out "$OUT/prof_armE_verbatim_cold.json"
for t in 1 2 3; do
  $X python3 "$BASE/scripts/profile_updater_gui_r2.py" --templates fedora-44-xfce --fix-events-loop --out "$OUT/prof_armE_verbatim_warm_t${t}.json"
done

echo "--- Arm E-wired (QubesUpdater calling domains.prefetch_properties() on Next) ---"
restart_qubesd_wait
$X python3 "$BASE/scripts/profile_updater_gui_r2.py" --templates fedora-44-xfce --fix-events-loop --prefetch-next --out "$OUT/prof_armE_wired_cold.json"
for t in 1 2 3 4 5; do
  $X python3 "$BASE/scripts/profile_updater_gui_r2.py" --templates fedora-44-xfce --fix-events-loop --prefetch-next --out "$OUT/prof_armE_wired_warm_t${t}.json"
done
for t in 1 2; do
  $X python3 "$BASE/scripts/profile_updater_gui_r2.py" --templates fedora-44-xfce,bench-tmpl-2 --fix-events-loop --prefetch-next --out "$OUT/prof_armE_wired_2tmpl_t${t}.json"
done
for t in 1 2 3; do
  $X python3 "$BASE/scripts/profile_updater_gui_r2.py" --templates fedora-44-xfce --fix-events-loop --prefetch-startup --prefetch-next --out "$OUT/prof_armE_wired_both_t${t}.json"
done

echo "--- Arm G-E (#1052 + #561 ONLY, policy-denied PermissionDenied fallback) ---"
restart_qubesd_wait
$X python3 "$BASE/scripts/profile_updater_gui_r2.py" --templates fedora-44-xfce --fix-events-loop --prefetch-next --deny-getalldata PermissionDenied --out "$OUT/prof_armGE_denied_cold.json"
for t in 1 2 3; do
  $X python3 "$BASE/scripts/profile_updater_gui_r2.py" --templates fedora-44-xfce --fix-events-loop --prefetch-next --deny-getalldata PermissionDenied --out "$OUT/prof_armGE_denied_warm_t${t}.json"
done

echo "--- Arm E normal-use qvm-ls check (allowed & denied) + qubesd profile ---"
python3 "$BASE/scripts/test_qvm_ls_and_policy.py" --tag armE_qvmls_allowed --trials 3 --save-stdout "$OUT/qvmls_armE_allowed.txt" --out "$OUT/qvmls_armE_allowed.json"
python3 "$BASE/scripts/test_qvm_ls_and_policy.py" --tag armE_qvmls_denied --trials 3 --deny PermissionDenied --save-stdout "$OUT/qvmls_armE_denied.txt" --out "$OUT/qvmls_armE_denied.json"
profile_qubesd_arm "armE_wired" --prefetch-next

echo "============================================================"
echo "=== ARM F: #1052 + #561 + OUR 6 PERF PRS COMBINED ==="
echo "============================================================"
restore_stock
tar -xzf "$BASE/overlays/armF_all_ca.tar.gz" -C "$SP"
tar -xzf "$BASE/overlays/armF_all_cli.tar.gz" -C "$SP"
find "$SP/qubes" "$SP/qubesadmin" -name '*.pyc' -delete 2>/dev/null || true
install_1052_rpc_policy

echo "--- Arm F-verbatim (unmodified QubesUpdater, no prefetch_properties call) ---"
restart_qubesd_wait
for t in 1 2 3; do
  $X python3 "$BASE/scripts/profile_updater_gui_r2.py" --templates fedora-44-xfce --fix-events-loop --out "$OUT/prof_armF_verbatim_warm_t${t}.json"
done

echo "--- Arm F-wired (QubesUpdater calling domains.prefetch_properties() on Next) ---"
restart_qubesd_wait
$X python3 "$BASE/scripts/profile_updater_gui_r2.py" --templates fedora-44-xfce --fix-events-loop --prefetch-next --out "$OUT/prof_armF_wired_cold.json"
for t in 1 2 3 4 5; do
  $X python3 "$BASE/scripts/profile_updater_gui_r2.py" --templates fedora-44-xfce --fix-events-loop --prefetch-next --out "$OUT/prof_armF_wired_warm_t${t}.json"
done
for t in 1 2; do
  $X python3 "$BASE/scripts/profile_updater_gui_r2.py" --templates fedora-44-xfce,bench-tmpl-2 --fix-events-loop --prefetch-next --out "$OUT/prof_armF_wired_2tmpl_t${t}.json"
done
for t in 1 2 3; do
  $X python3 "$BASE/scripts/profile_updater_gui_r2.py" --templates fedora-44-xfce --fix-events-loop --prefetch-startup --prefetch-next --out "$OUT/prof_armF_wired_both_t${t}.json"
done

echo "--- Arm G-F (#1052 + #561 + OUR 6 PRS, policy-denied PermissionDenied fallback) ---"
restart_qubesd_wait
$X python3 "$BASE/scripts/profile_updater_gui_r2.py" --templates fedora-44-xfce --fix-events-loop --prefetch-next --deny-getalldata PermissionDenied --out "$OUT/prof_armGF_permdenied_cold.json"
for t in 1 2 3; do
  $X python3 "$BASE/scripts/profile_updater_gui_r2.py" --templates fedora-44-xfce --fix-events-loop --prefetch-next --deny-getalldata PermissionDenied --out "$OUT/prof_armGF_permdenied_warm_t${t}.json"
done

echo "--- Arm G-F-QrexecDeny (#1052 + #561 + OUR 6 PRS, QubesDaemonAccessError fallback) ---"
for t in 1 2 3; do
  $X python3 "$BASE/scripts/profile_updater_gui_r2.py" --templates fedora-44-xfce --fix-events-loop --prefetch-next --deny-getalldata QubesDaemonAccessError --out "$OUT/prof_armGF_qrexecdeny_warm_t${t}.json"
done

echo "--- Arm F normal-use qvm-ls check + qubesd profile ---"
python3 "$BASE/scripts/test_qvm_ls_and_policy.py" --tag armF_qvmls_allowed --trials 3 --save-stdout "$OUT/qvmls_armF_allowed.txt" --out "$OUT/qvmls_armF_allowed.json"
python3 "$BASE/scripts/test_qvm_ls_and_policy.py" --tag armF_qvmls_denied --trials 3 --deny PermissionDenied --save-stdout "$OUT/qvmls_armF_denied.txt" --out "$OUT/qvmls_armF_denied.json"
profile_qubesd_arm "armF_wired" --prefetch-next

echo "--- Arm A/E/F qvm-ls output parity diff ---"
diff -u "$OUT/qvmls_armA_stock.txt" "$OUT/qvmls_armE_allowed.txt" && echo "QVMLS_PARITY_A_E_ALLOWED=OK" || echo "QVMLS_PARITY_A_E_ALLOWED=DIFF"
diff -u "$OUT/qvmls_armA_stock.txt" "$OUT/qvmls_armE_denied.txt" && echo "QVMLS_PARITY_A_E_DENIED=OK" || echo "QVMLS_PARITY_A_E_DENIED=DIFF"
diff -u "$OUT/qvmls_armA_stock.txt" "$OUT/qvmls_armF_allowed.txt" && echo "QVMLS_PARITY_A_F_ALLOWED=OK" || echo "QVMLS_PARITY_A_F_ALLOWED=DIFF"
diff -u "$OUT/qvmls_armA_stock.txt" "$OUT/qvmls_armF_denied.txt" && echo "QVMLS_PARITY_A_F_DENIED=OK" || echo "QVMLS_PARITY_A_F_DENIED=DIFF"

echo "============================================================"
echo "=== RESTORE STOCK & VERIFY CLEAN ==="
echo "============================================================"
restore_stock
restart_qubesd_wait
rpm -V qubes-core-dom0 python3-qubesadmin qubes-desktop-linux-manager && echo "RPM_VERIFY_CLEAN=OK" || echo "RPM_VERIFY_CLEAN=DIRTY"
echo "R2_BENCHMARKS_ALL_DONE"
