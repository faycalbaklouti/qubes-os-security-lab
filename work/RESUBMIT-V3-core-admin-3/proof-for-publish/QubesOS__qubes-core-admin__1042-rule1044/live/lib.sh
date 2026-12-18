# sourced by run.sh (lane RESUBMIT-V3-core-admin-3, QubesOS/qubes-core-admin#1042, root in dom0)
# Helpers adapted from lane RESUBMIT-V3-core-admin-1029 (ben3/live/lib.sh), which ran on this host.
LANE=RESUBMIT-V3-core-admin-3
R=/root/e2e/$LANE/r1044d
T=fedora-44-xfce
P=e2e-rv3d
A=$P-neta; B=$P-netb; C1=$P-c1; C2=$P-c2; S=$P-s
A_IP=10.250.1.1; B_IP=10.250.2.1
STOCK=$R/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
PREV=$R/rpms/qubes-core-dom0-4.3.53-2.setb.fc41.noarch.rpm
NEW=$R/rpms/$(cat $R/rpms/NEW-NAME)
SOCKETS="virtxend.socket virtxend-ro.socket virtxend-admin.socket"
mkdir -p $R/logs

ts() { date -u +%FT%TZ; }
hm() { date -u +%H:%M:%S; }
say() { printf '\n### %s  [%s]\n' "$*" "$(ts)"; }
swaplog() { echo "$(ts) $LANE $*" >> /root/e2e/SWAP.log; }
boot() { cat /proc/sys/kernel/random/boot_id; }
netpy() { ls /usr/lib/python3*/site-packages/qubes/vm/mix/net.py; }
waitqubesd() { local i; for i in $(seq 1 90); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 2; done; echo "WARN: qubesd not answering"; return 1; }
header() {
  echo "== $1 $(ts) host=$(hostname) boot_id=$(boot) KSM run=$(cat /sys/kernel/mm/ksm/run)"
  echo "$(rpm -q qubes-core-dom0 xen-libs libvirt-daemon-driver-libxl | tr '\n' ' ')"
  echo "net.py sha256 $(sha256sum $(netpy) | cut -c1-16); drop-all write: $(grep -c 'blocked_addresses=addresses' $(netpy)); libvirt catch: $(grep -c 'except (qubesdb.Error, libvirt.libvirtError)' $(netpy)); loop skip: $(grep -c 'self.netvm not in self.app.domains.get_vms_connected_to(self)' $(netpy)); _address(): $(grep -c '^def _address(' $(netpy))"
}
rpmv() { rpm -V qubes-core-dom0 2>&1 | grep -v -e '^$' -e __pycache__ -e /var/run/qubes; }
swap_core() {
  echo "[swap] $(ts) qubes-core-dom0 -> $(basename $1) sha256 $(sha256sum $1 | cut -c1-16)"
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
ipof() { qvm-prefs "$1" ip; }
qdbfw() {  # $1 net qube, $2 address: the base entry, then the entries below it
  local base="/qubes-firewall/$2"
  printf 'base=[%s] ' "$(qubesdb-read -d "$1" "$base" 2>&1 | tr -d '\n')"
  qubesdb-multiread -d "$1" "$base/" 2>&1 | sort | tr '\n' ';'
}
nftchain() {  # what qubes-firewall applied in net qube $1 for address $2
  timeout 60 qvm-run --no-gui -p -u root "$1" "nft list chain ip qubes-firewall qbs-$(echo $2 | tr . -)" 2>&1 < /dev/null | grep -v -e '^table' -e '^}' -e 'chain qbs' -e '^\s*}' | tr -s ' \t\n' ' ' | cut -c1-200
}
state() {
  echo "--- $1 $(hm)"
  default_state
  local q
  for q in $C1 $C2; do
    echo "  $q: netvm=[$(qvm-prefs $q | awk '$1=="netvm"{print $2, $3}')] state=$(qvm-ls --raw-data --fields STATE $q) vifs=[$(vifs $q)] deferred-netvm-original=[$(qvm-features $q deferred-netvm-original 2>/dev/null)]"
  done
  echo "  $S: state=$(qvm-ls --raw-data --fields STATE $S) ip=$(ipof $S)"
  local n ip
  for n in $A $B; do
    qvm-check -q --running $n 2>/dev/null || { echo "  $n: not running"; continue; }
    for q in $C1 $C2; do
      ip=$(ipof $q)
      echo "  $n QubesDB for $q ($ip): $(qdbfw $n $ip)"
      echo "  $n nft for $q ($ip): $(nftchain $n $ip)"
    done
  done
}
journal_since() { journalctl -u qubesd --since "@$1" --no-pager -o cat 2>/dev/null | grep -E "$P|Cannot block traffic|unhandled|libvirtError|Traceback|Error" | cut -c1-220 | head -30; }
testip() {
  qvm-run -p -u root "$1" "ip link add test0 type dummy 2>/dev/null; ip link set test0 up; ip addr replace $2/32 dev test0; nft list chain ip qubes custom-input | grep -q '$2' || nft add ip qubes custom-input ip daddr $2 accept" < /dev/null
}
ping1() { timeout 20 qvm-run --no-gui -p -u root "$1" "ping -W 1 -n -c 1 $2" >/dev/null 2>&1 < /dev/null; echo "  ping $2 from $1: exit $?"; }
restart_q() {
  qvm-shutdown --wait --timeout 90 "$1" 2>/dev/null || qvm-kill "$1" 2>/dev/null
  qvm-start "$1" >/dev/null 2>&1 || echo "  WARN: qvm-start $1 failed"
}
followers() {  # qubes outside the test set that follow default_netvm, as name|class|state
  qvm-ls --raw-data --fields NAME,CLASS,STATE | while IFS='|' read -r q k st; do
    case $q in dom0|$P-*) continue;; esac
    qvm-prefs $q | grep -q -E '^netvm +D ' && echo "$q|$k|$st"
  done
}
guard() {  # templates have no default netvm (TemplateVM.netvm default is None); anything else stops the run
  local bad
  bad=$(followers | awk -F'|' '$2 != "TemplateVM" {print $1 "(" $3 ")"}' | tr '\n' ' ')
  if [ -n "$bad" ]; then echo "GUARD-STOP: qubes outside the test set follow default_netvm: $bad"; exit 3; fi
}
reset_to_a() {  # default A, both clients running on A, the sharing qube halted
  qvm-check -q --running $S 2>/dev/null && { qvm-kill $S 2>/dev/null || qvm-shutdown --wait --timeout 60 $S; }
  qubes-prefs default_netvm $A
  local q ad
  ad=$(xl domid $A)
  for q in $C1 $C2; do
    qvm-check -q --paused $q 2>/dev/null && qvm-unpause $q
    qvm-prefs $q | grep -q -E '^netvm +D ' || qvm-prefs -D $q netvm
    if ! qvm-check -q --running $q 2>/dev/null; then qvm-start $q >/dev/null 2>&1 || echo "  WARN: qvm-start $q failed"
    elif [ "$(vifs $q)" != "backend=$ad state=4 " ]; then restart_q $q; fi
  done
}
switch() {  # $1 label, rest: command
  local label=$1 t0 rc; shift
  guard
  t0=$(date +%s)
  echo "### $(hm) $label: $*"
  "$@" 2>&1 | sed 's/^/  | /'
  rc=${PIPESTATUS[0]}
  echo "  exit code $rc"
  sleep 3
  echo "  journal:"; journal_since $t0 | sed 's/^/  j /'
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
busy() {  # other lanes' open START in SWAP.log, their scripts, or qubesd calls for qubes outside the test set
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
