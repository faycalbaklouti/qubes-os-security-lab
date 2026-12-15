set -u
cat /etc/fedora-release
dnf -y -q install dracut systemd cryptsetup lvm2 plymouth kbd findutils cpio >/dev/null 2>&1; echo "dnf rc=$?"
rpm -q dracut
sed -n '/^check()/,/^}/p' /usr/lib/dracut/modules.d/01fips/module-setup.sh
ls /usr/lib/dracut/modules.d | grep -i fips
grep -lE '(inst_multiple|inst|dracut_install|inst_binary)[^#]*[ /]find( |$)' /usr/lib/dracut/modules.d/*/module-setup.sh
dracut --no-kernel --no-hostonly --force /tmp/i.img >/tmp/dracut.log 2>&1; echo "dracut rc=$?"
lsinitrd -m /tmp/i.img | sed -n '/dracut modules:/,/====/p' | tr '\n' ' ' | cut -c1-700; echo
echo "find in generic (no-hostonly) initramfs: $(lsinitrd /tmp/i.img | grep -cE 'bin/find$')"
