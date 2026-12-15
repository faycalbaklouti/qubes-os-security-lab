#!/usr/bin/env python3
# Applies the EXP-U25 change to scripts/qubes-dist-upgrade-r4.3.sh in the current checkout.
import sys

path = "scripts/qubes-dist-upgrade-r4.3.sh"
s = open(path).read()

filt = ('devices/global_filter=["a|^/dev/disk/by-id/dm-uuid-CRYPT-LUKS[12]-|",'
        '"a|^/dev/nvme[0-9]+n[0-9]+(p[0-9]+)?$|","a|^/dev/sd[a-z]+[0-9]*$|",'
        '"a|^/dev/md[0-9]+(p[0-9]+)?$|","r|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-qubes|",'
        '"r|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-vm|","r|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-.*@crypt$|",'
        '"a|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-trusted-crypt-|","a|^/dev/loop[0-9]+p[0-9]+$|","r|.*|"]')

old1 = "boot_backup_path=/boot/qubes42upgrade-backup\n"
new1 = old1 + (
    "\n"
    "# Default global_filter of the R4.2 lvm2 package: it keeps lvm away from\n"
    "# devices that qubes can write, like loop-backed volumes and encrypted\n"
    "# volatile volumes. R4.3 relies on the devices file instead, so only devices\n"
    "# this filter accepts go into it (see import_lvm_devices).\n"
    "r42_lvm_filter='" + filt + "'\n")

old2 = "\nboot_backup() {\n"
new2 = (
    "\nimport_lvm_devices() {\n"
    "    local opts=()\n"
    "    # keep a global_filter the user set; otherwise apply the R4.2 default\n"
    "    if [ \"$(lvmconfig --typeconfig full devices/global_filter)\" = 'global_filter=[\"a|.*|\"]' ]; then\n"
    "        opts=(--config \"$r42_lvm_filter\")\n"
    "    fi\n"
    "    if [ -n \"$(vgs \"${opts[@]}\")\" ]; then\n"
    "        vgimportdevices --all \"${opts[@]}\"\n"
    "    else\n"
    "        lvmdevices --refresh --update\n"
    "    fi\n"
    "}\n" + old2)

old3 = ("                # Replace xscreensaver with xfce4-screensaver\n")
new3 = ("                echo \"---> (STAGE 3) Creating LVM devices cache\"\n"
        "                import_lvm_devices\n"
        "\n" + old3)

old4 = ("        echo \"---> (STAGE 5) Creating LVM devices cache\"\n"
        "        if [ -n \"$(vgs)\" ]; then\n"
        "            vgimportdevices --all\n"
        "        else\n"
        "            lvmdevices --refresh --update\n"
        "        fi\n")
new4 = ("        echo \"---> (STAGE 5) Creating LVM devices cache\"\n"
        "        import_lvm_devices\n")

for old, new in ((old1, new1), (old2, new2), (old3, new3), (old4, new4)):
    if s.count(old) != 1:
        sys.exit("anchor not unique or missing: " + old[:60])
    s = s.replace(old, new)
open(path, "w").write(s)
print("edited", path)
