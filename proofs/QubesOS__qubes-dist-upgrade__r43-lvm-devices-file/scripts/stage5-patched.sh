# verbatim from qubes-dist-upgrade-4.2.5-1.1.u25ver (patched)
r42_lvm_filter='devices/global_filter=["a|^/dev/disk/by-id/dm-uuid-CRYPT-LUKS[12]-|","a|^/dev/nvme[0-9]+n[0-9]+(p[0-9]+)?$|","a|^/dev/sd[a-z]+[0-9]*$|","a|^/dev/md[0-9]+(p[0-9]+)?$|","r|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-qubes|","r|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-vm|","r|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-.*@crypt$|","a|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-trusted-crypt-|","a|^/dev/loop[0-9]+p[0-9]+$|","r|.*|"]'
import_lvm_devices() {
    local opts=()
    # keep a global_filter set in lvm.conf; otherwise apply the R4.2 default
    if ! lvmconfig --typeconfig current devices/global_filter >/dev/null 2>&1; then
        opts=(--config "$r42_lvm_filter")
    fi
    if [ -n "$(vgs --devicesfile "" "${opts[@]}")" ]; then
        vgimportdevices --all "${opts[@]}"
    else
        lvmdevices --refresh --update
    fi
}
import_lvm_devices
