#!/bin/bash
# Inside the throwaway Fedora 41 VM (LUKS root, swtpm TPM 2.0, two USB sticks).
# $1 = stock | pr : which anti-evil-maid package to install.
set -u
V=$1
step() { printf '\n=== %s  [%s]\n' "$*" "$(date -u +%H:%M:%S)"; }
S1=$(readlink -f /dev/disk/by-id/usb-QEMU_QEMU_HARDDISK_STICK1-0:0)
S2=$(readlink -f /dev/disk/by-id/usb-QEMU_QEMU_HARDDISK_STICK2-0:0)

step "Xen hypervisor package, so AEM's /etc/grub.d/19_linux_xen_tboot finds a Xen image as on a Qubes dom0 (Xen is not booted)"
dnf -y -q install xen-hypervisor xxd 2>&1 | tail -2; ls /boot/xen*.gz; command -v xxd

step "kernel command line of a LUKS-root install kept in /etc/default/grub"
bash /root/fixcmdline.sh; grep CMDLINE /etc/default/grub

step "install package ($V)"
case $V in
    stock) PKG=/root/rpms/anti-evil-maid-4.2.1-1.fc41.noarch.rpm ;;
    pr) PKG=$(ls /root/rpms/built-pr/anti-evil-maid-4.2.1-1.pr.fc41.noarch.rpm) ;;
esac
sha256sum "$PKG"
dnf -y -q install "$PKG" /root/rpms/tpm-extra-4.2.1-1.fc41.x86_64.rpm \
    /root/rpms/trousers-changer-4.2.2-1.fc41.noarch.rpm /root/rpms/scrypt-1.3.3-1.fc41.x86_64.rpm 2>&1 | tail -3
rpm -q anti-evil-maid tpm-extra trousers-changer tpm2-tools dracut grub2-tools kernel
grep -n 'validlabel' /usr/sbin/anti-evil-maid-install /usr/sbin/anti-evil-maid-lib || echo "no validlabel (stock)"
lsinitrd -f usr/sbin/anti-evil-maid-unseal /boot/initramfs-"$(uname -r)".img | grep -n 'label' || true

step "stand-in for the DRTM PCRs: seal to PCR 0 and 13 instead of 13, 17, 18, 19"
sed -i 's/^SEAL=.*/SEAL="--pcr 0 --pcr 13"/' /etc/anti-evil-maid.conf
grep ^SEAL /etc/anti-evil-maid.conf

step "anti-evil-maid-tpm-setup -z"
anti-evil-maid-tpm-setup -z </dev/null; echo "rc=$?"

step "prepare: dom0-like /var/lib/qubes, two USB sticks"
mkdir -p /var/lib/qubes; echo '<qubes/>' > /var/lib/qubes/qubes.xml
for d in "$S1" "$S2"; do wipefs -q -a "$d"; echo ',,L' | sfdisk -q "$d"; done
udevadm settle
mkfs.ext4 -q -F -L '../qubes' "${S1}1"
mkfs.ext4 -q -F "${S2}1"
udevadm settle
lsblk -o NAME,SIZE,RM,TRAN,LABEL,UUID "$S1" "$S2"

step "anti-evil-maid-install -F ${S1}1   (stick's current label: ../qubes)"
anti-evil-maid-install -F "${S1}1" </dev/null; echo "rc=$?"
echo "--- /var/lib/qubes:"; ls -la /var/lib/qubes 2>&1
echo "--- /var/lib/anti-evil-maid/aem:"; ls -la /var/lib/anti-evil-maid/aem 2>&1
udevadm settle; echo "stick label now: $(lsblk -dnr -o LABEL "${S1}1")"

step "anti-evil-maid-install -F -s 'a/b' ${S2}1   (suffix outside the installer's alphabet: must print usage)"
anti-evil-maid-install -F -s 'a/b' "${S2}1" </dev/null 2>&1 | tail -3; echo "rc=${PIPESTATUS[0]}"

step "anti-evil-maid-install -F -s .b ${S2}1   (second stick, valid suffix)"
anti-evil-maid-install -F -s .b "${S2}1" </dev/null; echo "rc=$?"
for f in /var/lib/anti-evil-maid/aem*/tpm-freshness-slot; do echo "$f: $(cat "$f")"; done

step "anti-evil-maid-install -F -s .c ${S2}1   (relabel a valid AEM stick: secrets must move from aem.b to aem.c)"
mkdir -p /var/lib/anti-evil-maid/aem.b && echo marker > /var/lib/anti-evil-maid/aem.b/relabel-marker
anti-evil-maid-install -F -s .c "${S2}1" </dev/null 2>&1 | grep -E 'renamed|rc=|Assigned'; echo "rc=${PIPESTATUS[0]}"
ls -d /var/lib/anti-evil-maid/aem*; cat /var/lib/anti-evil-maid/aem.c/relabel-marker 2>&1

step "secret for the first stick, and boot with aem.uuid of the first stick"
echo "e2e-secret-$V-$(date +%s)" > /var/lib/anti-evil-maid/aem/secret.txt
U=$(lsblk -dnr -o UUID "${S1}1")
grubby --update-kernel=ALL --args="aem.uuid=$U"
grubby --info=ALL | grep ^args
echo "STICK1_UUID=$U"
