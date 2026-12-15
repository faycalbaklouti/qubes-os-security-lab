import sys
p = sys.argv[1]
s = open(p).read()
def rep(a, b):
    global s
    assert s.count(a) == 1, a
    s = s.replace(a, b)
a = "boot_backup_path=/boot/qubes42upgrade-backup\n"
rep(a, a + """
# Default global_filter of the R4.2 lvm2 package (the QSB-078 fix): it keeps
# LVM away from devices that qubes can write, like loop-backed volumes and
# encrypted volatile volumes. R4.3 relies on the devices file instead, so only
# devices this filter accepts go into it (see import_lvm_devices).
r42_lvm_filter='devices/global_filter=["a|^/dev/disk/by-id/dm-uuid-CRYPT-LUKS[12]-|","a|^/dev/nvme[0-9]+n[0-9]+(p[0-9]+)?$|","a|^/dev/sd[a-z]+[0-9]*$|","a|^/dev/md[0-9]+(p[0-9]+)?$|","r|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-qubes|","r|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-vm|","r|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-.*@crypt$|","a|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-trusted-crypt-|","a|^/dev/loop[0-9]+p[0-9]+$|","r|.*|"]'
""")
a = "\nboot_backup() {\n"
rep(a, """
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
""" + a)
a = "                # Replace xscreensaver with xfce4-screensaver\n"
rep(a, """                echo "---> (STAGE 3) Creating LVM devices cache"
                import_lvm_devices || echo "WARNING: failed, STAGE 5 will try again"

""" + a)
rep("""        if [ -n "$(vgs)" ]; then
            vgimportdevices --all
        else
            lvmdevices --refresh --update
        fi
""", """        import_lvm_devices
""")
open(p, "w").write(s)
