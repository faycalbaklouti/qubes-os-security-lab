#!/bin/bash
D=/root/sriov-test
LOGS=$D/logs
PF=0000:01:00.0
PORT_VF2=dom0:00_03.0-00_10.2
VF_ID=8086:10ca
STORE=restore-store
TPL=pool-dvm
PASS=$D/passphrase
SITE=$(python3 -c 'import os, qubes; print(os.path.dirname(os.path.dirname(qubes.__file__)))')
mkdir -p "$LOGS"

run() {
  echo "### $(date -u +%FT%TZ) \$ $*"
  "$@" 2>&1
  local rc=$?
  echo "### exit=$rc"
  echo
  return $rc
}

ids() {
  echo "### $(date -u +%FT%TZ) system"
  echo "$(cat /etc/qubes-release), dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id), ksm_run=$(cat /sys/kernel/mm/ksm/run) in dom0"
  rpm -q qubes-core-dom0 qubes-core-admin-client qubes-core-qrexec-dom0 xen-hypervisor
  echo "Xen $(xl info xen_version), dom0 kernel $(uname -r)"
  echo "qubes-core-dom0 files in use: $(cat $D/variant 2>/dev/null || echo stock)"
  echo
}

vf_lines() {
  echo "### $(date -u +%FT%TZ) \$ qvm-pci list --assignments | grep 00_03.0-00_10"
  qvm-pci list --assignments 2>&1 | grep -E '00_03\.0-00_10' || echo "(no VF listed)"
  echo
}

assigned_pci_count() {
  qvm-pci list --assignments 2>/dev/null | grep -c -F "*$1 ("
}

policy_lines() {
  echo "### qrexec policy decisions since $1 for calls from disp-backup-restore that set sriov-pool,"
  echo "### set template_for_dispvms or touch devices (journalctl -o cat)"
  journalctl --since "$1" --no-pager -o cat \
    | grep -F 'disp-backup-restore -> ' \
    | grep -E '^qrexec: admin\.vm\.(feature\.Set\+sriov-pool|property\.Set\+template_for_dispvms|device\.)'
  echo "### all decisions for calls from disp-backup-restore in that time: $(journalctl --since "$1" --no-pager -o cat | grep -F 'disp-backup-restore -> ' | grep -c ': allowed') allowed, $(journalctl --since "$1" --no-pager -o cat | grep -F 'disp-backup-restore -> ' | grep -c ': denied') denied"
  echo
}

qubesd_lines() {
  echo "### \$ journalctl -u qubesd --since '$1' -o short-iso"
  journalctl -u qubesd --since "$1" --no-pager -o short-iso 2>&1 | grep -v pam_unix
  echo
}

# The lab's dom0 shows only the login screen, so nobody starts the GUI daemon for the restore
# disposable; qvm-backup-restore --paranoid-mode runs its tool in a terminal window there.
gui_for_restore_disposable() {
  (
    export DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0
    for _ in $(seq 1 900); do
      if qvm-check -q --running disp-backup-restore 2>/dev/null; then
        qvm-start-daemon disp-backup-restore >> "$LOGS/gui-daemon-for-restore-disposable.log" 2>&1
        break
      fi
      sleep 1
    done
  ) &
}

restore_paranoid() {
  local backup=$1 attempt helper
  for attempt in 1 2; do
    gui_for_restore_disposable
    helper=$!
    echo "### restore attempt $attempt"
    run timeout 1500 qvm-backup-restore --verbose --paranoid-mode --auto-close \
      -d "$STORE" --passphrase-file "$PASS" "$backup"
    kill "$helper" 2>/dev/null
    qvm-check -q "$TPL" 2>/dev/null && return 0
    qvm-check -q disp-backup-restore 2>/dev/null && run qvm-kill disp-backup-restore
    sleep 20
  done
  return 1
}

create_disposable() {
  local out
  echo "### $(date -u +%FT%TZ) \$ python3 $D/mkdisp.py $TPL"
  out=$(python3 "$D/mkdisp.py" "$TPL" 2>&1)
  echo "### exit=$?"
  echo "$out"
  echo
  DISP=$(sed -n 's/^created //p' <<< "$out")
  [ -n "$DISP" ]
}

show_assignments() {
  echo "### $(date -u +%FT%TZ) \$ qvm-pci list --assignments | grep -F '*$1 ('"
  qvm-pci list --assignments 2>&1 | grep -F "*$1 (" || echo "(no PCI device is assigned to $1)"
  echo
}

tag_workaround() {
  echo "### workaround from QubesOS/qubes-issues#9963: replace the creator tag in dom0"
  run qvm-tags "$TPL" del created-by-disp-backup-restore
  run qvm-tags "$TPL" add created-by-dom0
}

# Nested Xen sometimes hangs an HVM guest early in boot; give up after 50 s without console output.
start_disposable() {
  local q=$1 pid cur last="" same=0 t0
  t0=$(date +%s)
  echo "### $(date -u +%FT%TZ) \$ qvm-start $q"
  timeout 900 qvm-start "$q" > "$LOGS/start-$q.out" 2>&1 &
  pid=$!
  while kill -0 "$pid" 2>/dev/null; do
    sleep 10
    cur=$(tail -n 3 "/var/log/xen/console/guest-$q.log" 2>/dev/null | tr '\n' ' ')
    if grep -qE 'clocksource: hpet|Switch to symmetric I/O mode setup' <<< "$cur" && [ "$cur" = "$last" ]; then
      same=$((same + 1))
      if [ "$same" -ge 5 ]; then
        echo "(lab) $q hung early in boot under nested Xen after $(( $(date +%s) - t0 )) s, killing it"
        kill "$pid" 2>/dev/null
        qvm-kill "$q" 2>/dev/null
        break
      fi
    else
      same=0
      last=$cur
    fi
  done
  wait "$pid" 2>/dev/null
  local rc=$?
  cat "$LOGS/start-$q.out"
  echo "### exit=$rc after $(( $(date +%s) - t0 )) s"
  echo
  [ "$rc" -eq 0 ] && qvm-check -q --running "$q" 2>/dev/null
}
