#!/bin/bash
# REV-255-UKI arms under BIOS (OVMF cannot start this PV dom0, see the attempt3 logs). The "UKI" arms boot the exact
# no-hostonly initramfs embedded in each unified image, through the normal Qubes GRUB entry with GRUB_CMDLINE_LINUX.
set -u
W=/srv/qubes-lab/runs/REV-255-UKI; D0=$W/bin/d0.sh; A=$W/bin/arm.sh
S=$W/logs/arms-summary.txt
run() { # name fw testdisk entry expected
  bash $A "$1" "$2" "$3" "$4" > /dev/null 2>&1
  got=$(grep -o -E 'RESULT [A-Z_]+' $W/logs/arm-$1.result | head -1 | cut -d' ' -f2)
  c=$W/logs/arm-$1-com1.log
  rd=$(tr -d '\r' < $c | grep -a -o -E 'Init\. ramdisk: [0-9a-f]+->[0-9a-f]+' | head -1 | sed -E 's/.*: ([0-9a-f]+)->([0-9a-f]+)/\1 \2/')
  rdsz=$( [ -n "$rd" ] && set -- $rd && echo $(( 0x$2 - 0x$1 )) )
  echo "$1 firmware=$2 testdisk=$3 expected=$5 got=$got [initrd_bytes=${rdsz:-?}] $( [ "$got" = "$5" ] && echo OK || echo MISMATCH )" | tee -a $S
}
d0() { echo "### dom0: $*" >> $W/logs/arms-dom0.txt; $D0 "$@" >> $W/logs/arms-dom0.txt 2>&1; }
echo "## run-arms (BIOS, resumed at U1) start $(date -u +%FT%TZ) host_boot_id=$(cat /proc/sys/kernel/random/boot_id)" | tee -a $S
# resumed after the test root got os-release (systemd only switches into an OS tree); /boot already holds the
# stock unified image's initramfs (usenoho.sh stock ran after M0)
# 1. no-hostonly initramfs from the stock unified image, option on the command line
run U1-noho-stock bios 1 - TEST_ROOT_INIT
run M1-maint-noho-stock bios 0 - DOM0_UP
d0 'bash /root/r255/usenoho.sh patched'
# 2. from the unified image with this PR, then with both commits reverted
run U2-noho-patched bios 1 - DOM0_UP
d0 'bash /root/r255/usenoho.sh revert'
run U3-noho-revert bios 1 - TEST_ROOT_INIT
run M2-maint bios 0 - DOM0_UP
# 3. hostonly: stock, patched without the option (copied devices file), patched with it, reverted
d0 'bash /root/r255/swap.sh stock'
run H1-hostonly-stock bios 1 - TEST_ROOT_INIT
run M3-maint bios 0 - DOM0_UP
d0 'bash /root/r255/swap.sh patched && bash /root/r255/setarg.sh off'
run H2-hostonly-patched-noopt bios 1 - DOM0_UP
d0 'bash /root/r255/setarg.sh on'
run H3-hostonly-patched-opt bios 1 - DOM0_UP
d0 'bash /root/r255/swap.sh revert'
run H4-hostonly-revert bios 1 - TEST_ROOT_INIT
run M4-maint bios 0 - DOM0_UP
# 4. must keep working (patched package, option on)
d0 'bash /root/r255/swap.sh patched && bash /root/r255/usenoho.sh patched'
run R1-noho-patched-normal bios 0 - DOM0_UP
d0 'bash /root/r255/qubetest.sh e2e-rev255-vm'
d0 'bash /root/r255/swap.sh patched'
run R2-hostonly-patched-normal bios 0 - DOM0_UP
d0 'bash /root/r255/pool2.sh'
d0 'bash /root/r255/usenoho.sh patched'
run R3-noho-patched-pool2-added bios 1 - DOM0_UP
d0 'vgs; qvm-pool info pool2 | head -5; bash /root/r255/qubetest.sh e2e-rev255-pool2vm'
d0 'bash /root/r255/swap.sh patched'
run R3-hostonly-patched-pool2-added bios 1 - DOM0_UP
d0 'vgs; lvs qubes_pool2'
d0 'bash /root/r255/setarg.sh off && bash /root/r255/usenoho.sh patched'
run R4-noho-patched-without-option bios 0 - DOM0_UP
d0 'bash /root/r255/upgraded.sh on && bash /root/r255/setarg.sh on'
run R5-hostonly-upgraded-layout bios 1 - DOM0_UP
d0 'vgs; pvs; bash /root/r255/usenoho.sh patched'
run R5-noho-upgraded-layout bios 1 - DOM0_UP
d0 'bash /root/r255/upgraded.sh off'
d0 'bash /root/r255/refreshcheck.sh'
echo "## run-arms end $(date -u +%FT%TZ)" | tee -a $S
echo RUN_ARMS_DONE | tee -a $S
