#!/bin/bash
set -eu
cfg=/boot/grub2/grub.cfg
custom=/boot/grub2/custom.cfg
case ${1:?set <id> <xen image in /boot>|clear} in
set)
    id=recheck-$2
    img=$3
    [ -e "$custom" ] && { echo "custom.cfg exists, refusing"; exit 1; }
    [ -e "/boot/$img" ] || { echo "/boot/$img missing"; exit 1; }
    awk -v id="$id" -v img="$img" '
        /^menuentry .Qubes, with Xen hypervisor. / && !done {
            inside = 1
            sub(/^menuentry .Qubes, with Xen hypervisor./, "menuentry '\''recheck one-shot: " img "'\''")
            sub(/\$menuentry_id_option .[^ ]*. \{$/, "$menuentry_id_option '\''" id "'\'' {")
        }
        inside && /^\tmultiboot2\t\/xen-4\.19\.6\.gz / { sub(/\/xen-4\.19\.6\.gz/, "/" img) }
        inside { print }
        inside && /^}$/ { inside = 0; done = 1 }
    ' "$cfg" > "$custom"
    grep -q "multiboot2.*/$img " "$custom" || { echo "image not substituted"; rm -f "$custom"; exit 1; }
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
