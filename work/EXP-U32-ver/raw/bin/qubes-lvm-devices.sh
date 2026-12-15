#!/bin/sh
# Restrict LVM in the initramfs to the devices given on the kernel command line
# with rd.qubes.lvm_device=<IDTYPE>:<PART>:<IDNAME>, one per PV, using the
# fields of the PV's entry in /etc/lvm/devices/system.devices (PART is empty
# unless the PV is a partition). "dracut --print-cmdline" prints them.
# A generic (--no-hostonly) initramfs has no copy of the devices file, so
# without this its LVM activates a VG named like dom0's from any disk.
#
# The entries have no PVID on purpose: given a PVID, LVM can look for it on
# other devices (search_for_devnames, device_ids_refresh) and use a copy.

type getargs > /dev/null 2>&1 || . /lib/dracut-lib.sh

qubes_lvm_entries=
for qubes_lvm_arg in $(getargs rd.qubes.lvm_device=); do
    qubes_lvm_idtype=${qubes_lvm_arg%%:*}
    qubes_lvm_part=${qubes_lvm_arg#*:}
    qubes_lvm_idname=${qubes_lvm_part#*:}
    qubes_lvm_part=${qubes_lvm_part%%:*}
    case "$qubes_lvm_arg" in
        *:*:?*) ;;
        *) qubes_lvm_idtype= ;;
    esac
    case "$qubes_lvm_idtype:$qubes_lvm_part" in
        :* | *[!a-z0-9_]*:* | *:*[!0-9]*)
            warn "Bogus rd.qubes.lvm_device=$qubes_lvm_arg option - fix your kernel command line!"
            continue
            ;;
    esac
    qubes_lvm_entries="${qubes_lvm_entries}IDTYPE=$qubes_lvm_idtype IDNAME=$qubes_lvm_idname${qubes_lvm_part:+ PART=$qubes_lvm_part}
"
done
if [ -n "$qubes_lvm_entries" ]; then
    mkdir -p /etc/lvm/devices
    printf 'VERSION=1.1.1\n%s' "$qubes_lvm_entries" > /etc/lvm/devices/system.devices
    info "LVM uses only the devices from rd.qubes.lvm_device="
fi
unset qubes_lvm_entries qubes_lvm_arg qubes_lvm_idtype qubes_lvm_part qubes_lvm_idname
