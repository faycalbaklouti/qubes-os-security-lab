#!/bin/bash
# Take the mdev.conf rule from rootfs/gen of the base and of the patched
# stubdomain tree and match it against every bus and device number the way
# mdev does: an extended regular expression that must cover the whole name.
set -euo pipefail
fail=0
for t in base head; do
    gen="$RUN/$t/qubes-vmm-xen-stubdom-linux/rootfs/gen"
    bash -n "$gen"
    rule="$(sed -n 's/^echo "\(bus\/usb\/[^"]*\)" > "\$rootfs_dir"\/etc\/mdev.conf$/\1/p' "$gen")"
    [ -n "$rule" ] || { echo "FAIL $t: mdev.conf rule not found in rootfs/gen"; exit 1; }
    echo "$t rule: $rule"
    regex="${rule%% *}"
    [ "${rule#* }" = "0:0 660 *sh /bin/qusb.sh" ] || { echo "FAIL $t: the action part changed"; exit 1; }
    matched=0
    missed=""
    for bus in 001 009 010 099 100 127; do
        for dev in 001 002 009 010 011 099 100 127; do
            name="bus/usb/$bus/$dev"
            if printf '%s\n' "$name" | grep -Ex "$regex" > /dev/null; then
                matched=$((matched + 1))
            else
                missed="$missed $bus/$dev"
            fi
        done
    done
    # 6 buses times 8 devices, minus the root hub (device 001) on every bus
    if [ "$t" = head ]; then
        [ "$matched" = 42 ] || { echo "FAIL head: matched $matched of 42 wanted"; fail=1; }
        echo "head: $matched of 48 names match, only device 001 is left out"
        for bad in bus/usb/000/002 bus/usb/001/000 bus/usb/001/001 bus/usb/1/2 bus/usb/0010/002 bus/usb/001/0100 bus/usb/001/00a; do
            if printf '%s\n' "$bad" | grep -Ex "$regex" > /dev/null; then
                echo "FAIL head: $bad matches"; fail=1
            fi
        done
        echo "head: 000, 001 as device, short, long and non-numeric names do not match"
    else
        echo "base: $matched of 48 names match, bus/usb/001/010 is not one of them"
        printf '%s\n' "bus/usb/001/010" | grep -Ex "$regex" > /dev/null && { echo "FAIL base: device 010 matches, the defect is gone"; fail=1; }
    fi
done
[ "$fail" = 0 ]
echo "mdev.conf: the patched rule matches device and bus numbers above 009"
