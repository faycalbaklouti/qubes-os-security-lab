# sourced by the run scripts of lane RESUBMIT-V3-core-admin-1029 (root in dom0 of dom0)
LANE=RESUBMIT-V3-core-admin-1029
R=/root/e2e/$LANE
T=fedora-44-xfce
P=e2e-r1029t
A=$P-fwa; B=$P-fwb; PVH=$P-pvh; HVM=$P-hvm; WIN=$P-win
TEST_IP=192.168.123.45
XENPKGS="xen xen-hypervisor xen-libs xen-licenses xen-runtime python3-xen"
SDPKGS="xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full"
STOCK_CORE=/root/e2e/RESUBMIT-CODE-core-admin-client-w2a/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
PATCHED_CORE=$R/rpms/qubes-core-dom0-4.3.53-1.r1029.fc41.noarch.rpm
mkdir -p $R/logs

ts() { date -u +%FT%TZ; }
hm() { date -u +%H:%M:%S; }
say() { printf '\n### %s  [%s]\n' "$*" "$(ts)"; }
swaplog() { echo "$(ts) $LANE $*" >> /root/e2e/SWAP.log; }
boot() { cat /proc/sys/kernel/random/boot_id; }
waitqubesd() { local i; for i in $(seq 1 90); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 2; done; echo "WARN: qubesd not answering"; }

header() {
  echo "== $1 $(ts) host=$(hostname) boot_id=$(boot) KSM run=$(cat /sys/kernel/mm/ksm/run)"
  rpm -q $XENPKGS $SDPKGS qubes-core-dom0 | tr '\n' ' '; echo
  echo "libxenlight.so.4.19.0 sha256 $(sha256sum /usr/lib64/libxenlight.so.4.19.0 | cut -c1-16); stubdom rootfs sha256 std $(sha256sum /usr/libexec/xen/boot/qemu-stubdom-linux-rootfs | cut -c1-16) full $(sha256sum /usr/libexec/xen/boot/qemu-stubdom-linux-full-rootfs | cut -c1-16); net.py sha256 $(sha256sum /usr/lib/python3*/site-packages/qubes/vm/mix/net.py | cut -c1-16)"
}
rpmv() { rpm -V $XENPKGS $SDPKGS qubes-core-dom0 2>&1 | grep -v '^$'; }

swap_xen() {
  echo "[swap] $(ts) xen packages -> $1"
  rpm -Uvh --oldpackage --replacepkgs --quiet $1/*.rpm 2>&1 | grep -v -E '^\s*$' | tail -3
  systemctl restart virtxend; sleep 2; systemctl restart qubesd; waitqubesd
  swaplog "SWAP xen packages now $(rpm -q xen-libs) (boot_id $(boot))"
  echo "[swap] $(ts) now $(rpm -q xen-libs); libxenlight.so sha256 $(sha256sum /usr/lib64/libxenlight.so.4.19.0 | cut -c1-16)"
}
swap_stubdom() {
  echo "[swap] $(ts) stubdom packages -> $1"
  rpm -Uvh --oldpackage --replacepkgs --quiet $1/*.rpm 2>&1 | grep -v -E '^\s*$' | tail -3
  swaplog "SWAP stubdom packages now $(rpm -q xen-hvm-stubdom-linux) (boot_id $(boot))"
  echo "[swap] $(ts) now $(rpm -q $SDPKGS | tr '\n' ' '); rootfs sha256 std $(sha256sum /usr/libexec/xen/boot/qemu-stubdom-linux-rootfs | cut -c1-16)"
}
swap_core() {
  echo "[swap] $(ts) qubes-core-dom0 -> $1"
  rpm -Uvh --oldpackage --replacepkgs --quiet "$1" 2>&1 | grep -v -E '^\s*$' | tail -3
  systemctl restart qubesd; waitqubesd
  swaplog "SWAP qubes-core-dom0 now $(rpm -q qubes-core-dom0) (boot_id $(boot))"
  echo "[swap] $(ts) now $(rpm -q qubes-core-dom0); net.py sha256 $(sha256sum /usr/lib/python3*/site-packages/qubes/vm/mix/net.py | cut -c1-16)"
}

