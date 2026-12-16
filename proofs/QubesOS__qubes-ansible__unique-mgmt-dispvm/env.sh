d=/root/run
T=fedora-44-mgmt
DVM=mgmt-dvm
WK=work
LONG=longtarget-name-with-31-chars-x
M=disp-mgmt-work
MG=mgmtvm
STORE=backups
MT=managed
MGPOL=/etc/qubes/policy.d/30-mgmtvm.policy
LANE=this run
PS4='$ '
swaplog() {
    echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) $LANE $* (boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run))" >> /root/SWAP.log
}
