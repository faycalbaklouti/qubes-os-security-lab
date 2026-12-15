# helpers for the live runs of RESUBMIT-CODE-core-admin (sourced, root in dom0 of a standing nested lab)
LANE=RESUBMIT-CODE-core-admin
D=/root/completion-20261212/$LANE
T=fedora-44-xfce
ts() { date -u +%FT%TZ; }
say() { printf '\n### %s  [%s]\n' "$*" "$(ts)"; }
waitqubesd() { local i; for i in $(seq 1 90); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 2; done; echo "WARN: qubesd not answering"; }
quiet_for_qubesd() {
  local i
  for i in $(seq 1 90); do
    pgrep -af "qvm-create|qvm-clone|qvm-template|qvm-start|qvm-remove|qvm-backup" | grep -v e2e-rcca | grep -q . || return 0
    sleep 10
  done
  echo "WARN: another lane kept creating or starting qubes for 15 minutes"
}
swap() {
  local f=$1 P
  echo "[swap] $(ts) $(rpm -q qubes-core-dom0) -> $(basename $f) sha256 $(sha256sum $f | cut -d' ' -f1)"
  rpm -K $f | sed 's/^/[swap] /'
  quiet_for_qubesd
  rpm -Uvh --oldpackage --replacepkgs --quiet $f
  systemctl restart qubesd; waitqubesd
  echo "[swap] $(ts) now $(rpm -q qubes-core-dom0), qubesd $(systemctl is-active qubesd)"
  echo "$(ts) $LANE SWAP qubes-core-dom0 now $(rpm -q qubes-core-dom0) (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
  P=$(python3 -c 'import qubes,os;print(os.path.dirname(qubes.__file__))')
  sha256sum $P/vm/dispvm.py $P/ext/admin.py $P/vm/mix/net.py $P/app.py | sed "s|$P/|[swap]   qubes/|"
  rpm -V qubes-core-dom0 | grep -v __pycache__ | sed 's/^/[swap] rpm -V: /'
}
mk() {
  local n=$1; shift
  qvm-kill $n >/dev/null 2>&1; qvm-remove -f $n >/dev/null 2>&1
  qvm-create -q -l red --prop qrexec_timeout=600 --prop memory=400 --prop maxmem=400 "$@" $n
}
r() {
  local vm=$1 rc i; shift
  for i in 1 2 3; do
    timeout ${RT:-300} qvm-run -q -p --no-gui -u root "$vm" "$*"; rc=$?
    [ $rc -ne 125 ] && return $rc
    sleep 10
  done
  return $rc
}
startq() {
  local vm=$1 i
  for i in 1 2 3; do
    qvm-start -q "$vm" 2>/dev/null && break
    qvm-check -q --running "$vm" 2>/dev/null && break
    echo "WARN: start of $vm failed (try $i)"; qvm-kill "$vm" >/dev/null 2>&1; sleep 10
  done
  for i in $(seq 1 60); do
    timeout 60 qvm-run -q -p --no-gui -u root "$vm" true >/dev/null 2>&1 && return 0
    sleep 5
  done
  echo "WARN: $vm qrexec not answering"; return 1
}
