# helpers for the live runs of the proper fix behind QubesOS/qubes-core-admin#1029 (sourced, root in dom0)
LANE=RESUBMIT-V3-core-admin-1029
D=/root/test-run/$LANE
T=fedora-44-xfce
P=e2e-r1029
A=$P-fwa; B=$P-fwb; NET=$P-net; HVM=$P-hvm; HVMFULL=$P-hvmfull; HVMPV=$P-hvmpv; APVH=$P-apvh; BPV=$P-bpv
XENPKGS="xen xen-hypervisor xen-libs xen-licenses xen-runtime python3-xen"
SDPKGS="xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full"
declare -A IP GW
ts() { date -u +%FT%TZ; }
hm() { date -u +%H:%M:%S; }
say() { printf '\n### %s  [%s]\n' "$*" "$(ts)"; }
swaplog() { echo "$(ts) $LANE $*" >> /root/e2e/SWAP.log; }
waitqubesd() { local i; for i in $(seq 1 90); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 2; done; echo "WARN: qubesd not answering"; }

header() {
  echo "== $1 start $(ts) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) KSM run=$(cat /sys/kernel/mm/ksm/run)"
  rpm -q $XENPKGS $SDPKGS qubes-core-dom0 libvirt-daemon-driver-libxl | tr '\n' ' '; echo
  echo "dom0 kernel $(uname -r); xen $(xl info | awk '/^xen_version/{print $3}')"
  echo "libxenlight.so.4.19.0 sha256 $(sha256sum /usr/lib64/libxenlight.so.4.19.0 | cut -c1-16); stubdom rootfs sha256 std $(sha256sum /usr/libexec/xen/boot/qemu-stubdom-linux-rootfs | cut -c1-16) full $(sha256sum /usr/libexec/xen/boot/qemu-stubdom-linux-full-rootfs | cut -c1-16)"
  echo "rpm -V: $(rpm -V $XENPKGS $SDPKGS 2>&1 | grep -v '^$' | wc -l) lines"
}

