W=/root/e2e/REV-SPLITSSH3-DEMI-20261218
LANE=REV-SPLITSSH3-DEMI-20261218
POL=/etc/qubes/policy.d/29-e2e-rvss.policy
TF=e2e-rvss-f44
TD=e2e-rvss-d13
NETQ=e2e-rvss-net
vrun() { timeout 900 qvm-run -p --no-gui "$@"; }
hdr() { echo "## $1 $(date -u +%FT%TZ)  dom0: $(cat /etc/qubes-release), $(rpm -q qubes-core-dom0), Xen $(xl info | awk '/xen_version/{print $3}'), dom0 KSM run=$(cat /sys/kernel/mm/ksm/run), boot_id $(cat /proc/sys/kernel/random/boot_id)"; }
waitq() { for i in $(seq 120); do timeout 20 qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 3; done; echo "qubesd not answering"; return 1; }
prog() { echo "$(date -u +%FT%TZ) $*" >> $W/logs/PROGRESS; }
swaplog() { echo "$(date -u +%FT%TZ) $LANE $* (boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run))" >> /root/e2e/SWAP.log; }
pkgfile() {
  case "$1:$2" in
    $TF:stock) echo qubes-split-ssh-1.1.0-1.fc44.noarch.rpm ;;
    $TD:stock) echo qubes-split-ssh_1.1.0-1+deb13u1_all.deb ;;
    $TF:*)     echo qubes-split-ssh-1.1.0-1.$2.fc44.noarch.rpm ;;
    $TD:*)     echo qubes-split-ssh_1.1.0-1+deb13u1+$2_all.deb ;;
  esac
}
names() { case $1 in $TF) V=e2e-rvss-vault-f; C=e2e-rvss-client-f ;; *) V=e2e-rvss-vault-d; C=e2e-rvss-client-d ;; esac; }
