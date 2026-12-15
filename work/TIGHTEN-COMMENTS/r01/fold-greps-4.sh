set -e
T=$(mktemp -d /tmp/tc-r01d.XXXX)
git -C /srv/qubes-lab/tracker archive 99b92ef5ef15d435a6ba95a9e36c53d31b7c1a99 proofs/QubesOS__qubes-issues__11369-xen-mitigations/logs | tar x -C "$T"
cd "$T/proofs/QubesOS__qubes-issues__11369-xen-mitigations/logs"
echo "$ grep -H -o 'PAY_IDLE_MHZ=[0-9.]* PAY_BUSY_MHZ=[0-9.]*' bare-metal-b/cleanstock-stock-hdc-on-epp0-synced-slot200.log bare-metal-b/bootc-hdc-no-epp0-synced-slot200.log bare-metal-b/bootc-hdc-no-desired35-synced-slot200.log"
grep -H -o 'PAY_IDLE_MHZ=[0-9.]* PAY_BUSY_MHZ=[0-9.]*' bare-metal-b/cleanstock-stock-hdc-on-epp0-synced-slot200.log bare-metal-b/bootc-hdc-no-epp0-synced-slot200.log bare-metal-b/bootc-hdc-no-desired35-synced-slot200.log
cd /; rm -rf "$T"