swap_xen() {
  local dir=$1
  echo "[swap] $(ts) xen packages -> $dir ($(ls $dir | tr '\n' ' '))"
  rpm -Uvh --oldpackage --replacepkgs --quiet $dir/*.rpm 2>&1 | grep -v -E '^\s*$' | tail -3
  systemctl restart virtxend; sleep 2; systemctl restart qubesd; waitqubesd
  echo "[swap] $(ts) now $(rpm -q xen-libs); virtxend $(systemctl is-active virtxend), qubesd $(systemctl is-active qubesd); libxenlight.so sha256 $(sha256sum /usr/lib64/libxenlight.so.4.19.0 | cut -c1-16)"
  swaplog "SWAP xen packages now $(rpm -q xen-libs) (boot_id $(cat /proc/sys/kernel/random/boot_id))"
  rpm -V $XENPKGS | grep -v -E '^\s*$' | sed 's/^/[swap] rpm -V: /'
}
swap_stubdom() {
  local dir=$1
  echo "[swap] $(ts) stubdom packages -> $dir"
  rpm -Uvh --oldpackage --replacepkgs --quiet $dir/*.rpm 2>&1 | grep -v -E '^\s*$' | tail -3
  echo "[swap] $(ts) now $(rpm -q $SDPKGS | tr '\n' ' '); rootfs sha256 std $(sha256sum /usr/libexec/xen/boot/qemu-stubdom-linux-rootfs | cut -c1-16) full $(sha256sum /usr/libexec/xen/boot/qemu-stubdom-linux-full-rootfs | cut -c1-16)"
  swaplog "SWAP stubdom packages now $(rpm -q xen-hvm-stubdom-linux) (boot_id $(cat /proc/sys/kernel/random/boot_id))"
  rpm -V $SDPKGS | grep -v -E '^\s*$' | sed 's/^/[swap] rpm -V: /'
}

load_ips() { local q; for q in "$@"; do IP[$q]=$(qvm-prefs $q ip); done; for q in $A $B $NET; do GW[$q]=$(qvm-prefs $q ip 2>/dev/null); done; }

vifs() { xl network-list "$1" 2>/dev/null | awk 'NR>1{printf "backend-domid=%s state=%s  ", $2, $5}'; }
dmvif() { xenstore-list /local/domain/$(xl domid $1-dm 2>/dev/null)/device/vif 2>/dev/null | tr '\n' ' '; }

netstate() {
  echo "  $(hm) domids: $NET=$(xl domid $NET 2>/dev/null) $A=$(xl domid $A 2>/dev/null) $B=$(xl domid $B 2>/dev/null)"
  local q
  for q in "$@"; do
    printf '    %-18s netvm=%-16s ip=%-12s %-8s vif: %s\n' "$q" "$(qvm-prefs $q netvm)" "${IP[$q]}" "$(qvm-check -q --running $q 2>/dev/null && echo running || echo halted)" "$(vifs $q)"
    if [ "$(qvm-prefs $q virt_mode)" = hvm ] && qvm-check -q --running $q 2>/dev/null; then
      printf '    %-18s stubdomain domid %s vif: %s device/vif: [%s]\n' "$q-dm" "$(xl domid $q-dm 2>/dev/null)" "$(vifs $q-dm)" "$(dmvif $q)"
    fi
  done
}

# routes and neighbour entries for the given qubes' IPs in both net qubes
routes() {
  local n q
  for n in $A $B; do
    qvm-check -q --running $n 2>/dev/null || continue
    for q in "$@"; do
      echo "    $n: route for ${IP[$q]} ($q): $(qvm-run -p -u root $n "ip -o route show to ${IP[$q]}" 2>/dev/null | tr -s ' ' | tr '\n' ';')  neigh: $(qvm-run -p -u root $n "ip -o neigh show to ${IP[$q]}" 2>/dev/null | tr -s ' ' | tr '\n' ';')"
    done
  done
}

step() { local t0=$(date +%s.%N); echo "### $(hm) $*"; eval "$@"; local rc=$?; printf '    exit code %d after %.1f s\n' $rc $(echo "$(date +%s.%N) - $t0" | bc); return $rc; }

traffic() { qvm-run -q -u root "$1" '(setsid bash -c "while :; do echo test > /dev/udp/<public-ip>/9999 2>/dev/null; sleep 1; done" </dev/null >/dev/null 2>&1 &)'; }

# HTTP from the guest to a net qube's gateway address (the server runs in every net qube on port 8000)
curl_gw() { local vm=$1 n=$2; qvm-run -p -u root "$vm" "curl -s -m 5 -o /dev/null -w '%{http_code}' http://${GW[$n]}:8000/" 2>/dev/null; }

# the net qubes have no tcpdump: an nft counter per sending qube, on a prerouting chain, counts the UDP packets
cnt_setup() {
  qvm-run -p -u root "$1" 'bash -s' <<EOF
nft list table ip r1029 >/dev/null 2>&1 || { nft add table ip r1029; nft add chain ip r1029 pre '{ type filter hook prerouting priority -300; }'; }
nft list chain ip r1029 pre | grep -q 'saddr $2 ' || nft add rule ip r1029 pre ip saddr $2 udp dport 9999 counter
EOF
}
cnt_read() { qvm-run -p -u root "$1" "nft list chain ip r1029 pre" 2>/dev/null | awk -v ip="$2" '$0 ~ ("saddr " ip " ") {for (i=1;i<=NF;i++) if ($i=="packets") print $(i+1)}'; }

capture() {
  local label=$1 secs=$2 n q line a
  local -A before
  shift 2
  for n in "$@"; do for q in $QUBES; do cnt_setup $n ${IP[$q]} >/dev/null; before[$n/$q]=$(cnt_read $n ${IP[$q]}); done; done
  sleep $secs
  echo "  $(hm) capture $label: UDP packets to <public-ip>:9999 arriving in each net qube during $secs s, by sending qube"
  for n in "$@"; do
    line=$(printf '    in %-16s' "$n")
    for q in $QUBES; do
      a=$(cnt_read $n ${IP[$q]}); line+=" ${q#$P-}=$(( ${a:-0} - ${before[$n/$q]:-0} ))"
    done
    echo "$line" | tee -a $L/counters.txt
  done
}

start_retry() {
  local i
  for i in 1 2 3; do
    qvm-start "$1" && return 0
    echo "  $(hm) start attempt $i of $1 failed, killing it and retrying"
    qvm-kill "$1" 2>/dev/null; sleep 3
  done
  return 1
}

wait_qrexec() { local i; for i in $(seq 1 40); do timeout 60 qvm-run -q -p --no-gui -u root "$1" true >/dev/null 2>&1 && return 0; sleep 5; done; echo "  WARN: $1 qrexec not answering"; return 1; }

start_hvm() {
  start_retry "$1" && echo "  $(hm) $1 started: domid $(xl domid $1), stubdomain $1-dm domid $(xl domid $1-dm)"
  wait_qrexec "$1"
  qvm-run -p -u root "$1" 'bash -s' < $D/guest-setup.sh 2>&1 | sed 's/^/    guest: /'
  sleep 15
}

# guest-side checks after a change: flushed ARP cache, HTTP to a net qube, DHCP renewal
guest_checks() {
  local vm=$1 n=$2
  echo "    guest: $(qvm-run -p -u root $vm 'IF=$(cat /root/emu-if); ip neigh flush dev $IF; echo "neigh flushed on $IF"' 2>&1)"
  echo "    curl http://${GW[$n]}:8000/ ($n gateway): $(curl_gw $vm $n); http://${GW[$NET]}:8000/ (uplink qube, two hops): $(curl_gw $vm $NET)"
  echo "    guest neigh: $(qvm-run -p -u root $vm 'ip -o neigh show dev $(cat /root/emu-if)' 2>/dev/null | tr -s ' ' | tr '\n' ';')"
  echo "    guest DHCP renewal: $(qvm-run -p -u root $vm 'IF=$(cat /root/emu-if); udhcpc -i $IF -n -q -s /root/udhcpc.sh 2>&1 | grep -E "DHCP|lease" | tr "\n" ";"' 2>&1)"
  echo "    curl again: $(curl_gw $vm $n); two hops: $(curl_gw $vm $NET)"
}
