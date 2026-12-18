# sourced by run-h.sh (lane RESUBMIT-V3-core-admin-1029, root in dom0); run G's library with this run's names and packages
LANE=RESUBMIT-V3-core-admin-1029
R=/root/e2e/$LANE/qdb
T=fedora-44-xfce
P=e2e-r1044q
A=$P-neta; B=$P-netb; C=$P-netc
Q1=$P-q1; Q2=$P-q2; Q3=$P-q3
A_IP=10.250.1.1; B_IP=10.250.2.1
STOCK_CORE=/root/e2e/RESUBMIT-CODE-core-admin-client-w2a/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
POSTED_CORE=/root/e2e/$LANE/ben3/rpms/qubes-core-dom0-4.3.53-1.r1044.fc41.noarch.rpm
REV_CORE=$R/rpms/qubes-core-dom0-4.3.53-1.r1044q.fc41.noarch.rpm
REV2_CORE=$R/rpms/qubes-core-dom0-4.3.53-1.r1044r.fc41.noarch.rpm
PROBE=service.e2e-qdb-probe
mkdir -p $R/logs

ts() { date -u +%FT%TZ; }
hm() { date -u +%H:%M:%S; }
say() { printf '\n### %s  [%s]\n' "$*" "$(ts)"; }
swaplog() { echo "$(ts) $LANE $*" >> /root/e2e/SWAP.log; }
boot() { cat /proc/sys/kernel/random/boot_id; }
waitqubesd() { local i; for i in $(seq 1 90); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 2; done; echo "WARN: qubesd not answering"; }
header() {
  echo "== $1 $(ts) boot_id=$(boot) KSM run=$(cat /sys/kernel/mm/ksm/run)"
  echo "$(rpm -q qubes-core-dom0 python3-qubesdb xen-libs libvirt-daemon-driver-libxl | tr '\n' ' ')"
  local d=/usr/lib/python3*/site-packages/qubes
  echo "app.py sha256 $(sha256sum $d/app.py | cut -c1-16), net.py sha256 $(sha256sum $d/vm/mix/net.py | cut -c1-16), per-qube catch: $(grep -c 'Cannot update network' $d/app.py), qubesdb.Error in it: $(grep -c '^ *qubesdb.Error,$' $d/app.py), detach on a change to none: $(grep -c 'oldvalue_running or newvalue is None' $d/vm/mix/net.py)"
}
rpmv() { rpm -V qubes-core-dom0 2>&1 | grep -v '^$'; }
swap_core() {
  echo "[swap] $(ts) qubes-core-dom0 -> $1 (sha256 $(sha256sum $1 | cut -c1-16))"
  rpm -Uvh --oldpackage --replacepkgs --quiet "$1" 2>&1 | grep -v -E '^\s*$' | tail -3
  systemctl restart qubesd; waitqubesd
  swaplog "SWAP qubes-core-dom0 now $(rpm -q qubes-core-dom0) (boot_id $(boot))"
  echo "[swap] $(ts) now $(rpm -q qubes-core-dom0)"
}
default_state() {
  echo "default_netvm in qubesd: [$(qubes-prefs | awk '$1=="default_netvm"{print $2, $3}')]; in qubes.xml: [$(grep -o '<property name="default_netvm">[^<]*</property>' /var/lib/qubes/qubes.xml || echo unset)]"
}
vifs() { xl network-list "$1" 2>/dev/null | awk 'NR>1{printf "backend=%s state=%s ", $2, $5}'; }
libvirt_ifaces() { virsh -c xen:/// dumpxml "$1" 2>/dev/null | grep -c "<interface type='ethernet'"; }
qdbd() { pgrep -f "^/usr/sbin/qubesdb-daemon [0-9]+ $1\$"; }
state() {
  echo "--- $1 $(hm)"
  default_state
  echo "domids: $A=$(xl domid $A 2>/dev/null) $B=$(xl domid $B 2>/dev/null); qubesdb-daemon pids: $Q2=[$(qdbd $Q2)] $B=[$(qdbd $B)]"
  local q
  for q in $Q1 $Q2 $Q3; do
    echo "  $q: netvm=[$(qvm-prefs $q | awk '$1=="netvm"{print $2, $3}')] state=$(qvm-ls --raw-data --fields STATE $q) vifs=[$(vifs $q)] libvirt-interfaces=$(libvirt_ifaces $q) deferred-netvm-original=[$(qvm-features $q deferred-netvm-original 2>/dev/null)]"
  done
}
loop_order() {  # the qubes the default_netvm loop visits, in qubesd's order (by name)
  local q
  echo "  qubes following default_netvm, by name:"
  for q in $(qvm-ls --raw-data --fields NAME | sort); do
    qvm-prefs $q 2>/dev/null | grep -q -E '^netvm +D ' && echo "    $q $(qvm-prefs $q klass) $(qvm-ls --raw-data --fields STATE $q)"
  done
}
journal_since() { journalctl -u qubesd --since "@$1" --no-pager -o cat 2>/dev/null | grep -E "$P|Cannot update network|unhandled|libvirtError|Error|Traceback|File \"|untrusted_qdb|qdb_netvm|reload_connected" | cut -c1-220 | head -60; }
journal_save() { journalctl -u qubesd --since "@$1" --no-pager -o short-iso 2>/dev/null > "$R/logs/journal-$2.txt"; echo "  full qubesd journal of this switch: logs/journal-$2.txt ($(wc -l < $R/logs/journal-$2.txt) lines)"; }
testip() {
  qvm-run -p -u root "$1" "ip link add test0 type dummy 2>/dev/null; ip link set test0 up; ip addr replace $2/32 dev test0; nft list chain ip qubes custom-input | grep -q '$2' || nft add ip qubes custom-input ip daddr $2 accept"
}
ping1() { timeout 20 qvm-run -p -u root "$1" "ping -W 1 -n -c 1 $2" >/dev/null 2>&1; echo "  ping $2 from $1: exit $?"; }
pings() {  # $@: target addresses; every client pings each
  local q ip
  for q in $Q1 $Q2 $Q3; do for ip in "$@"; do ping1 $q $ip; done; done
}
restart_q() {
  qvm-shutdown --wait --timeout 90 "$1" 2>/dev/null || qvm-kill "$1" 2>/dev/null
  qvm-start "$1" >/dev/null 2>&1 || echo "  WARN: qvm-start $1 failed"
}
open_qdb() {  # make qubesd open (or reuse) its QubesDB connection to $1 with a harmless service entry, then remove it
  local got gone
  qvm-features $1 $PROBE 1
  got=$(qubesdb-read -d $1 /qubes-service/${PROBE#service.} 2>&1)
  qvm-features -D $1 $PROBE
  gone=$(qubesdb-read -d $1 /qubes-service/${PROBE#service.} >/dev/null 2>&1 && echo present || echo absent)
  echo "  qubesd wrote /qubes-service/${PROBE#service.} into $1's QubesDB: read back [$got], after removing the feature: $gone"
}
stop_qdb() {  # stop the dom0-side qubesdb-daemon of $1; qubesd keeps its now broken connection
  local pid
  pid=$(qdbd $1)
  [ -n "$pid" ] || { echo "STOP-QDB-FAILED: no qubesdb-daemon for $1"; exit 5; }
  kill $pid; sleep 1
  echo "  stopped qubesdb-daemon of $1 (pid $pid); still running: [$(qdbd $1)]; qubesdb-read -d $1 /name: $(qubesdb-read -d $1 /name >/dev/null 2>&1; echo exit $?)"
}
guard() {
  local q st bad=
  for q in $(qvm-ls --raw-data --fields NAME,STATE | awk -F'|' '$2=="Running" || $2=="Paused" {print $1}'); do
    case $q in dom0|$P-*) continue;; esac
    qvm-prefs $q | grep -q -E '^netvm +D ' || continue
    st=$(qvm-ls --raw-data --fields STATE $q)
    if [ "$(qvm-prefs $q klass)" = TemplateVM ] && [ "$st" = Running ] && [ "$(libvirt_ifaces $q)" = 0 ]; then
      echo "  guard: $q follows the default; running template, no ethernet interface in its libvirt XML"
      continue
    fi
    bad="$bad $q($st)"
  done
  if [ -n "$bad" ]; then echo "GUARD-STOP: qubes outside the test set follow default_netvm:$bad"; exit 3; fi
}
break_vif() {  # remove the qube's vif behind libvirt's back, so its libvirt detach fails
  xl network-detach "$1" 0
  echo "  after xl network-detach $1 0: vifs=[$(vifs $1)] libvirt-interfaces=$(libvirt_ifaces $1)"
}
reset_to_a() {
  qubes-prefs default_netvm $A
  local q ad
  ad=$(xl domid $A)
  for q in $Q1 $Q2 $Q3; do
    qvm-check -q --paused $q 2>/dev/null && qvm-unpause $q
    qvm-prefs $q | grep -q -E '^netvm +D ' || qvm-prefs -D $q netvm
    if [ "$(vifs $q)" != "backend=$ad state=4 " ] || [ "$(libvirt_ifaces $q)" != 1 ] || [ -z "$(qdbd $q)" ]; then restart_q $q; fi
  done
}
switch() {  # $1 label, rest: command
  local label=$1 t0 rc; shift
  guard
  state "$label, before"
  t0=$(date +%s)
  echo "### $(hm) $label: $*"
  "$@" 2>&1 | sed 's/^/  | /'
  rc=${PIPESTATUS[0]}
  echo "  exit code $rc"
  sleep 2
  echo "  journal:"; journal_since $t0 | sed 's/^/  j /'
  journal_save $t0 "$(echo "$label" | tr ' /' '__')"
}

lockwaiters() {
  local ino p
  ino=$(stat -c %i /root/e2e/LOCK)
  for p in $(awk -v ino=":$ino" '$2 == "->" && substr($7, length($7) - length(ino) + 1) == ino {print $6}' /proc/locks); do
    while [ "$p" -gt 1 ] 2>/dev/null; do echo $p; p=$(awk '/^PPid:/{print $2}' /proc/$p/status 2>/dev/null); done
  done | sort -u
}
openlanes() {
  python3 - "$LANE" <<'PY'
import calendar, re, sys, time
me = sys.argv[1]
state = {}
for ln in open("/root/e2e/SWAP.log", errors="replace"):
    p = ln.split(None, 3)
    if len(p) < 3:
        continue
    word = p[2].rstrip(":")
    if word == "END" or re.search(r"[;.] END[: ]", ln):
        state[p[1]] = ("END", p[0])
    elif word == "START":
        state[p[1]] = ("START", p[0])
for lane, (word, ts) in state.items():
    try:
        t = calendar.timegm(time.strptime(ts, "%Y-%m-%dT%H:%M:%SZ"))
    except ValueError:
        continue
    if lane != me and word == "START" and time.time() - t < 6 * 3600:
        print(lane)
PY
}
busy() {
  local p pid c a d w lanes others open qv
  open=$(openlanes | tr '\n' ' ')
  w=" $(lockwaiters | tr '\n' ' ') "
  lanes=$(for p in /proc/[0-9]*; do
      pid=${p#/proc/}
      case "$w" in *" $pid "*) continue;; esac
      case "$(cat $p/comm 2>/dev/null)" in qrexec-policy-a*) continue;; esac
      c=$(readlink $p/cwd 2>/dev/null)
      a=$({ tr '\0' ' ' < $p/cmdline; } 2>/dev/null)
      d=$(printf '%s/\n%s\n' "$c" "$a" | grep -o '/root/e2e/[^/ ]*/' | grep -v -x "/root/e2e/$LANE/" | head -1)
      [ -n "$d" ] || continue
      [ "$(ps -o etimes= -p $pid 2>/dev/null | tr -d ' ')" -lt 7200 ] 2>/dev/null || continue
      d=${d#/root/e2e/}; echo "${d%/}"
    done | sort -u | tr '\n' ' ')
  qv=$(ps -eo args= | grep -E '^/usr/bin/python3 /usr/bin/qvm-' | grep -v -E "qvm-start-daemon|$P-" | cut -d' ' -f2- | cut -c1-60 | sort -u | tr '\n' ';')
  others=$(journalctl -u qubesd --since "-3min" --no-pager -o cat 2>/dev/null | grep -E "vm\.[A-Za-z]*\.?[a-z0-9-]+" -o | grep -v -E "$P" | sort -u | tr '\n' ' ')
  [ -n "$lanes$others$open$qv" ] && { echo "  $(hm) waiting: open START in SWAP.log [$open], scripts of other lanes [$lanes], qvm calls on other qubes [$qv], qubesd calls for other qubes in the last 3 minutes [$others]"; return 0; }
  return 1
}
