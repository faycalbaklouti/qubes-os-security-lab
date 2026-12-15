# EXP-U30 covered-clean: guide steps that did not remove a protection

Lane EXP-U30 reviewed the ten most-viewed Qubes Forum guides (guides category sorted by views, 13 Dec 2026) for steps that change dom0, Xen, the stubdomain or qrexec policy. This file lists what held up and why. Lab results come from private lab u30 on aws3 (nested Qubes OS 4.3.2, KSM on at L0, dom0 boot_id d4945ae8-e0a9-4030-8d30-4fa6e14f970c). Source citations are against the audited checkouts named in SUMMARY.md.

## Across all ten guides

- **No qrexec policy edits.** None of the ten current methods (first post plus any post the author marks as current) adds or changes a file in `/etc/qubes/policy.d/`. The one reply that mentions policy (20984 post 92) is a reader's question, not part of the guide.
- **No Xen command-line or mitigation switches.** None changes `GRUB_CMDLINE_XEN_DEFAULT`, so `smt=off`, `spec-ctrl` and the IOMMU settings stay as installed. A reply in 23380 (posts 44-46) proposed `smt=on`. The wiki owner declined to add it for security reasons (post 47), and it is not in the guide.
- **No libvirt template edits in any current method.** 19000 lists `/etc/qubes/templates/libvirt/xen/by-name/` only as a place to look while debugging. Its author removed the old `xen.xml` patch in November 2023 (19000 post 18).
- **Only one guide changes the stubdomain.** That is 9515, through the Qubes-Community `windows-gaming-hvm` steps it links (finding 03). The current 19000 text no longer patches the stubdomain.

## Per guide

### 9991 Installing Software in Qubes (all methods)
No dom0, Xen, stubdomain or policy step. The methods (template package managers, extra repositories as the official docs describe, snap/flatpak/AppImage in app qubes, standalones for .deb/.rpm files) match the Qubes documentation it links. The one weaker option, updates-proxy use for non-package-manager tools in templates, is labelled "advanced users only".

### 20984 Flatpak integration in Qubes OS templates (Solène's article)
Template only. The Flathub remote and the optional user-wide `all_proxy` both carry the article's own warnings. The post-install hook upgrades flatpaks only when `qubesdb-read /type` is `TemplateVM`. The menu sync calls the stock `/etc/qubes/post-install.d/10-qubes-core-agent-appmenus.sh`, so dom0 parses the menu entries through the usual sanitising path.

### 19000 Create a Gaming HVM
- `rd.qubes.hide_pci` is added to the existing `GRUB_CMDLINE_LINUX` (`"... rd.qubes.hide_pci=0a:00.0 "`). The shipped `qubes-pciback.sh` (qubes-core-dom0-linux 4.3.26) validates the list (`[[ $HIDE_PCI =~ ^[0-9a-f_.:$ws-]+$ ]]`) and binds those devices to pciback. dom0 gives up only the device it hides.
- `permissive` and `no-strict-reset` are optional, and the guide links the Qubes PCI security page. In the lab they render as `writeFiltering="no"` and `nostrictreset="yes"` in libvirt XML, only for that device (`lab/t4.log` part c).
- The automation's dom0 block fails closed: on the lab's `lspci` output (`00:01.0 VGA ...`) it computes `rd.qubes.hide_pci=01.0`, and the shipped resolver prints `Invalid device format: 01.0` (`lab/t1-grub-t5-t7.log`). No device is hidden or attached, so nothing is exposed. This is a functional bug in the third-party script, outside this lane's scope to fix.

### 20265 Seamless GPU passthrough with VirtualGL
The only dom0 step is the same `rd.qubes.hide_pci` mechanism. VirtualGL goes into a dedicated GPU template.

