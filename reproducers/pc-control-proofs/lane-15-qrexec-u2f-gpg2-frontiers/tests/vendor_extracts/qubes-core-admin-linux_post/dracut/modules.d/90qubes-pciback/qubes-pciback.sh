#!/bin/bash --

type getarg >/dev/null 2>&1 || . /lib/dracut-lib.sh
unset re HIDE_PCI usb_in_dom0 dev skip exposed

resolve_dev() {
    # [0-9a-f] must not match letters like "é" in a UTF-8 locale
    local LC_ALL=C
    local dev="${1,,}"
    local segment="0000"
    local bridge bus bus_offset
    local bdf='[0-9a-f]{2}[_:][0-9a-f]{2}\.[0-7]'

    # (S)BDF, or device path: [segment_]bus_dev.fn[-bus_dev.fn]...
    if ! [[ "$dev" =~ ^([0-9a-f]{4,8}[_:])?$bdf(-$bdf)*$ ]]; then
        echo "Invalid device format: $1" >&2
        return 1
    fi
    dev="${dev//:/_}"
    if [[ "$dev" =~ ^[0-9a-f]{4,8}_ ]]; then
        segment=$(printf "%04x" "0x${dev%%_*}")
        dev="${dev#*_}"
    fi

    while [[ "$dev" = *-* ]]; do
        bridge="${dev%%-*}"
        bridge="${bridge//_/:}"
        dev="${dev#*-}"
        # this is in hex
        bus="${dev%%_*}"
        # this is in dec
        bus_offset=$(<"/sys/bus/pci/devices/$segment:$bridge/secondary_bus_number") || return
        bus=$(printf "%02x" $(( "0x$bus" + bus_offset )) )
        dev="${bus}_${dev#*_}"
    done
    echo "$segment:${dev//_/:}"
}

# getargs prints one line per occurrence of the option, and the option name
# itself for an occurrence without "="; print the values separated by commas
qubes_getargs() {
    getargs "$1" | while read -r val; do
        if [ "$val" = "$1" ]; then
            warn "Ignoring $1 without a value"
        else
            printf '%s,' "$val"
        fi
    done
}

usb_in_dom0=false

if getargbool 0 rd.qubes.hide_all_usb; then
    # Select all networking and USB devices
    re='0(2|c03)'
elif ! getargbool 1 usbcore.authorized_default; then
    # Select only networking devices, but enable USBguard
    re='02'
    usb_in_dom0=true
else
    re='02'
    warn 'USB in dom0 is not restricted. Consider rd.qubes.hide_all_usb or usbcore.authorized_default=0.'
fi

HIDE_PCI=$(set -o pipefail; { lspci -mm -n | awk "/^[^ ]* \"$re/ {print \$1}";}) ||
    die 'Cannot obtain list of PCI devices to unbind.'

manual_pcidevs=$(qubes_getargs rd.qubes.hide_pci)
manual_pcidevs="${manual_pcidevs,,}"
case $manual_pcidevs in
(*[!0-9a-f_.:,-]*) warn 'Bogus rd.qubes.hide_pci option - fix your kernel command line!';;
esac
HIDE_PCI="$HIDE_PCI ${manual_pcidevs//,/ }"

# XXX should this be fatal?
ws=$' \n'
[[ $HIDE_PCI =~ ^[0-9a-f_.:$ws-]+$ ]] ||
    die 'Bogus PCI device list - fix your kernel command line!'
modprobe xen-pciback 2>/dev/null || :
dom0_usb=
IFS=, read -r -a dom0_usb_entries <<< "$(qubes_getargs rd.qubes.dom0_usb)"
for exposed in "${dom0_usb_entries[@]}"; do
    [ -n "$exposed" ] || continue
    if exposed=$(resolve_dev "$exposed"); then
        dom0_usb="$dom0_usb $exposed"
    else
        warn 'Bogus rd.qubes.dom0_usb entry ignored - fix your kernel command line!'
    fi
done
if [ -n "$dom0_usb" ] ; then
    usb_in_dom0=true
fi

bind_failed=false
# ... and hide them so that Dom0 doesn't load drivers for them
for dev in $HIDE_PCI; do
    if ! BDF=$(resolve_dev "$dev") || [ -z "$BDF" ]; then
        die "Cannot find device '$dev' to hide"
    fi
    skip=false
    for exposed in $dom0_usb; do
        if [ "$BDF" = "$exposed" ]; then skip=true; fi
    done
    if [ "$skip" = true ]; then continue; fi
    if ! [ -e "/sys/bus/pci/devices/$BDF" ]; then
        warn "PCI device $BDF ('$dev') not found"
        bind_failed=true
        continue
    fi
    if [ -e "/sys/bus/pci/devices/$BDF/driver" ]; then
        echo -n "$BDF" > "/sys/bus/pci/devices/$BDF/driver/unbind" || bind_failed=true
    fi
    echo -n "$BDF" > /sys/bus/pci/drivers/pciback/new_slot || bind_failed=true
    echo -n "$BDF" > /sys/bus/pci/drivers/pciback/bind || bind_failed=true
done
if [ "$bind_failed" = true ]; then
    hypervisor_type=
    if [ -r /sys/hypervisor/type ]; then
        read -r hypervisor_type < /sys/hypervisor/type || \
            die 'Cannot determine hypervisor type'
    fi
    if [ "$hypervisor_type" = "xen" ]; then
        die 'Cannot unbind PCI devices.'
    else
        warn 'Cannot unbind PCI devices - not running under Xen'
    fi
fi
if [ "$usb_in_dom0" = true ]; then
    info "Restricting USB in dom0 via usbguard."
    systemctl --quiet -- enable usbguard.service
    systemctl --no-block start usbguard.service
fi