testip() {  # $1 qube, $2 up|down
  if [ "$2" = up ]; then
    qvm-run -p -u root "$1" "ip link add test0 type dummy 2>/dev/null; ip link set test0 up; ip addr replace $TEST_IP/24 dev test0; nft list chain ip qubes custom-input | grep -q '$TEST_IP' || nft add ip qubes custom-input ip daddr $TEST_IP accept"
  else
    qvm-run -p -u root "$1" "ip link set test0 down"
  fi
}
netup() {
  local n
  for n in $A $B; do
    qvm-check -q $n 2>/dev/null || qvm-create --class AppVM --template $T --label red --prop provides_network=True --prop netvm='' --prop memory=400 --prop maxmem=800 $n
    qvm-features $n service.network-manager ''
    qvm-check -q --running $n || qvm-start $n
    testip $n up
  done
}
vifs() { echo "$1: [$(xl network-list "$1" 2>/dev/null | awk 'NR>1{printf "backend=%s state=%s ", $2, $5}')]"; }
dmvifs() { echo "$1-dm: [$(xl network-list "$1-dm" 2>/dev/null | awk 'NR>1{printf "backend=%s state=%s ", $2, $5}')] device/vif=[$(xenstore-list /local/domain/$(xl domid $1-dm 2>/dev/null)/device/vif 2>/dev/null | tr '\n' ' ')]"; }
domids() { echo "domids: $A=$(xl domid $A 2>/dev/null) $B=$(xl domid $B 2>/dev/null)"; }
ping1() { timeout 20 qvm-run -p -u root "$1" "ping -W 1 -n -c 1 $TEST_IP" >/dev/null 2>&1; echo "ping $TEST_IP from $1: exit $?"; }
pingd() { timeout 60 qvm-run -p -u root "$1" "i=0; while test \$i -le 10; do if ping -w 2 -n -c 1 $TEST_IP >/dev/null; then echo reply after \$i tries; exit 0; fi; i=\$((i+1)); sleep 1; done; exit 4"; echo "ping with deadline from $1: exit $?"; }
step() { echo "### $(hm) $*"; "$@"; echo "    exit code $?"; }

lockwaiters() {
  local ino p
  ino=$(stat -c %i /root/e2e/LOCK)
  for p in $(awk -v ino=":$ino" '$2 == "->" && substr($7, length($7) - length(ino) + 1) == ino {print $6}' /proc/locks); do
    while [ "$p" -gt 1 ] 2>/dev/null; do echo $p; p=$(awk '/^PPid:/{print $2}' /proc/$p/status 2>/dev/null); done
  done | sort -u
}
openlanes() {
  python3 - "$LANE" "$R/IGNORE-OPEN" <<'PY'
import calendar, os, re, sys, time
me, ignore_file = sys.argv[1], sys.argv[2]
ignore = set(open(ignore_file).read().split()) if os.path.exists(ignore_file) else set()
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
    if lane != me and lane not in ignore and word == "START" and time.time() - t < 6 * 3600:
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
  qv=$(ps -eo args= | grep -E '^/usr/bin/python3 /usr/bin/qvm-' | grep -v -E "qvm-start-daemon|($P|test-inst)-" | cut -d' ' -f2- | cut -c1-60 | sort -u | tr '\n' ';')
  others=$(journalctl -u qubesd --since "-3min" --no-pager -o cat 2>/dev/null | grep -E "vm\.[a-z0-9-]+" -o | grep -v -E "vm\.($P|test-inst)" | sort -u | tr '\n' ' ')
  [ -n "$lanes$others$open$qv" ] && { echo "  $(hm) waiting: open START in SWAP.log [$open], scripts of other lanes [$lanes], qvm calls on other qubes [$qv], qubesd calls for other qubes in the last 3 minutes [$others]"; return 0; }
  return 1
}
quietfor() {
  local i q=0 out=
  for i in $(seq 1 "$2"); do
    if out=$(busy); then
      q=0; [ $((i % 10)) = 1 ] && echo "$out"
    else
      q=$((q + 1)); [ $q -ge "$1" ] && return 0
    fi
    sleep 60
  done
  echo "  $(hm) no $1 quiet minutes in a row within $2 minutes: $out"; return 1
}
waitquiet() {
  local i out
  for i in $(seq 1 "$1"); do
    out=$(busy) || return 0
    [ $((i % 5)) = 1 ] && echo "$out"
    sleep 60
  done
  echo "  $(hm) host still busy after $1 minutes: $out"; return 1
}
