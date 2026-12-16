d=/root/e2e/U45A2
T=e2e-u45a2-mtpl
DVM=e2e-u45a2-mdvm
WK=e2e-u45a2-wk
LONG=e2e-u45a2-long-target-name-31ch
M=disp-mgmt-e2e-u45a2-wk
MG=e2e-u45a2-mgmt
STORE=e2e-u45a2-store
MT=e2e-u45a2-mt
MGPOL=/etc/qubes/policy.d/30-e2e-u45a2-mgmt.policy
LANE=EXP-U45-01-FABLE-A2
PS4='$ '
swaplog() {
    echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) $LANE $* (boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run))" >> /root/e2e/SWAP.log
}
