L=/root/completion-20261212/EXP-U17-REV2
TARGET=e2e-u17r2-victim
RESTORED=disp-mgmt-e2e-u17r2-victim
PLAIN=e2e-u17r2-plain
SP1=e2e-u17r2-sharedprefix-vm1
SP2=e2e-u17r2-sharedprefix-vm2
BKSRC=e2e-u17r2-bksrc

hdr() {
  echo "# host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
  echo "# kernel=$(uname -r) xen=$(xl info xen_version 2>/dev/null); nested Qubes OS 4.3.2 lab, KSM on at L0"
}

pkgs() {
  rpm -q qubes-mgmt-salt qubes-mgmt-salt-admin-tools qubes-core-admin-client qubes-core-dom0 qubes-core-qrexec-dom0 salt
  sha256sum /usr/lib/python3*/site-packages/qubessalt/__init__.py
}

run_cmd() { echo "\$ $1"; bash -c "$1" 2>&1; echo "[exit $?]"; }

now() { date '+%Y-%m-%d %H:%M:%S'; }

qubesd_log_since() { journalctl -u qubesd --since "$1" --no-pager -o cat; }

leftover_mgmt_dispvms() { qvm-ls --raw-list | grep '^disp-mgmt-' | grep -vx "$RESTORED" | tr '\n' ' '; }

remove_stale_mgmt_dispvm() {
  if qvm-check -q "disp-mgmt-$1" 2>/dev/null; then
    echo "--- remove disp-mgmt-$1, left halted by an earlier arm's failed start (qubesd 4.3.53 keeps such a disposable)"
    run_cmd "qvm-remove --force disp-mgmt-$1"
  fi
}
