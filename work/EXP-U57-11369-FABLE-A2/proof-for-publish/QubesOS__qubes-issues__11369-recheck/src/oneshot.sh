#!/bin/bash
# usage: oneshot.sh set <id> "<extra Xen options>" | clear | show
# set: copy the stock first menu entry into /boot/grub2/custom.cfg with the
# extra options appended to the multiboot2 (Xen) line, and select it for the
# next boot only (grub2-reboot); the boot after that uses saved_entry again.
set -eu
cfg=/boot/grub2/grub.cfg
custom=/boot/grub2/custom.cfg
case $1 in
set)
    id=recheck-$2
    opts=$3
    [ -e "$custom" ] && { echo "custom.cfg exists, refusing"; exit 1; }
    awk -v id="$id" -v opts="$opts" '
        /^menuentry .Qubes, with Xen hypervisor. / && !done {
            inside = 1
            sub(/^menuentry .Qubes, with Xen hypervisor./, "menuentry '\''recheck one-shot: " opts "'\''")
            sub(/\$menuentry_id_option .[^ ]*. \{$/, "$menuentry_id_option '\''" id "'\'' {")
        }
        inside && /^\tmultiboot2\t/ { $0 = $0 " " opts }
        inside { print }
        inside && /^}$/ { inside = 0; done = 1 }
    ' "$cfg" > "$custom"
    grub2-script-check "$custom"
    grub2-reboot "$id"
    cat "$custom"
    grub2-editenv list
    ;;
clear)
    rm -f "$custom"
    grub2-editenv - unset next_entry
    grub2-editenv list
    ls -la /boot/grub2/
    ;;
show)
    grub2-editenv list
    [ -e "$custom" ] && cat "$custom" || echo "no custom.cfg"
    ;;
esac
