# Helpers shared by the test's scripts on the bare-metal test host (sourced).
LANE=test-1011
HD=/root/test
ts() { date -u +%FT%TZ; }
say() { printf '\n### %s  [%s]\n' "$*" "$(ts)"; }
r() { local vm=$1; shift; timeout ${RT:-180} qvm-run -q -p --no-gui -u root "$vm" "$*"; }
waitqubesd() { local i; for i in $(seq 1 90); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 2; done; echo "WARN: qubesd not answering"; return 1; }
# qubesd is restarted only while nothing else creates, clones, starts or removes a qube (at most 15 min wait)
quiet_for_qubesd() { local i
  for i in $(seq 1 90); do
    pgrep -af "qvm-(create|clone|template|start|remove)( |$)" | grep -v "test" | grep -q . || return 0
    sleep 10
  done; echo "WARN: other users of the host kept creating or starting qubes for 15 min"; return 1; }
