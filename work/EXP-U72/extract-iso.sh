set -e
dnf -y -q install xorriso >/dev/null 2>&1
I=/w/iso/Qubes-R4.3.2-x86_64.iso
mkdir -p /w/iso/x
xorriso -osirrox on -indev $I -extract /images/pxeboot/xen.gz /w/iso/x/xen.gz -extract /images/pxeboot/vmlinuz /w/iso/x/vmlinuz -extract /images/pxeboot/initrd.img /w/iso/x/initrd.img >/dev/null 2>&1
chmod u+w /w/iso/x/*; gzip -dc /w/iso/x/xen.gz > /w/iso/x/xen
xorriso -indev $I -find /Packages -type f 2>/dev/null > /w/iso/x/packages.txt || true
wc -l /w/iso/x/packages.txt
grep -i -E "qubes-template|openssh-server|rpm-oxide|core-dom0-linux-4|admin-client-4|qubes-release-4" /w/iso/x/packages.txt | head -20
sha256sum /w/iso/x/xen.gz /w/iso/x/vmlinuz /w/iso/x/initrd.img
chown -R 1000:1000 /w/iso/x
