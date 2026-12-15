# run by offline.sh with MNT (dom0 root) and BOOTMNT (/boot) mounted read-only-in-practice
F=usr/share/anaconda/addons/org_qubes_os_initial_setup/gui/spokes/qubes_os.py
echo "### rpm -q qubes-anaconda-addon (target rpmdb) and spoke file hash"
sudo podman run --rm -v $MNT:/target:ro registry.fedoraproject.org/fedora:41 rpm --root /target -q qubes-anaconda-addon qubes-mgmt-salt-dom0-virtual-machines initial-setup xen-hypervisor kernel 2>&1 | grep -v '^warning'
sudo sha256sum $MNT/$F
echo "### /etc/qubes/policy.d/50-config-input.policy"
sudo cat $MNT/etc/qubes/policy.d/50-config-input.policy
echo "### GRUB_CMDLINE_LINUX in /etc/default/grub"
sudo grep -E '^GRUB_CMDLINE_LINUX' $MNT/etc/default/grub
echo "### dom0 kernel lines in /boot/grub2/grub.cfg"
sudo grep -nE '^\s*module2\s+/vmlinuz' $BOOTMNT/grub2/grub.cfg | head -3
echo "### qubes.xml: sys-usb"
sudo python3 - "$MNT/var/lib/qubes/qubes.xml" <<'PY'
import sys, xml.etree.ElementTree as ET
t = ET.parse(sys.argv[1])
for d in t.getroot().iter("domain"):
    props = {p.get("name"): p.text for p in d.iter("property")}
    if props.get("name") in ("sys-usb", "sys-net", "sys-firewall"):
        feats = {f.get("name"): f.text for f in d.iter("feature")}
        devs = [(x.get("backend-domain"), x.get("id") or x.get("port_id")) for x in d.iter("device")]
        print(props.get("name"), d.get("class"), {k: props[k] for k in sorted(props) if k in ("template", "template_for_dispvms", "netvm", "autostart", "virt_mode", "memory", "maxmem", "provides_network")}, "devices:", devs)
PY
echo "### initial-setup / qubes addon log lines about USB and qubesctl"
for L in $MNT/var/log/initial-setup.log $MNT/var/log/anaconda/initial-setup.log; do sudo test -f $L && { echo "== $L"; sudo grep -nE 'usb-keyboard|usb_keyboard|keyboard|qubesctl|hide-usb|sys-usb' $L | head -40; }; done
sudo ls $MNT/var/log/ 2>/dev/null | tr '\n' ' '; echo
sudo ls -la $MNT/var/log/qubes/ 2>/dev/null | head -30
echo "### salt pillar / top enabled"
sudo ls $MNT/srv/salt/_tops/base/ 2>/dev/null
sudo ls $MNT/srv/pillar/_tops/base/ 2>/dev/null
echo "### pillar qvm.usb-keyboard (if enabled)"
sudo ls $MNT/srv/pillar/base/qvm/ 2>/dev/null | tr '\n' ' '; echo
sudo cat $MNT/srv/pillar/base/qvm/usb-keyboard.sls 2>/dev/null
echo "### initial-setup journal (qubes addon tasks: qubesctl calls)"
sudo journalctl -D $MNT/var/log/journal --no-pager -o short-iso -u initial-setup.service 2>/dev/null | grep -E 'qubesctl|usb|keyboard|Error|error' | head -40
echo "### journal: any process cmdline with qubesctl top.enable"
sudo journalctl -D $MNT/var/log/journal --no-pager -o short-iso 2>/dev/null | grep -E 'top\.enable|qvm\.usb-keyboard|hide-usb|hide_all_usb' | head -20
echo "### /var/log/salt"
sudo ls -la $MNT/var/log/salt/ 2>/dev/null
sudo grep -hE 'usb-keyboard|hide-usb|hide_all_usb|authorized_default|InputKeyboard' $MNT/var/log/salt/* 2>/dev/null | head -20
echo "### anaconda log dir"
sudo ls $MNT/var/log/anaconda/ 2>/dev/null | tr '\n' ' '; echo
echo "### full Qubes initial-setup addon journal (program runs and task names)"
sudo journalctl -D $MNT/var/log/journal --no-pager -o short-iso 2>/dev/null | grep -E 'QubesInitialSetup' | grep -E 'Running\.\.\.|Setting up state|Executing|ERROR|Error|Failed|allow_usb|usb' | cut -c1-300 | head -80
