D=/root/proof
POL=/etc/qubes/policy.d/30-split-ssh-proof.policy
vrun() { timeout 300 qvm-run -p --no-gui "$@"; }
hdr() { echo "## $1 $(date -u +%FT%TZ)  dom0: $(cat /etc/qubes-release), $(rpm -q qubes-core-dom0), Xen $(xl info | awk '/xen_version/{print $3}'), dom0 KSM run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a), boot_id $(cat /proc/sys/kernel/random/boot_id)"; }
waitq() { for i in $(seq 120); do timeout 20 qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 3; done; echo "qubesd not answering"; return 1; }
pkgfile() {
  case "$1:$2" in
    fedora*:stock) echo qubes-split-ssh-1.1.0-1.fc44.noarch.rpm ;;
    fedora*:eonly) echo qubes-split-ssh-1.1.0-1.eonly.fc44.noarch.rpm ;;
    fedora*:fix)   echo qubes-split-ssh-1.1.0-1.fix.fc44.noarch.rpm ;;
    fedora*:final) echo qubes-split-ssh-1.1.0-1.final.fc44.noarch.rpm ;;
    debian*:stock) echo qubes-split-ssh_1.1.0-1+deb13u1_all.deb ;;
    debian*:eonly) echo qubes-split-ssh_1.1.0-1+deb13u1+eonly_all.deb ;;
    debian*:fix)   echo qubes-split-ssh_1.1.0-1+deb13u1+fix_all.deb ;;
    debian*:final) echo qubes-split-ssh_1.1.0-1+deb13u1+final_all.deb ;;
  esac
}
names() { case $1 in fedora*) V=ssh-vault; C=ssh-client ;; *) V=ssh-vault-deb; C=ssh-client-deb ;; esac; }
