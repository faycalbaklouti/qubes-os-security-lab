#!/bin/bash
## The root hash check (CONFIG_ROOT_CHECK_AT_BOOT) must notice a changed
## /sbin/kexec and a new /usr/bin/kexec-helper.
## Runs the real root-hashes-gui.sh: -n creates and signs the hash file of a fake
## root disk, -c checks it. Stubs stand for the disk layers, mount and whiptail.
. "$HARNESS_DIR/lib.sh"
write_config CONFIG_TPM=n CONFIG_BASIC=n CONFIG_BRAND_NAME=Heads CONFIG_ROOT_DEV="$WORK/rootdev" CONFIG_ROOT_DIRLIST='"bin boot lib sbin usr"'
override_hardware_functions
make_owner_key
: > "$WORK/rootdev"
stub_logging mount umount whiptail
printf '#!/bin/bash\nexit 1\n' > "$WORK/stubs/cryptsetup"
printf '#!/bin/bash\necho "$1: TYPE=\\"ext4\\""\n' > "$WORK/stubs/blkid"
printf '#!/bin/bash\ncat "$@"\n' > "$WORK/stubs/less"
chmod +x "$WORK"/stubs/*
## whiptail answers "no" to every question, which declines to update the hashes
printf '#!/bin/bash\necho "whiptail $*" >> "$WORK/calls.log"\ncase " $* " in *" --yesno "*) exit 1 ;; esac\nexit 0\n' > "$WORK/stubs/whiptail"

mkdir -p /root/bin /root/boot /root/lib /root/sbin /root/usr/bin
echo LEGIT_LS > /root/bin/ls
echo LEGIT_KEXEC > /root/sbin/kexec
echo LEGIT_LIB > /root/lib/libc.so
echo LEGIT_TOOL > /root/usr/bin/tool

root-hashes-gui.sh -n > "$WORK/create.log" 2>&1 || { cat "$WORK/create.log"; fail "creating the root hash file"; finish; }
pass "root-hashes-gui.sh -n created and signed the root hash file"
check "the root hash file exists" test -s /boot/kexec_root_hashes.txt

root-hashes-gui.sh -c > "$WORK/check1.log" 2>&1; rc=$?
[ "$rc" -eq 0 ] && pass "an unchanged root passes the check" || { cat "$WORK/check1.log"; fail "an unchanged root fails the check (status $rc)"; }

rm -f /tmp/hash_output_mismatches
echo EVIL_KEXEC > /root/sbin/kexec
echo EVIL > /root/usr/bin/kexec-helper
root-hashes-gui.sh -c > "$WORK/check2.log" 2>&1; rc=$?
if [ "$rc" -ne 0 ]; then pass "a changed /sbin/kexec and a new /usr/bin/kexec-helper fail the check"; else fail "a changed /sbin/kexec and a new /usr/bin/kexec-helper pass the check"; fi
finish
