# Helpers for the RESUBMIT-V3-core-agent-linux-2 runs in a bare-metal Qubes OS 4.3.2 dom0 (sourced).
D=/root/e2e/RV3CAL2
P=e2e-rv3cal2
ts() { date -u +%FT%TZ; }
say() { printf '\n### %s  [%s]\n' "$*" "$(ts)"; }
# r VM CMD...: run CMD as root in VM without GUI, print its output, return its status
r() { local vm=$1; shift; timeout "${RT:-300}" qvm-run -q -p --no-gui -u root "$vm" "$*"; }
start() { qvm-check -q --running "$1" || qvm-start -q "$1" || { echo "START_FAILED $1"; exit 1; }; }
gone() { for vm in "$@"; do qvm-kill "$vm" >/dev/null 2>&1; qvm-remove -f "$vm" >/dev/null 2>&1; done; }
