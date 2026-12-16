# sourced by run.sh and scen.sh; run.sh holds flock /root/e2e/LOCK
D=/root/e2e/RV3DLC84; LANE=RESUBMIT-V3-desktop-linux-common-2
A=/home/user/.local/share/qubes-appmenus
log(){ echo "[$(date -u +%H:%M:%S)] $*"; }
swaplog(){ echo "$(date -u +%FT%TZ) $LANE $*" >> /root/e2e/SWAP.log; }
U(){ runuser -u user -- "$@"; }
wait_qubesd(){ for i in $(seq 90); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 1; done; log "qubesd NOT answering"; return 1; }
versions(){
  log "KSM in dom0: run=$(cat /sys/kernel/mm/ksm/run); uname -r: $(uname -r); xen: $(xl info | awk '/xen_version/{print $3}'); $(cat /etc/qubes-release 2>/dev/null)"
  rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 python3-qubesadmin qubes-desktop-linux-common qubes-menus xen 2>&1 | tr '\n' ' '; echo
}
inst(){
  log "installing: $(cd $1 && ls qubes-desktop-linux-common-[0-9]*.noarch.rpm qubes-menus-*.noarch.rpm | tr '\n' ' ')"
  swaplog "SWAP $(basename $1)"
  rpm -Uvh --oldpackage --replacepkgs $1/qubes-desktop-linux-common-[0-9]*.noarch.rpm $1/qubes-menus-*.noarch.rpm 2>&1 | grep -v '^\s*$' | tail -2
  systemctl restart qubesd; wait_qubesd
  log "now: $(rpm -q qubes-desktop-linux-common qubes-menus | tr '\n' ' ') qubesd=$(systemctl is-active qubesd)"
  sha256sum /usr/lib/python3*/site-packages/qubesappmenus/__init__.py
}
