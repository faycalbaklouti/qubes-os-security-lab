# Helpers shared by this lane's scripts on the bare-metal test host (sourced).
LANE=RESUBMIT-CODE-core-admin-w2a
HD=/root/e2e/RESUBMIT-CODE-core-admin-w2a
ts() { date -u +%FT%TZ; }
say() { printf '\n### %s  [%s]\n' "$*" "$(ts)"; }
r() { local vm=$1; shift; timeout ${RT:-180} qvm-run -q -p --no-gui -u root "$vm" "$*"; }
waitqubesd() { local i; for i in $(seq 1 90); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 2; done; echo "WARN: qubesd not answering"; return 1; }
# qubesd is restarted only while no other lane creates, clones, starts or removes a qube (at most 15 min wait)
quiet_for_qubesd() { local i
  for i in $(seq 1 90); do
    pgrep -af "qvm-(create|clone|template|start|remove)( |$)" | grep -v "e2e-w2a" | grep -q . || return 0
    sleep 10
  done; echo "WARN: other lanes kept creating or starting qubes for 15 min"; return 1; }
