The graphical initial setup ignores your choice when you untick "Automatically accept USB keyboard". On the installed system, dom0 still accepts keyboard input from sys-usb without a prompt, as if the box had stayed ticked.

Security grounds: a compromised sys-usb controls that keyboard input, so it could type commands into dom0 as if it were the user. The bug affects users who keep sys-usb and untick the keyboard box. Setup selects sys-usb by default unless Qubes OS runs from a USB disk. The keyboard box starts ticked when setup detects a USB keyboard, so unticking it is a non-default choice. Its [label](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/gui/spokes/qubes_os.py#L543) discourages leaving it ticked when a non-USB keyboard is available. On a fresh Qubes OS 4.3.2 install with the box unticked, dom0 accepted a keyboard connection from sys-usb. I didn't test typing from sys-usb into a dom0 window.

When the user leaves the Qubes OS screen, `apply()` saves every check box except the keyboard box. So the setup service keeps the detected default: on if setup found a USB keyboard, off otherwise. `apply()` now saves the keyboard box the same way as the USB mouse box above it.

While the sys-usb box is unticked, the keyboard box is greyed out, and `get_selected()` reads a greyed-out box as unticked. So setup now saves the keyboard box as off in that state, as it already does for the mouse box. If you untick the sys-usb box, leave the screen and tick it again, you will have to tick the keyboard box again.

I tested it on a fresh Qubes OS 4.3.2 install from the signed ISO, in a KVM virtual machine with an emulated USB keyboard. Before the first boot, I kept qubes-anaconda-addon-4.3.4-1 from the ISO on one copy of the installed disk and installed an RPM built from `main` plus this commit on the others. "Use a qube to hold all USB controllers" stayed ticked in every run.

With the fix and the box unticked, the keyboard policy was `deny` instead of `allow`, and after a reboot dom0 refused the keyboard from sys-usb. With the box left ticked, the fixed install still got `allow`, and dom0 accepted the keyboard. In all three runs sys-usb started with the USB controller, and dom0 reached the login screen.

Updating the addon doesn't fix systems already installed with the box unticked, because initial setup doesn't run again. Logs, scripts, package hashes and screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/README.md

<details><summary>Commands used in all three runs</summary>

After the first boot, [scripts/offline.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/scripts/offline.sh) opened the dom0 disk on the test host, mounted its root at `$MNT` and ran [scripts/inspect.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/scripts/inspect.sh), whose commands only read files:

```sh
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
```

After a reboot, [scripts/live-check3.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/scripts/live-check3.sh) ran as root in dom0:

```sh
echo "## boot_id: $(cat /proc/sys/kernel/random/boot_id)  date: $(date -u +%FT%TZ)"
echo "## /proc/cmdline"; cat /proc/cmdline
echo "## policy"; grep InputKeyboard /etc/qubes/policy.d/50-config-input.policy
echo "## qvm-ls"; qvm-ls --fields NAME,STATE,CLASS 2>&1 | grep -E 'NAME|sys-'
echo "## lsusb in sys-usb"; timeout 120 qvm-run -p --no-gui sys-usb 'lsusb' 2>&1
echo "## input sender units in sys-usb"; timeout 60 qvm-run -p --no-gui sys-usb 'systemctl --no-pager --all list-units "qubes-input-sender*"' 2>&1 | grep -E 'qubes-input|UNIT'
echo "## dom0 journal: qrexec decisions for qubes.Input*"
journalctl -b --no-pager -o short-iso | grep -E 'qubes\.Input(Keyboard|Mouse|Tablet)' | tail -10
echo "## dom0 input-proxy receiver processes"; pgrep -af 'qubes-input-proxy-receiver' | cut -c1-160
```

</details>

<details><summary>Before: stock 4.3.4-1 from the ISO, box unticked</summary>

This first boot had no emulated IOMMU, so setup's later "Setup networking" step failed. That step comes after the one that writes the policy, and the reboot check below ran with an IOMMU.

Complete output of inspect.sh after the first boot ([logs/30-stock-after-firstboot.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/logs/30-stock-after-firstboot.txt)). The only change is the mount point, shown as `$MNT`:

```
### rpm -q qubes-anaconda-addon (target rpmdb) and spoke file hash
qubes-anaconda-addon-4.3.4-1.fc41.noarch
qubes-mgmt-salt-dom0-virtual-machines-4.3.18-1.fc41.noarch
initial-setup-0.3.101-9.fc41.x86_64
xen-hypervisor-4.19.5-2.fc41.x86_64
kernel-6.18.51-1.qubes.fc41.x86_64
7935a4e0b7a2a9c33d3e30ea0ea1c904922d1a15718b7569510fcfecbbaa4afd  $MNT/usr/share/anaconda/addons/org_qubes_os_initial_setup/gui/spokes/qubes_os.py
### /etc/qubes/policy.d/50-config-input.policy
qubes.InputMouse * sys-usb dom0 ask default_target=dom0
qubes.InputKeyboard * sys-usb dom0 allow
# not configurable by this state
qubes.InputTablet * sys-usb dom0 deny
### GRUB_CMDLINE_LINUX in /etc/default/grub
GRUB_CMDLINE_LINUX="rd.luks.uuid=luks-39cd6d86-b022-489b-8ecf-f7a41004d452 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles rhgb quiet"
GRUB_CMDLINE_LINUX="$GRUB_CMDLINE_LINUX usbcore.authorized_default=0"
### dom0 kernel lines in /boot/grub2/grub.cfg
172:	module2	/vmlinuz-6.18.51-1.qubes.fc41.x86_64 placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-39cd6d86-b022-489b-8ecf-f7a41004d452 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles rhgb quiet usbcore.authorized_default=0 
197:			module2	/vmlinuz-6.18.51-1.qubes.fc41.x86_64 placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-39cd6d86-b022-489b-8ecf-f7a41004d452 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles rhgb quiet usbcore.authorized_default=0 
### qubes.xml: sys-usb
sys-firewall DispVM {'autostart': 'True', 'memory': '500', 'netvm': 'sys-net', 'provides_network': 'True', 'template': 'default-dvm'} devices: []
sys-net AppVM {'autostart': 'True', 'maxmem': '0', 'memory': '400', 'netvm': None, 'provides_network': 'True', 'template': 'fedora-44-xfce', 'virt_mode': 'hvm'} devices: [('dom0', '00_03.0')]
sys-usb DispVM {'autostart': 'True', 'maxmem': '0', 'memory': '300', 'netvm': None, 'provides_network': 'True', 'template': 'default-dvm', 'virt_mode': 'hvm'} devices: [('dom0', '00_04.0')]
### initial-setup / qubes addon log lines about USB and qubesctl
README Xorg.0.log anaconda audit blivet-gui boot.log btmp journal lastlog libvirt lightdm maillog messages private qubes salt samba secure spooler usbguard wtmp xen 
total 16
drwxrws---  2 root   systemd-journal 4096 Dec 12 16:08 .
drwxr-xr-x 14 root   root            4096 Dec 12 16:39 ..
-rw-rw----  1 ubuntu systemd-journal  232 Dec 12 16:09 qrexec.fedora-44-xfce.log
-rw-rw-r--  1 ubuntu systemd-journal   13 Dec 12 16:09 qubesdb.fedora-44-xfce.log
### salt pillar / top enabled
qvm.disposable-sys-firewall.top
qvm.disposable-sys-usb.top
qvm.usb-keyboard.top
### pillar qvm.usb-keyboard (if enabled)
disposable-preload.sls disposable-preload.top disposable-sys-firewall.sls disposable-sys-firewall.top disposable-sys-net.sls disposable-sys-net.top disposable-sys-usb.sls disposable-sys-usb.top init.sls init.top sys-gui-as-audiovm.sls sys-gui-as-audiovm.top sys-gui-gpu.sls sys-gui-gpu.top sys-gui-vnc.sls sys-gui-vnc.top sys-gui.sls sys-gui.top sys-net-as-usbvm.sls sys-net-as-usbvm.top sys-usb-allow-mouse.sls sys-usb-allow-mouse.top usb-keyboard.sls usb-keyboard.top whonix-testing.sls whonix-testing.top 
qvm:
  sys-usb:
    keyboard-action: allow
### initial-setup journal (qubes addon tasks: qubesctl calls)
### journal: any process cmdline with qubesctl top.enable
2026-12-12T14:23:27+00:00 localhost dracut-cmdline[258]: Warning: USB in dom0 is not restricted. Consider rd.qubes.hide_all_usb or usbcore.authorized_default=0.
2026-12-12T16:11:20+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.enable qvm.sys-net
2026-12-12T16:11:48+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.enable qvm.sys-firewall
2026-12-12T16:12:11+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.enable qvm.default-dispvm
2026-12-12T16:12:36+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.enable qvm.disposable-sys-firewall pillar=True
2026-12-12T16:13:30+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.enable qvm.disposable-sys-usb pillar=True
2026-12-12T16:14:36+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.enable qvm.sys-usb
2026-12-12T16:15:32+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.enable qvm.usb-keyboard pillar=True
2026-12-12T16:39:41+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: Setting up state: pillar.qvm.usb-keyboard
### /var/log/salt
total 12
drwxr-xr-x  2 root root 4096 Dec 12 16:10 .
drwxr-xr-x 14 root root 4096 Dec 12 16:39 ..
-rw-r--r--  1 root root    0 Apr 11  2026 master
-rw-r-----  1 root root  664 Dec 12 16:11 minion
-rw-r--r--  1 root root    0 Apr 11  2026 minion.install
### anaconda log dir
X.log anaconda.log dbus.log dnf.librepo.log hawkey.log journal.log ks-script-i1wtuw_m.log ks-script-nakb2iyy.log ks-script-qhrz51c4.log ks-script-ycm33uye.log lorax-packages.log lvm.log packaging.log program.log storage.log syslog 
### full Qubes initial-setup addon journal (program runs and task names)
2026-12-12T14:42:22+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... /usr/bin/qubes-prefs default-kernel 6.18.51-1.fc41
2026-12-12T14:42:27+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... /usr/sbin/lvcreate -l 90%FREE --thinpool vm-pool qubes_dom0
2026-12-12T14:42:38+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qvm-pool info vm-pool
2026-12-12T14:42:40+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... /usr/bin/qvm-pool --add vm-pool lvm_thin -o volume_group=qubes_dom0,thin_pool=vm-pool,revisions_to_keep=2
2026-12-12T14:42:46+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... /usr/bin/qubes-prefs default-pool vm-pool
2026-12-12T14:42:47+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... /usr/bin/qvm-template install --nogpgcheck /var/lib/qubes/template-packages/qubes-template-fedora-44-xfce-4.3.0-202609140233.noarch.rpm
2026-12-12T16:09:49+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... systemctl disable rdisc.service
2026-12-12T16:09:51+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... systemctl stop rdisc.service
2026-12-12T16:09:53+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... systemctl disable kdump.service
2026-12-12T16:09:53+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... systemctl stop kdump.service
2026-12-12T16:09:54+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... systemctl disable libvirt-guests.service
2026-12-12T16:10:06+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... systemctl stop libvirt-guests.service
2026-12-12T16:10:07+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... systemctl disable salt-minion.service
2026-12-12T16:10:13+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... systemctl stop salt-minion.service
2026-12-12T16:10:14+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... /usr/bin/qubes-prefs default-template fedora-44-xfce
2026-12-12T16:10:15+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:anaconda.modules.common.task.task:Executing qubes configuration
2026-12-12T16:10:15+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl saltutil.clear_cache
2026-12-12T16:10:58+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl saltutil.sync_all
2026-12-12T16:11:20+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.enable qvm.sys-net
2026-12-12T16:11:48+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.enable qvm.sys-firewall
2026-12-12T16:12:11+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.enable qvm.default-dispvm
2026-12-12T16:12:36+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.enable qvm.disposable-sys-firewall pillar=True
2026-12-12T16:13:30+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.enable qvm.disposable-sys-usb pillar=True
2026-12-12T16:14:36+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.enable qvm.sys-usb
2026-12-12T16:15:32+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.enable qvm.usb-keyboard pillar=True
2026-12-12T16:16:32+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl --all state.highstate
2026-12-12T16:31:04+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.disable qvm.sys-net
2026-12-12T16:31:17+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.disable qvm.sys-firewall
2026-12-12T16:31:27+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.disable qvm.default-dispvm
2026-12-12T16:31:38+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.disable qvm.sys-usb
2026-12-12T16:31:53+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... /usr/bin/qvm-prefs sys-firewall netvm sys-net
2026-12-12T16:31:53+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... /usr/bin/qubes-prefs default-netvm sys-firewall
2026-12-12T16:31:54+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... /usr/bin/qubes-prefs updatevm sys-firewall
2026-12-12T16:31:55+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... /usr/bin/qubes-prefs clockvm sys-net
2026-12-12T16:31:55+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... /usr/bin/qvm-start sys-firewall
2026-12-12T16:32:03+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: ERROR:org_qubes_os_initial_setup.service.tasks:['/usr/bin/qvm-start', 'sys-firewall'] failed:
2026-12-12T16:32:03+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: stderr: "Error: Failed to start an HVM qube with PCI devices assigned - hardware does not support IOMMU/VT-d/AMD-Vi
2026-12-12T16:32:03+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:anaconda.core.threads:Thread Failed: AnaTaskThread-ConfigureNetworkTask-1 (135102276802240)
2026-12-12T16:32:03+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: ERROR:anaconda.modules.common.task.task:Thread AnaTaskThread-ConfigureNetworkTask-1 has failed: Traceback (most recent call last):
2026-12-12T16:32:03+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: stderr: "Error: Failed to start an HVM qube with PCI devices assigned - hardware does not support IOMMU/VT-d/AMD-Vi
2026-12-12T16:32:03+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: stderr: "Error: Failed to start an HVM qube with PCI devices assigned - hardware does not support IOMMU/VT-d/AMD-Vi
2026-12-12T16:39:41+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: Setting up state: qvm.sys-net
2026-12-12T16:39:41+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: Setting up state: qvm.sys-firewall
2026-12-12T16:39:41+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: Setting up state: qvm.default-dispvm
2026-12-12T16:39:41+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: Setting up state: pillar.qvm.disposable-sys-firewall
2026-12-12T16:39:41+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: Setting up state: pillar.qvm.disposable-sys-usb
2026-12-12T16:39:41+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: Setting up state: qvm.sys-usb
2026-12-12T16:39:41+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: Setting up state: pillar.qvm.usb-keyboard
```

In the first reboot, sys-usb stalled for 13 minutes early in its kernel boot ([logs/41-stock-after-reboot-sysusb.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/logs/41-stock-after-reboot-sysusb.txt)), so this check is from the second reboot. Complete output of live-check3.sh ([logs/44-stock-reboot2-sysusb-input.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/logs/44-stock-reboot2-sysusb-input.txt)):

```
## boot_id: 86a0a8e1-4d1c-442f-aba5-9234fb552cde  date: 2026-12-12T19:28:37Z
## /proc/cmdline
placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-39cd6d86-b022-489b-8ecf-f7a41004d452 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles rhgb quiet usbcore.authorized_default=0
## policy
qubes.InputKeyboard * sys-usb dom0 allow
## qvm-ls
NAME              STATE    CLASS
sys-firewall      Halted   DispVM
sys-net           Running  AppVM
sys-usb           Running  DispVM
## lsusb in sys-usb
## input sender units in sys-usb
## dom0 journal: qrexec decisions for qubes.Input*
2026-12-12T19:24:55+00:00 dom0 qrexec-policy-daemon[8492]: qrexec: qubes.InputTablet+usb-0000_00_06.0-2+3-627-1-1+28754-0000_00_04.0-2: sys-usb -> dom0: denied: denied by policy /etc/qubes/policy.d/50-config-input.policy:4
2026-12-12T19:24:55+00:00 dom0 qrexec-policy-daemon[8492]: qrexec: qubes.InputKeyboard+usb-0000_00_06.0-1+3-627-1-111+68284-0000_00_04.0-1: sys-usb -> dom0: allowed to dom0
## dom0 input-proxy receiver processes
```

</details>

<details><summary>After: patched, box unticked</summary>

This first boot had no emulated IOMMU, so setup's later "Setup networking" step failed. That step comes after the one that writes the policy, and the reboot check below ran with an IOMMU.

Complete output of inspect.sh after the first boot ([logs/31-patched-unticked-after-firstboot.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/logs/31-patched-unticked-after-firstboot.txt)). The only change is the mount point, shown as `$MNT`:

```
### rpm -q qubes-anaconda-addon (target rpmdb) and spoke file hash
qubes-anaconda-addon-4.3.4-1.1.usbkbd.fc41.noarch
qubes-mgmt-salt-dom0-virtual-machines-4.3.18-1.fc41.noarch
initial-setup-0.3.101-9.fc41.x86_64
xen-hypervisor-4.19.5-2.fc41.x86_64
kernel-6.18.51-1.qubes.fc41.x86_64
b47816b7a87e1bd7aeee0c43a06ea3c26a5d11c281f96fe2e9d8883bc9a7e12b  $MNT/usr/share/anaconda/addons/org_qubes_os_initial_setup/gui/spokes/qubes_os.py
### /etc/qubes/policy.d/50-config-input.policy
qubes.InputMouse * sys-usb dom0 ask default_target=dom0
qubes.InputKeyboard * sys-usb dom0 deny
# not configurable by this state
qubes.InputTablet * sys-usb dom0 deny
### GRUB_CMDLINE_LINUX in /etc/default/grub
GRUB_CMDLINE_LINUX="rd.luks.uuid=luks-39cd6d86-b022-489b-8ecf-f7a41004d452 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles rhgb quiet"
GRUB_CMDLINE_LINUX="$GRUB_CMDLINE_LINUX rd.qubes.hide_all_usb"
### dom0 kernel lines in /boot/grub2/grub.cfg
172:	module2	/vmlinuz-6.18.51-1.qubes.fc41.x86_64 placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-39cd6d86-b022-489b-8ecf-f7a41004d452 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles rhgb quiet rd.qubes.hide_all_usb 
197:			module2	/vmlinuz-6.18.51-1.qubes.fc41.x86_64 placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-39cd6d86-b022-489b-8ecf-f7a41004d452 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles rhgb quiet rd.qubes.hide_all_usb 
### qubes.xml: sys-usb
sys-firewall DispVM {'autostart': 'True', 'memory': '500', 'netvm': 'sys-net', 'provides_network': 'True', 'template': 'default-dvm'} devices: []
sys-net AppVM {'autostart': 'True', 'maxmem': '0', 'memory': '400', 'netvm': None, 'provides_network': 'True', 'template': 'fedora-44-xfce', 'virt_mode': 'hvm'} devices: [('dom0', '00_03.0')]
sys-usb DispVM {'autostart': 'True', 'maxmem': '0', 'memory': '300', 'netvm': None, 'provides_network': 'True', 'template': 'default-dvm', 'virt_mode': 'hvm'} devices: [('dom0', '00_04.0')]
### initial-setup / qubes addon log lines about USB and qubesctl
README Xorg.0.log anaconda audit blivet-gui boot.log btmp journal lastlog libvirt lightdm maillog messages private qubes salt samba secure spooler usbguard wtmp xen 
total 16
drwxrws---  2 root   systemd-journal 4096 Dec 12 17:44 .
drwxr-xr-x 14 root   root            4096 Dec 12 18:13 ..
-rw-rw----  1 ubuntu systemd-journal  232 Dec 12 17:45 qrexec.fedora-44-xfce.log
-rw-rw-r--  1 ubuntu systemd-journal   13 Dec 12 17:46 qubesdb.fedora-44-xfce.log
### salt pillar / top enabled
qvm.disposable-sys-firewall.top
qvm.disposable-sys-usb.top
### pillar qvm.usb-keyboard (if enabled)
disposable-preload.sls disposable-preload.top disposable-sys-firewall.sls disposable-sys-firewall.top disposable-sys-net.sls disposable-sys-net.top disposable-sys-usb.sls disposable-sys-usb.top init.sls init.top sys-gui-as-audiovm.sls sys-gui-as-audiovm.top sys-gui-gpu.sls sys-gui-gpu.top sys-gui-vnc.sls sys-gui-vnc.top sys-gui.sls sys-gui.top sys-net-as-usbvm.sls sys-net-as-usbvm.top sys-usb-allow-mouse.sls sys-usb-allow-mouse.top usb-keyboard.sls usb-keyboard.top whonix-testing.sls whonix-testing.top 
qvm:
  sys-usb:
    keyboard-action: allow
### initial-setup journal (qubes addon tasks: qubesctl calls)
### journal: any process cmdline with qubesctl top.enable
2026-12-12T16:44:29+00:00 localhost dracut-cmdline[256]: Warning: USB in dom0 is not restricted. Consider rd.qubes.hide_all_usb or usbcore.authorized_default=0.
2026-12-12T17:47:40+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... qubesctl top.enable qvm.sys-net
2026-12-12T17:48:01+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... qubesctl top.enable qvm.sys-firewall
2026-12-12T17:48:22+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... qubesctl top.enable qvm.default-dispvm
2026-12-12T17:48:50+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... qubesctl top.enable qvm.disposable-sys-firewall pillar=True
2026-12-12T17:49:12+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... qubesctl top.enable qvm.disposable-sys-usb pillar=True
2026-12-12T17:49:32+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... qubesctl top.enable qvm.sys-usb
### /var/log/salt
total 12
drwxr-xr-x  2 root root 4096 Dec 12 17:47 .
drwxr-xr-x 14 root root 4096 Dec 12 18:13 ..
-rw-r--r--  1 root root    0 Apr 11  2026 master
-rw-r-----  1 root root  664 Dec 12 17:47 minion
-rw-r--r--  1 root root    0 Apr 11  2026 minion.install
### anaconda log dir
X.log anaconda.log dbus.log dnf.librepo.log hawkey.log journal.log ks-script-i1wtuw_m.log ks-script-nakb2iyy.log ks-script-qhrz51c4.log ks-script-ycm33uye.log lorax-packages.log lvm.log packaging.log program.log storage.log syslog 
### full Qubes initial-setup addon journal (program runs and task names)
2026-12-12T16:51:43+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... /usr/bin/qubes-prefs default-kernel 6.18.51-1.fc41
2026-12-12T16:51:44+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... /usr/sbin/lvcreate -l 90%FREE --thinpool vm-pool qubes_dom0
2026-12-12T16:51:47+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... qvm-pool info vm-pool
2026-12-12T16:51:48+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... /usr/bin/qvm-pool --add vm-pool lvm_thin -o volume_group=qubes_dom0,thin_pool=vm-pool,revisions_to_keep=2
2026-12-12T16:51:50+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... /usr/bin/qubes-prefs default-pool vm-pool
2026-12-12T16:51:51+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... /usr/bin/qvm-template install --nogpgcheck /var/lib/qubes/template-packages/qubes-template-fedora-44-xfce-4.3.0-202609140233.noarch.rpm
2026-12-12T17:46:30+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... systemctl disable rdisc.service
2026-12-12T17:46:31+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... systemctl stop rdisc.service
2026-12-12T17:46:32+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... systemctl disable kdump.service
2026-12-12T17:46:33+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... systemctl stop kdump.service
2026-12-12T17:46:33+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... systemctl disable libvirt-guests.service
2026-12-12T17:46:43+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... systemctl stop libvirt-guests.service
2026-12-12T17:46:43+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... systemctl disable salt-minion.service
2026-12-12T17:46:48+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... systemctl stop salt-minion.service
2026-12-12T17:46:49+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... /usr/bin/qubes-prefs default-template fedora-44-xfce
2026-12-12T17:46:50+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:anaconda.modules.common.task.task:Executing qubes configuration
2026-12-12T17:46:50+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... qubesctl saltutil.clear_cache
2026-12-12T17:47:22+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... qubesctl saltutil.sync_all
2026-12-12T17:47:40+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... qubesctl top.enable qvm.sys-net
2026-12-12T17:48:01+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... qubesctl top.enable qvm.sys-firewall
2026-12-12T17:48:22+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... qubesctl top.enable qvm.default-dispvm
2026-12-12T17:48:50+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... qubesctl top.enable qvm.disposable-sys-firewall pillar=True
2026-12-12T17:49:12+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... qubesctl top.enable qvm.disposable-sys-usb pillar=True
2026-12-12T17:49:32+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... qubesctl top.enable qvm.sys-usb
2026-12-12T17:49:51+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... qubesctl --all state.highstate
2026-12-12T17:52:31+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... qubesctl top.disable qvm.sys-net
2026-12-12T17:52:52+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... qubesctl top.disable qvm.sys-firewall
2026-12-12T17:53:11+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... qubesctl top.disable qvm.default-dispvm
2026-12-12T17:53:26+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... qubesctl top.disable qvm.sys-usb
2026-12-12T17:53:49+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... /usr/bin/qvm-prefs sys-firewall netvm sys-net
2026-12-12T17:53:50+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... /usr/bin/qubes-prefs default-netvm sys-firewall
2026-12-12T17:53:51+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... /usr/bin/qubes-prefs updatevm sys-firewall
2026-12-12T17:53:52+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... /usr/bin/qubes-prefs clockvm sys-net
2026-12-12T17:53:52+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... /usr/bin/qvm-start sys-firewall
2026-12-12T17:54:09+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: ERROR:org_qubes_os_initial_setup.service.tasks:['/usr/bin/qvm-start', 'sys-firewall'] failed:
2026-12-12T17:54:09+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: stderr: "Error: Failed to start an HVM qube with PCI devices assigned - hardware does not support IOMMU/VT-d/AMD-Vi
2026-12-12T17:54:09+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:anaconda.core.threads:Thread Failed: AnaTaskThread-ConfigureNetworkTask-1 (140707289364160)
2026-12-12T17:54:09+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: ERROR:anaconda.modules.common.task.task:Thread AnaTaskThread-ConfigureNetworkTask-1 has failed: Traceback (most recent call last):
2026-12-12T17:54:09+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: stderr: "Error: Failed to start an HVM qube with PCI devices assigned - hardware does not support IOMMU/VT-d/AMD-Vi
2026-12-12T17:54:09+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: stderr: "Error: Failed to start an HVM qube with PCI devices assigned - hardware does not support IOMMU/VT-d/AMD-Vi
2026-12-12T18:13:54+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: Setting up state: qvm.sys-net
2026-12-12T18:13:54+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: Setting up state: qvm.sys-firewall
2026-12-12T18:13:54+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: Setting up state: qvm.default-dispvm
2026-12-12T18:13:54+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: Setting up state: pillar.qvm.disposable-sys-firewall
2026-12-12T18:13:54+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: Setting up state: pillar.qvm.disposable-sys-usb
2026-12-12T18:13:54+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: Setting up state: qvm.sys-usb
```

This check is from the second reboot. With the fix, the USB keyboard can't type the disk passphrase, so it was detached for the passphrase and attached again before sys-usb started, as the proof README describes. Complete [logs/45-patched-unticked-reboot2-sysusb-input.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/logs/45-patched-unticked-reboot2-sysusb-input.txt): the lines before `## boot_id` show sys-usb running and its console at the login prompt, and the rest is the output of live-check3.sh.

```
sys-usb                                      1   284     2     -b----     438.8
sys-usb-dm                                   2   144     1     -b----      17.0
[2026-12-12 19:44:00] sys-usb login: 
## boot_id: be281607-8c67-4f5b-8dce-97323e661279  date: 2026-12-12T19:48:21Z
## /proc/cmdline
placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-39cd6d86-b022-489b-8ecf-f7a41004d452 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles rhgb quiet rd.qubes.hide_all_usb
## policy
qubes.InputKeyboard * sys-usb dom0 deny
## qvm-ls
NAME              STATE    CLASS
sys-firewall      Halted   DispVM
sys-net           Running  AppVM
sys-usb           Running  DispVM
## lsusb in sys-usb
## input sender units in sys-usb
## dom0 journal: qrexec decisions for qubes.Input*
2026-12-12T19:43:46+00:00 dom0 qrexec-policy-daemon[6333]: qrexec: qubes.InputKeyboard+usb-0000_00_06.0-3+3-627-1-111+68284-0000_00_04.0-3: sys-usb -> dom0: denied: denied by policy /etc/qubes/policy.d/50-config-input.policy:2
2026-12-12T19:43:47+00:00 dom0 qrexec-policy-daemon[6333]: qrexec: qubes.InputTablet+usb-0000_00_06.0-2+3-627-1-1+28754-0000_00_04.0-2: sys-usb -> dom0: denied: denied by policy /etc/qubes/policy.d/50-config-input.policy:4
## dom0 input-proxy receiver processes
```

</details>

<details><summary>Regression: patched, box left ticked</summary>

This first boot had no emulated IOMMU, so setup's later "Setup networking" step failed. That step comes after the one that writes the policy, and the reboot check below ran with an IOMMU.

Complete output of inspect.sh after the first boot ([logs/32-patched-ticked-after-firstboot.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/logs/32-patched-ticked-after-firstboot.txt)). The only change is the mount point, shown as `$MNT`:

```
### rpm -q qubes-anaconda-addon (target rpmdb) and spoke file hash
qubes-anaconda-addon-4.3.4-1.1.usbkbd.fc41.noarch
qubes-mgmt-salt-dom0-virtual-machines-4.3.18-1.fc41.noarch
initial-setup-0.3.101-9.fc41.x86_64
xen-hypervisor-4.19.5-2.fc41.x86_64
kernel-6.18.51-1.qubes.fc41.x86_64
b47816b7a87e1bd7aeee0c43a06ea3c26a5d11c281f96fe2e9d8883bc9a7e12b  $MNT/usr/share/anaconda/addons/org_qubes_os_initial_setup/gui/spokes/qubes_os.py
### /etc/qubes/policy.d/50-config-input.policy
qubes.InputMouse * sys-usb dom0 ask default_target=dom0
qubes.InputKeyboard * sys-usb dom0 allow
# not configurable by this state
qubes.InputTablet * sys-usb dom0 deny
### GRUB_CMDLINE_LINUX in /etc/default/grub
GRUB_CMDLINE_LINUX="rd.luks.uuid=luks-39cd6d86-b022-489b-8ecf-f7a41004d452 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles rhgb quiet"
GRUB_CMDLINE_LINUX="$GRUB_CMDLINE_LINUX usbcore.authorized_default=0"
### dom0 kernel lines in /boot/grub2/grub.cfg
172:	module2	/vmlinuz-6.18.51-1.qubes.fc41.x86_64 placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-39cd6d86-b022-489b-8ecf-f7a41004d452 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles rhgb quiet usbcore.authorized_default=0 
197:			module2	/vmlinuz-6.18.51-1.qubes.fc41.x86_64 placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-39cd6d86-b022-489b-8ecf-f7a41004d452 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles rhgb quiet usbcore.authorized_default=0 
### qubes.xml: sys-usb
sys-firewall DispVM {'autostart': 'True', 'memory': '500', 'netvm': 'sys-net', 'provides_network': 'True', 'template': 'default-dvm'} devices: []
sys-net AppVM {'autostart': 'True', 'maxmem': '0', 'memory': '400', 'netvm': None, 'provides_network': 'True', 'template': 'fedora-44-xfce', 'virt_mode': 'hvm'} devices: [('dom0', '00_03.0')]
sys-usb DispVM {'autostart': 'True', 'maxmem': '0', 'memory': '300', 'netvm': None, 'provides_network': 'True', 'template': 'default-dvm', 'virt_mode': 'hvm'} devices: [('dom0', '00_04.0')]
### initial-setup / qubes addon log lines about USB and qubesctl
README Xorg.0.log anaconda audit blivet-gui boot.log btmp journal lastlog libvirt lightdm maillog messages private qubes salt samba secure spooler usbguard wtmp xen 
total 16
drwxrws---  2 root   systemd-journal 4096 Dec 12 20:01 .
drwxr-xr-x 14 root   root            4096 Dec 12 20:11 ..
-rw-rw----  1 ubuntu systemd-journal  232 Dec 12 20:02 qrexec.fedora-44-xfce.log
-rw-rw-r--  1 ubuntu systemd-journal   39 Dec 12 20:03 qubesdb.fedora-44-xfce.log
### salt pillar / top enabled
qvm.disposable-sys-firewall.top
qvm.disposable-sys-usb.top
qvm.usb-keyboard.top
### pillar qvm.usb-keyboard (if enabled)
disposable-preload.sls disposable-preload.top disposable-sys-firewall.sls disposable-sys-firewall.top disposable-sys-net.sls disposable-sys-net.top disposable-sys-usb.sls disposable-sys-usb.top init.sls init.top sys-gui-as-audiovm.sls sys-gui-as-audiovm.top sys-gui-gpu.sls sys-gui-gpu.top sys-gui-vnc.sls sys-gui-vnc.top sys-gui.sls sys-gui.top sys-net-as-usbvm.sls sys-net-as-usbvm.top sys-usb-allow-mouse.sls sys-usb-allow-mouse.top usb-keyboard.sls usb-keyboard.top whonix-testing.sls whonix-testing.top 
qvm:
  sys-usb:
    keyboard-action: allow
### initial-setup journal (qubes addon tasks: qubesctl calls)
### journal: any process cmdline with qubesctl top.enable
2026-12-12T18:50:00+00:00 localhost dracut-cmdline[258]: Warning: USB in dom0 is not restricted. Consider rd.qubes.hide_all_usb or usbcore.authorized_default=0.
2026-12-12T20:03:21+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl top.enable qvm.sys-net
2026-12-12T20:03:25+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl top.enable qvm.sys-firewall
2026-12-12T20:03:29+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl top.enable qvm.default-dispvm
2026-12-12T20:03:32+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl top.enable qvm.disposable-sys-firewall pillar=True
2026-12-12T20:03:36+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl top.enable qvm.disposable-sys-usb pillar=True
2026-12-12T20:03:39+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl top.enable qvm.sys-usb
2026-12-12T20:03:43+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl top.enable qvm.usb-keyboard pillar=True
2026-12-12T20:11:56+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: Setting up state: pillar.qvm.usb-keyboard
### /var/log/salt
total 12
drwxr-xr-x  2 root root 4096 Dec 12 20:03 .
drwxr-xr-x 14 root root 4096 Dec 12 20:11 ..
-rw-r--r--  1 root root    0 Apr 11  2026 master
-rw-r-----  1 root root  664 Dec 12 20:03 minion
-rw-r--r--  1 root root    0 Apr 11  2026 minion.install
### anaconda log dir
X.log anaconda.log dbus.log dnf.librepo.log hawkey.log journal.log ks-script-i1wtuw_m.log ks-script-nakb2iyy.log ks-script-qhrz51c4.log ks-script-ycm33uye.log lorax-packages.log lvm.log packaging.log program.log storage.log syslog 
### full Qubes initial-setup addon journal (program runs and task names)
2026-12-12T19:54:17+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... /usr/bin/qubes-prefs default-kernel 6.18.51-1.fc41
2026-12-12T19:54:17+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... /usr/sbin/lvcreate -l 90%FREE --thinpool vm-pool qubes_dom0
2026-12-12T19:54:18+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qvm-pool info vm-pool
2026-12-12T19:54:18+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... /usr/bin/qvm-pool --add vm-pool lvm_thin -o volume_group=qubes_dom0,thin_pool=vm-pool,revisions_to_keep=2
2026-12-12T19:54:18+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... /usr/bin/qubes-prefs default-pool vm-pool
2026-12-12T19:54:19+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... /usr/bin/qvm-template install --nogpgcheck /var/lib/qubes/template-packages/qubes-template-fedora-44-xfce-4.3.0-202609140233.noarch.rpm
2026-12-12T20:03:02+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... systemctl disable rdisc.service
2026-12-12T20:03:03+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... systemctl stop rdisc.service
2026-12-12T20:03:03+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... systemctl disable kdump.service
2026-12-12T20:03:03+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... systemctl stop kdump.service
2026-12-12T20:03:03+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... systemctl disable libvirt-guests.service
2026-12-12T20:03:04+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... systemctl stop libvirt-guests.service
2026-12-12T20:03:04+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... systemctl disable salt-minion.service
2026-12-12T20:03:05+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... systemctl stop salt-minion.service
2026-12-12T20:03:05+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... /usr/bin/qubes-prefs default-template fedora-44-xfce
2026-12-12T20:03:06+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:anaconda.modules.common.task.task:Executing qubes configuration
2026-12-12T20:03:06+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl saltutil.clear_cache
2026-12-12T20:03:16+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl saltutil.sync_all
2026-12-12T20:03:21+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl top.enable qvm.sys-net
2026-12-12T20:03:25+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl top.enable qvm.sys-firewall
2026-12-12T20:03:29+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl top.enable qvm.default-dispvm
2026-12-12T20:03:32+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl top.enable qvm.disposable-sys-firewall pillar=True
2026-12-12T20:03:36+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl top.enable qvm.disposable-sys-usb pillar=True
2026-12-12T20:03:39+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl top.enable qvm.sys-usb
2026-12-12T20:03:43+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl top.enable qvm.usb-keyboard pillar=True
2026-12-12T20:03:45+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl --all state.highstate
2026-12-12T20:04:07+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl top.disable qvm.sys-net
2026-12-12T20:04:09+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl top.disable qvm.sys-firewall
2026-12-12T20:04:11+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl top.disable qvm.default-dispvm
2026-12-12T20:04:13+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl top.disable qvm.sys-usb
2026-12-12T20:04:14+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... /usr/bin/qvm-prefs sys-firewall netvm sys-net
2026-12-12T20:04:15+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... /usr/bin/qubes-prefs default-netvm sys-firewall
2026-12-12T20:04:15+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... /usr/bin/qubes-prefs updatevm sys-firewall
2026-12-12T20:04:15+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... /usr/bin/qubes-prefs clockvm sys-net
2026-12-12T20:04:15+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... /usr/bin/qvm-start sys-firewall
2026-12-12T20:04:17+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: ERROR:org_qubes_os_initial_setup.service.tasks:['/usr/bin/qvm-start', 'sys-firewall'] failed:
2026-12-12T20:04:17+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: stderr: "Error: Failed to start an HVM qube with PCI devices assigned - hardware does not support IOMMU/VT-d/AMD-Vi
2026-12-12T20:04:17+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:anaconda.core.threads:Thread Failed: AnaTaskThread-ConfigureNetworkTask-1 (132750317184704)
2026-12-12T20:04:17+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: ERROR:anaconda.modules.common.task.task:Thread AnaTaskThread-ConfigureNetworkTask-1 has failed: Traceback (most recent call last):
2026-12-12T20:04:17+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: stderr: "Error: Failed to start an HVM qube with PCI devices assigned - hardware does not support IOMMU/VT-d/AMD-Vi
2026-12-12T20:04:17+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: stderr: "Error: Failed to start an HVM qube with PCI devices assigned - hardware does not support IOMMU/VT-d/AMD-Vi
2026-12-12T20:11:56+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: Setting up state: qvm.sys-net
2026-12-12T20:11:56+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: Setting up state: qvm.sys-firewall
2026-12-12T20:11:56+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: Setting up state: qvm.default-dispvm
2026-12-12T20:11:56+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: Setting up state: pillar.qvm.disposable-sys-firewall
2026-12-12T20:11:56+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: Setting up state: pillar.qvm.disposable-sys-usb
2026-12-12T20:11:56+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: Setting up state: qvm.sys-usb
2026-12-12T20:11:56+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: Setting up state: pillar.qvm.usb-keyboard
```

Complete [logs/46-patched-ticked-reboot-sysusb-input.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/logs/46-patched-ticked-reboot-sysusb-input.txt): the lines before `## boot_id` show sys-usb running, its console at the login prompt and the installed addon package, and the rest is the output of live-check3.sh.

```
sys-usb                                      1   284     2     -b----     170.7
sys-usb-dm                                   2   144     1     -b----       7.3
[2026-12-12 20:20:28] sys-usb login: 
qubes-anaconda-addon-4.3.4-1.1.usbkbd.fc41.noarch
## boot_id: ed5b4eed-c9c0-4a43-b9c9-5f27a2c20a1d  date: 2026-12-12T20:31:59Z
## /proc/cmdline
placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-39cd6d86-b022-489b-8ecf-f7a41004d452 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles rhgb quiet usbcore.authorized_default=0
## policy
qubes.InputKeyboard * sys-usb dom0 allow
## qvm-ls
NAME              STATE    CLASS
sys-firewall      Halted   DispVM
sys-net           Running  AppVM
sys-usb           Running  DispVM
## lsusb in sys-usb
## input sender units in sys-usb
## dom0 journal: qrexec decisions for qubes.Input*
2026-12-12T20:20:16+00:00 dom0 qrexec-policy-daemon[5731]: qrexec: qubes.InputTablet+usb-0000_00_06.0-2+3-627-1-1+28754-0000_00_04.0-2: sys-usb -> dom0: denied: denied by policy /etc/qubes/policy.d/50-config-input.policy:4
2026-12-12T20:20:17+00:00 dom0 qrexec-policy-daemon[5731]: qrexec: qubes.InputKeyboard+usb-0000_00_06.0-1+3-627-1-111+68284-0000_00_04.0-1: sys-usb -> dom0: allowed to dom0
## dom0 input-proxy receiver processes
```

</details>

<details><summary>From the code, not run: a sys-usb created after setup</summary>

Setup [enables the `qvm.usb-keyboard` pillar](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/service/tasks.py#L262-L263) when the keyboard box is saved as on, and [leaves pillars enabled](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/service/tasks.py#L286-L293) after it finishes. Without the fix, that happened whenever setup detected a USB keyboard, even when it didn't create sys-usb. So a sys-usb created later with Salt would also accept the keyboard, because [qvm/sys-usb.sls](https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/blob/e0836d5424d984fa4e3ba69509889efd44bb7dfe/qvm/sys-usb.sls#L107-L121) takes its keyboard policy from that pillar. With the fix, the pillar is enabled only when the keyboard box is ticked and not greyed out, as for the mouse.

</details>

<details><summary>CI: GitLab pipeline 3190551200</summary>

The pipeline ran on the merge of this commit into `main`. Below is its GitLab API record, read on 15 Dec. The job logs are 41 KB to 496 KB each, too long for this description, so they are linked: [sources](https://gitlab.com/QubesOS/qubes-anaconda-addon/-/jobs/18916176783/raw), [build](https://gitlab.com/QubesOS/qubes-anaconda-addon/-/jobs/18916176784/raw), [install](https://gitlab.com/QubesOS/qubes-anaconda-addon/-/jobs/18916176785/raw), [repro](https://gitlab.com/QubesOS/qubes-anaconda-addon/-/jobs/18916176786/raw). Each ends with "Job succeeded".

```
GitLab CI for QubesOS/qubes-anaconda-addon#30 (anonymous GitLab API, 2026-12-15 ~10:50 UTC)

GET https://gitlab.com/api/v4/projects/QubesOS%2Fqubes-anaconda-addon/pipelines/3190551200
ref pr-30 sha 52cb49a86366e6e6182bfa4e10e2fa5fbffc9fa8 status success finished 2026-12-12T21:18:15.430Z https://gitlab.com/QubesOS/qubes-anaconda-addon/-/pipelines/3190551200

GET .../pipelines/3190551200/jobs
repro r4.3:repro:host-fc41 success 2026-12-12T21:18:13.869Z https://gitlab.com/QubesOS/qubes-anaconda-addon/-/jobs/18916176786
install r4.3:install:host-fc41 success 2026-12-12T20:57:20.584Z https://gitlab.com/QubesOS/qubes-anaconda-addon/-/jobs/18916176785
build r4.3:build:host-fc41 success 2026-12-12T20:53:02.458Z https://gitlab.com/QubesOS/qubes-anaconda-addon/-/jobs/18916176784
sources r4.3:prep:sources success 2026-12-12T20:50:30.479Z https://gitlab.com/QubesOS/qubes-anaconda-addon/-/jobs/18916176783

52cb49a8 = merge of 10761f1d into d19b7de:
52cb49a86366e6e6182bfa4e10e2fa5fbffc9fa8 d19b7de1a14db30e59918a16077499faa7c2bb16 10761f1d38a72fb4e28b0c4fc748de4ecdbb5215 Merge 10761f1d38a72fb4e28b0c4fc748de4ecdbb5215 into d19b7de1a14db30e59918a16077499faa7c2bb16
```

</details>

Fixes QubesOS/qubes-issues#11408

Models used: finding by an unknown model, verification by Claude Opus 5.5, patch by Claude Opus 5.5, review by Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra and Gemini 4 Neon, text by Claude Opus 5.5.

Written with AI assistance.
