# helpers sourced by the test scripts in the lab dom0
hdr() { echo; echo "######## $*"; }
ready() { # start QUBE and wait up to about 25 minutes for qrexec; a qube that is still booting is never killed
  local q=$1 i
  qvm-prefs "$q" qrexec_timeout 1500 2>/dev/null
  qvm-check -q --running "$q" 2>/dev/null || (timeout 1700 qvm-start "$q" </dev/null 2>&1 | tail -2)
  for i in $(seq 1 60); do
    if qvm-check -q --running "$q" 2>/dev/null && timeout 120 qvm-run -p --no-gui "$q" true </dev/null >/dev/null 2>&1; then echo "ready: $q ($(date -u +%T))"; return 0; fi
    qvm-check -q --running "$q" 2>/dev/null || { echo "$q is not running, starting it again ($(date -u +%T))"; timeout 1700 qvm-start "$q" </dev/null 2>&1 | tail -2; }
    sleep 10
  done
  echo "NOT READY: $q"; return 1
}
