# Shared settings and helpers for the IF10-6829-REWORK lab scripts (sourced, runs in dom0 of the private lab)
D=/root/completion-20261212/IF10-6829-REWORK
P=e2e-if10rw
A=$P-fwa; B=$P-fwb; HVM=$P-hvm; HVMPV=$P-hvmpv
APVH=$P-a-pvh; BPV=$P-b-pv; ZPVH=$P-z-pvh
NETPY=/usr/lib/python3.13/site-packages/qubes/vm/mix/net.py
declare -A IP

ts() { date -u +%H:%M:%S; }

header() { # $1 run name
  echo "== $1 start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
  rpm -q qubes-core-dom0 xen-runtime xen-hvm-stubdom-linux libvirt-daemon-driver-libxl
  echo "dom0 kernel $(uname -r); default_kernel for qubes $(qubes-prefs default_kernel)"
  echo "installed net.py: $(grep -c 'def check_netvm_change' $NETPY) check_netvm_change, $(grep -c 'network card would stay' $NETPY) emulated-card refusal; qubesd $(systemctl is-active qubesd)"
}

load_ips() { # $@ qubes
  local q
  for q in "$@"; do IP[$q]=$(qvm-prefs $q ip); done
}

vifs() { # $1 domain: backend domid and state of each of its vifs
  xl network-list "$1" 2>/dev/null | awk 'NR>1{printf "backend-domid=%s state=%s  ", $2, $5}'
}

netstate() { # $@ qubes: netvm property and where each vif really is
  echo "  $(ts) domids: sys-firewall=$(xl domid sys-firewall 2>/dev/null) $A=$(xl domid $A 2>/dev/null) $B=$(xl domid $B 2>/dev/null); default_netvm=$(qubes-prefs default_netvm)"
  local q
  for q in "$@"; do
    printf '    %-18s netvm=%-14s ip=%-12s %-8s vif: %s\n' "$q" "$(qvm-prefs $q netvm)" "${IP[$q]}" "$(qvm-check -q --running $q 2>/dev/null && echo running || echo halted)" "$(vifs $q)"
    if [ "$(qvm-prefs $q virt_mode)" = hvm ] && qvm-check -q --running $q 2>/dev/null; then
      printf '    %-18s stubdomain vif: %s\n' "$q-dm" "$(vifs $q-dm)"
    fi
  done
}

step() { # $@ command line, run and logged with its exit code
  echo "### $(ts) $*"
  eval "$@"
  echo "    exit code $?"
}

traffic() { # $1 qube: one UDP packet per second to <public-ip>:9999
  qvm-run -q -u root "$1" '(setsid bash -c "while :; do echo if10rw > /dev/udp/<public-ip>/9999 2>/dev/null; sleep 1; done" </dev/null >/dev/null 2>&1 &)'
}

curl_code() { # $1 qube: HTTP status of http://<public-ip>/ (000 = no connection)
  qvm-run -p -u root "$1" 'curl -s -m 5 -o /dev/null -w "%{http_code}" http://<public-ip>/' 2>/dev/null
}

capture() { # $1 label, $2 seconds, rest: net qubes; counts UDP packets that arrive from each qube in $QUBES
  local label=$1 secs=$2 n q pids=()
  shift 2
  for n in "$@"; do
    timeout $((secs + 180)) qvm-run -p -u root $n "TZ=UTC timeout $secs tcpdump -nn -l -i any 'udp port 9999' 2>&1" > $L/cap-$label-$n.txt 2>&1 &
    pids+=($!)
  done
  wait "${pids[@]}"
  echo "  $(ts) capture $label: UDP packets arriving in each net qube during $secs s, by sending qube"
  for n in "$@"; do
    local line
    line=$(printf '    in %-14s' "$n")
    for q in $QUBES; do
      line+=" ${q#$P-}=$(grep -cE " In +IP ${IP[$q]//./\\.}\.[0-9]+ > 9\.9\.9\.9\.9999" $L/cap-$label-$n.txt)"
    done
    echo "$line"
  done
}

start_retry() { # $1 qube: qvm-start, retried after a kill (nested-lab HVMs sometimes hang in early boot)
  local i
  for i in 1 2 3; do
    qvm-start "$1" && return 0
    echo "  $(ts) start attempt $i of $1 failed, killing it and retrying"
    qvm-kill "$1" 2>/dev/null
    sleep 3
  done
  return 1
}

start_hvm() { # $1 emulated-card HVM: start it, take the address from the stubdomain's DHCP server, start traffic
  start_retry "$1" && echo "  $(ts) $1 started: domid $(xl domid $1), stubdomain $1-dm domid $(xl domid $1-dm)"
  qvm-run -p -u root "$1" 'bash -s' < $D/scripts/guest-setup.sh 2>&1 | sed 's/^/    guest: /'
  sleep 20
}
