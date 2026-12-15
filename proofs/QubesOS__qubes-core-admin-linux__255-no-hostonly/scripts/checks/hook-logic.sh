#!/bin/bash
set -u
dnf -q -y install dracut >/dev/null 2>&1
rpm -q dracut bash
ln -sf /usr/lib/dracut/modules.d/99base/dracut-lib.sh /lib/dracut-lib.sh
ln -sf /usr/lib/dracut/modules.d/99base/dracut-dev-lib.sh /lib/dracut-dev-lib.sh
ln -sf /usr/lib/dracut/dracut-util /usr/bin/dracut-getarg
ln -sf /usr/lib/dracut/dracut-util /usr/bin/dracut-getargs
echo "/bin/sh is $(readlink -f /bin/sh); the hook is sourced by sh, as dracut-cmdline.sh does"
sha256sum /hook/qubes-lvm-devices.sh
run_case() {
    rm -rf /etc/lvm /etc/cmdline
    [ -n "$2" ] && printf '%s\n' "$2" > /etc/cmdline
    echo "=== $1: ${2:-<empty command line>}"
    sh -c '. /lib/dracut-lib.sh; . /hook/qubes-lvm-devices.sh' 2>&1
    if [ -e /etc/lvm/devices/system.devices ]; then
        cat /etc/lvm/devices/system.devices
    else
        echo "(no devices file written; /etc/lvm exists: $([ -e /etc/lvm ] && echo yes || echo no))"
    fi
}
U=40b2c296-9944-486c-b67c-261fef8c126e
run_case "default install" "root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-$U rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap rd.qubes.hide_all_usb"
run_case "two LUKS devices, one without the luks- prefix" "rd.luks.uuid=luks-11111111-2222-3333-4444-555555555555 rd.luks.uuid=aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee rd.lvm.lv=qubes_dom0/root"
run_case "rd.luks.name alone" "rd.luks.name=$U=cryptroot rd.lvm.lv=qubes_dom0/root"
run_case "rd.luks.uuid with rd.luks.name" "rd.luks.uuid=luks-$U rd.luks.name=$U=cryptroot"
run_case "luks.uuid without rd." "luks.uuid=$U rd.lvm.lv=qubes_dom0/root"
run_case "luks.name without rd." "luks.name=$U=cryptroot rd.lvm.lv=qubes_dom0/root"
run_case "no LUKS option (unencrypted install)" "root=/dev/mapper/qubes_dom0-root ro rd.lvm.lv=qubes_dom0/root"
run_case "empty" ""
