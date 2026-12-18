#!/bin/bash
set -eu
cfg=/boot/grub2/grub.cfg
custom=/boot/grub2/custom.cfg
case ${1:?set <id> "<extra dom0 kernel options>"|clear} in
set)
    id=recheck-$2
    opts=$3
    [ -e "$custom" ] && { echo "custom.cfg exists, refusing"; exit 1; }
    awk -v id="$id" -v opts="$opts" '
        /^menuentry .Qubes, with Xen hypervisor. / && !done {
            inside = 1
            sub(/^menuentry .Qubes, with Xen hypervisor./, "menuentry '\''recheck one-shot dom0: " opts "'\''")
            sub(/\$menuentry_id_option .[^ ]*. \{$/, "$menuentry_id_option '\''" id "'\'' {")
        }
        inside && /^\tmodule2\t\/vmlinuz-/ { sub(/[ \t]+$/, ""); $0 = $0 " " opts }
        inside { print }
        inside && /^}$/ { inside = 0; done = 1 }
    ' "$cfg" > "$custom"
    grep -q "module2.*/vmlinuz-.* $opts\$" "$custom" || { echo "option not added to the dom0 line"; rm -f "$custom"; exit 1; }
    grub2-script-check "$custom"
    grub2-reboot "$id"
    cat "$custom"
    grub2-editenv list
    ;;
clear)
    rm -f "$custom"
    grub2-editenv - unset next_entry
    grub2-editenv list
    ;;
esac