### 18987 Nvidia proprietary driver installation, GRUB line
The guide shows `GRUB_CMDLINE_LINUX` as a whole value. On a default 4.3.2 install, the installer's `qvm.hide-usb-from-dom0` state (qubes-mgmt-salt-dom0-virtual-machines 4.3.19) appends `GRUB_CMDLINE_LINUX="$GRUB_CMDLINE_LINUX rd.qubes.hide_all_usb"` as its own last line. Replacing the first line therefore keeps USB controllers hidden from dom0. The generated kernel line still ends with `rd.qubes.hide_all_usb` (`lab/t1-grub-t5-t7.log`). What the replacement drops (`rd.luks.uuid`, `rd.lvm.lv`) affects booting, not isolation. Booting with it was not tested. A system where `rd.qubes.hide_all_usb` was added by hand to the first line would lose it; that case was not tested.

### 23356 Waydroid template, dom0 part
The dom0 commands are standard admin operations: `qvm-features default-menu-items`, `qvm-run -u root`, `qvm-prefs kernel pvgrub2-pvh` (the documented in-VM kernel feature), `qvm-sync-appmenus`, and the signed Qubes package `grub2-xen-pvh` installed through `qubes-dom0-update`. The Waydroid qube's firewall unit does not weaken anything on shipped 4.3.2. Its inbound rule `oifname "waydroid0" iifgroup 1 accept` is redundant, because the 4.3.48 base `forward` chain has policy accept and no uplink drop. In the lab, a netvm-to-container connection timed out the same way with and without the guide's rules, while the container's outbound traffic worked (`lab/t6.log`). The underlying question, whether a netvm can reach networks behind a qube, is the open upstream issue qubes-issues#11320, which was not retested here. Once that issue's `iifgroup 1` drop ships, this rule would re-open the path for the Waydroid bridge, so a later guide revision should drop it.

### 23380 Quick Quality-of-Life Improvements, hotkey scripts
The scripts take the target qube's name from the focused window's `_QUBES_VMNAME` property. dom0's GUI daemon sets it (qubes-gui-daemon 4d8c2519, `gui-daemon/xside.c:431`). A qube can only send a window title, which the daemon shows as `[qube] title` (`xside.c:3475`), so a qube cannot fake the property, so a qube cannot redirect `qvm-shutdown`, `qvm-prefs netvm` or `qvm-copy-to-vm` to another qube. The network toggle asks before it grants network. The "Decrease time to login prompt" tip (`Type=simple` for `qubes-vm@.service`) has no effect on 4.3.2: the shipped unit orders only `Before=qubes-preload-dispvm.service`, not before login (lab baseline).

### 21532 Really disposable (RAM based) qubes
No isolation change. The script turns dom0 swap off and keeps the qube's disks in a dom0 tmpfs. Those effects are about availability and logging (`lab/t3.log`: swap off during the run, disk swap still off afterwards, 1,018 MiB of dom0 RAM taken when the qube filled its disk). The RAM qube is a clone of the disposable template with no netvm by default and a read-only root volume.

### 20126 Qubes Salt Beginner's Guide, other steps
The Wyng copy into dom0 carries the guide's own warning and a pointer to Wyng's signature check. The "nonfree" template isolates proprietary software from the default templates on purpose. The secrets kept in `map.jinja` reach management disposables: `qubesctl` copies `/srv` whole (qubes-mgmt-salt `qubessalt/__init__.py`, `prepare_salt_config_for_vm`: `shutil.copytree('/srv', output_dir)`, pillar filtered per host). A management disposable already runs commands as root in the qubes it manages, so this is not an escalation.

### 9515 CUDA passthrough, other steps

The CUDA qube's `DEFAULT_USER="root"` edit in `/usr/bin/qubes-run-xorg` stays inside that standalone qube; root inside a qube is not a Qubes boundary. The `permissive=True` option is scoped to the GPU's own config space (`writeFiltering="no"` on that one `hostdev`, `lab/t4.log` part c), and the misspelled `no_strict_reset` is ignored. The stubdomain patch is finding 03.
