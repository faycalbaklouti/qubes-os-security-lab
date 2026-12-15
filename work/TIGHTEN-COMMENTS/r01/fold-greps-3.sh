set -e
T=$(mktemp -d /tmp/tc-r01c.XXXX)
git -C /srv/qubes-lab/tracker archive 99b92ef5ef15d435a6ba95a9e36c53d31b7c1a99 proofs/QubesOS__qubes-issues__11369-xen-mitigations/logs | tar x -C "$T"
cd "$T/proofs/QubesOS__qubes-issues__11369-xen-mitigations/logs"
echo "=== full SUMMARY lines"
grep -H '^SUMMARY' bare-metal-a/hwp-cal-slot200.log bare-metal-b/bootc-hdc-no-synced-slot200.log bare-metal-b/bootc-hdc-no-noturbo-synced-slot200.log bare-metal-b/cleanstock-stock-hdc-on-epp0-synced-slot200.log bare-metal-b/bootc-hdc-no-epp0-synced-slot200.log bare-metal-b/bootc-hdc-no-desired35-synced-slot200.log | cut -c1-400
echo "=== MHz fields"
grep -H -o -E 'idle_mhz=[0-9.]+|busy_mhz=[0-9.]+|mhz_idle=[0-9.]+|mhz_busy=[0-9.]+|(zero|one|bit0|bit1)_mhz=[0-9.]+' bare-metal-a/hwp-cal-slot200.log bare-metal-b/bootc-hdc-no-synced-slot200.log bare-metal-b/cleanstock-stock-hdc-on-epp0-synced-slot200.log bare-metal-b/bootc-hdc-no-epp0-synced-slot200.log bare-metal-b/bootc-hdc-no-desired35-synced-slot200.log | head -20
echo "=== stock-overhead timing"
grep -H -E '^(QREXEC_30_MS|BOOT_3_S) ' bare-metal-b/cleanstock-overhead.log bare-metal-b/stock-overhead.log bare-metal-b/bootd-lock-harden-overhead.log
echo "=== host of each frequency log (meta)"
ls bare-metal-a | head -30
cd /; rm -rf "$T"
