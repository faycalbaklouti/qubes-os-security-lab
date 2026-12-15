# L4 lane helpers (sourced). The nested lab is slow and shared: retry what is safe to retry.
waitqubesd() { for i in $(seq 1 90); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 2; done; echo "WARN: qubesd not answering"; }
qvm-start() {
  local vm=${@: -1} i
  for i in 1 2 3; do
    waitqubesd
    command qvm-start "$@" && break
    echo "WARN: qvm-start $vm failed (try $i)"; command qvm-kill "$vm" >/dev/null 2>&1; sleep 20
  done
  for i in $(seq 1 120); do
    timeout 60 command qvm-run -q -p --no-gui -u root "$vm" true >/dev/null 2>&1 && return 0
    sleep 5
  done
  echo "WARN: $vm qrexec not answering"; return 1
}
# r VM CMD: run as root; repeat once more only when qrexec could not connect (rc 125: nothing ran)
r() { local vm=$1 rc i; shift
  for i in 1 2 3; do
    timeout ${RT:-300} qvm-run -q -p --no-gui -u root "$vm" "$*"; rc=$?
    [ $rc -ne 125 ] && return $rc
    echo "WARN: qrexec connect timeout to $vm (try $i)" >&2; sleep 10
  done; return $rc; }
# do not restart qubesd while another lane creates or starts a qube (max 15 min wait)
quiet_for_qubesd() { local i
  for i in $(seq 1 90); do
    pgrep -af "qvm-create|qvm-clone|qvm-template|qvm-start|qvm-remove" | grep -vE "e2e-u34|qvm-start-gui|qvm-start-daemon" | grep -q . || return 0
    sleep 10
  done; echo "WARN: other lanes kept creating/starting qubes for 15 min; restarting qubesd anyway"; }
# restart qubesd only when no L4 template build holds the shared lock and no other lane is creating qubes
qrestart() { quiet_for_qubesd; ( flock -x 9; systemctl restart qubesd ) 9>/root/completion-20261212/EXP-U34/admin/.qubesd.lock; waitqubesd; }
