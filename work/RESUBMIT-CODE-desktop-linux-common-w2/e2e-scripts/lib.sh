# sourced by run.sh and the scen-*.sh scripts; run.sh holds flock /root/e2e/LOCK
D=/root/e2e/RESUBMIT-CODE-dlc-w2; LANE=RESUBMIT-CODE-desktop-linux-common-w2
A=/home/user/.local/share/qubes-appmenus
log(){ echo "[$(date -u +%H:%M:%S)] $*"; }
swaplog(){ echo "$(date -u +%FT%TZ) $LANE $*" >> /root/e2e/SWAP.log; }
U(){ runuser -u user -- "$@"; }
wait_qubesd(){ for i in $(seq 90); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 1; done; log "qubesd NOT answering"; return 1; }
versions(){
  log "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id); KSM in dom0: run=$(cat /sys/kernel/mm/ksm/run) pages_shared=$(cat /sys/kernel/mm/ksm/pages_shared); uname -r: $(uname -r); xen: $(xl info | awk '/xen_version/{print $3}'); $(cat /etc/qubes-release 2>/dev/null)"
  rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 python3-qubesadmin qubes-desktop-linux-common qubes-menus xen 2>&1 | tr '\n' ' '; echo
}
digests(){ rpm -q --qf '[%{FILEDIGESTS} %{FILENAMES}\n]' qubes-desktop-linux-common | grep -E 'qubesappmenus/__init__.py$|qubesappmenusext/__init__.py$' | sed 's/^/      /'; }
inst(){
  log "installing: $(cd $1 && ls qubes-desktop-linux-common-[0-9]*.noarch.rpm qubes-menus-*.noarch.rpm | tr '\n' ' ')"
  swaplog "SWAP $(basename $1)"
  rpm -Uvh --oldpackage --replacepkgs $1/qubes-desktop-linux-common-[0-9]*.noarch.rpm $1/qubes-menus-*.noarch.rpm 2>&1 | grep -v '^\s*$' | tail -2
  systemctl restart qubesd; wait_qubesd
  log "now: $(rpm -q qubes-desktop-linux-common qubes-menus | tr '\n' ' ') qubesd=$(systemctl is-active qubesd)"
  digests
}
# journal lines of the appmenus extension about qube $2 since epoch $1
calls(){ journalctl -u qubesd --since "@$1" --no-pager -o cat | grep -E "(Updating|Removing) appmenus for '$2'"; }
counts(){ local c; c=$(calls "$1" "$2"); echo "updates=$(printf '%s' "$c" | grep -c Updating) removals=$(printf '%s' "$c" | grep -c Removing)"; }
