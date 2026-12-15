# EXP-U51: what was checked and holds

Lab: private nested Qubes OS 4.3.2 lab `u51` on aws4 (dom0 boot_id `c23bb9db-a6e7-4fe0-ac53-279b693b9ebc`, Xen 4.19.6-7, dom0 kernel 6.18.64-1, `qubes-core-dom0-4.3.53`, `qubes-core-qrexec-dom0-4.3.15`, `qubes-core-admin-client-4.3.36`, templates `fedora-44-xfce` with `qubes-core-agent-4.3.48` and `debian-13-xfce`). KSM on at L0; no timing or memory claim is made. QubesOS/qubes-doc `main` at `43dfee9c` (2026-12-09; re-fetched 14 Dec 12:27 UTC, unchanged). Log names refer to `lab/logs/`.

## qubes-doc pages

### `user/advanced-topics/volume-backup-revert.rst` (holds)

Run as written on a throwaway qube (`logs/10-volume-revert.log`): `qvm-volume info`, `qvm-volume config ... revisions_to_keep 2`, three shutdowns, `qvm-volume revert` to the oldest revision with the qube stopped. The revert restored the content written before the first shutdown (`generation-1`). A revert while the qube runs is refused (`Error: Got empty response from qubesd`, rc=1; qubesd logs the refusal; the message itself is unhelpful). The qube cannot see its revisions (inside: only `xvda`..`xvdd` and `zram0`). Note for readers: a revision is taken at every shutdown, including one the qube starts itself (`poweroff` inside the qube rotated the list twice; with `revisions_to_keep 2` the content from before those two shutdowns is gone). The page does not present revisions as a recovery tool after a compromise, so this is not a wrong claim.

### `user/advanced-topics/bind-dirs.rst` (holds)

Steps 1-5 as written make `/var/lib/tor` persistent (`/dev/xvdb[/bind-dirs/var/lib/tor]`, file kept across restart; `logs/11-bind-dirs.log`). Custom persist: with `qvm-service -e <qube> custom-persist`, the qube's own `/rw/config/qubes-bind-dirs.d/50_user.conf` is no longer read and `/home` is not persistent; a directory set from dom0 with `qvm-features <qube> custom-persist.<name> <path>` is mounted from the private volume at the same path (`/dev/xvdb[/home/user/Downloads]`). Restart test on the shared main lab (`logs/13-custom-persist.log`, dom0 boot_id `bc0c5942-3438-4f30-a797-90a308f0e0b7`): without custom persist, an `rc.local` marker, a user bind-dir (`/etc/u51`), `/home` and `/usr/local` all survive a restart; with it, none do, so the four items of the page's list hold. Pre-created paths under `/home` or `/usr/local` are kept in `/rw/home` and `/rw/usrlocal` (`bind-dirs.sh` lines 59-64), not in `/rw/bind-dirs` as the page says; the data persists either way. Typo on the page: "`/home` and `/user/local`" should be `/usr/local` (cosmetic).

### `user/advanced-topics/managing-vm-kernels.rst` (main recipe holds; findings 09 and 10)

Run on the shared main lab (`logs/85-kernel-clone.log`, `86-kernel-cmdline.log`, `88-kernel-cmdline-patched.log`, dom0 boot_id `bc0c5942-3438-4f30-a797-90a308f0e0b7`, `qubes-core-dom0-4.3.53`, Xen 4.19.6-7): a clone of `fedora-44-xfce` set to `virt_mode hvm` and `kernel ''`, as the page says, boots its own newest kernel (`7.3.8-200.fc44`) through the template's GRUB. The non-minimal template already has `grub2-pc`, `grub2-tools` and `qubes-kernel-vm-support`, as the page says. dom0 still sets the virtualization mode, memory and vCPUs (2 CPUs, `MemTotal: 1916040 kB` for `memory 2000`). dom0's kernel options no longer reach the qube; that is finding 10. The PV and PVH notes name a package that doesn't exist; that is finding 09. Not run: kernels in minimal templates, the Debian sections, `pvgrub2` boots, and the dom0-kernel sections (building modules, `qubes-prepare-vm-kernel`).

### `user/how-to-guides/how-to-use-pci-devices.rst`, attach options (holds; one known bug is ours already)

`qvm-pci attach --persistent ... -o permissive=true` renders `writeFiltering="no"` and `-o no-strict-reset=true` renders `nostrictreset="yes"` in qubesd's libvirt XML (`logs/41-pci-options-render.log`), which is what the page describes, and the page marks both options as having "heavy security implications" with a link to the PCI security section. The values `false`, `False` and `0` also turn the protection off (same XML). That is our existing report qubes-issues#11357 with PR QubesOS/qubes-core-admin#1009 (tracker advisory 42), so nothing new is filed here; Qube Manager (`settings.py` line 1642) and the Salt `qvm` module write `False` for these options too, which the existing report covers.

### `user/how-to-guides/how-to-use-usb-devices.rst`, main flow (holds)

`qvm-usb`, `qvm-usb attach e2e-exp-u51-usbtarget sys-usb:3-2`, the stick visible in the target (`Bus 003 Device 002: ID 46f4:0001`, `sda 64M usb`), `qvm-usb detach`, gone from the target (`logs/37-usb-flow.log`). Lab note: the stock `sys-usb` udev rule skips devices whose vendor string is `QEMU`, so the emulated stick needed a lab-only relabel rule in the disposable `sys-usb` (`98-u51-lab.rules`, removed afterwards); real devices are not affected. The PCI controller part of this page is finding 02. One listing quirk: after `qvm-usb detach` returned rc=0, `qvm-usb` still printed the stick as `e2e-exp-u51-usbtarget (attached)` once while the target no longer had it (listing lag, not chased further).

### `user/advanced-topics/secondary-storage.rst` (holds, reboot step not run)

LVM variant as written on a 40 GB second disk (`logs/70-secondary-storage.log`): `cryptsetup luksFormat --sector-size=512`, `blkid`, the crypttab line, `pvcreate`, `vgcreate qubes`, `lvcreate -T -n poolhd0 -l +100%FREE qubes`, `qvm-pool add poolhd0_qubes lvm_thin -o volume_group=qubes -o thin_pool=poolhd0 -o revisions_to_keep=2`, `qvm-create -P poolhd0_qubes`. `pvcreate` adds the new PV to dom0's LVM devices file, as it should. Btrfs variant as written (`mkfs.btrfs`, mount with compression, subvolume, `qvm-pool add ... file-reflink`) on the same disk.

Guest metadata check (`logs/71-secondary-guest-vg.log`): a qube in the new pool wrote a valid LVM header (PV with a VG named `qubes`, like the page's secondary VG) over its whole volatile volume.

| Pool | dom0 `pvs` (devices file in effect) | `pvs --devicesfile ""` |
|---|---|---|
| LVM thin on the second disk | only dom0's two PVs | only dom0's two PVs (LVM does not scan logical volumes, `scan_lvs=0`) |
| file-reflink on Btrfs | only dom0's PV | also `/dev/loop6 qubes lvm2`: the qube's volume, which dom0 sees as a loop device |

So the page's steps keep the devices file in place and dom0 ignores guest-written LVM metadata in both variants. The file-reflink row is the case where the devices file is the only thing that hides guest metadata; that topic (installs without a devices file) is EXP-U25 finding 03 and already in the tracker (`proofs/QubesOS__qubes-issues__btrfs-lvm-devices-file`).

Not run: the reboot. The lab opened the LUKS device under the crypttab name with `cryptsetup open` instead, so the claim "use the same passphrase as the main Qubes disk to avoid a second password prompt at boot" was not tested (a convenience claim; it would have needed the passphrase typed on the lab's emulated console while the host was overloaded). dom0's devices file and `/etc/crypttab` were restored to the originals afterwards (diff clean).

### `user/templates/templates.rst` (one claim fails, finding 04)

Community templates come from a separate repository signed by the "Qubes OS Release 4.3 Community Templates Signing Key", already in dom0's rpm database by default (`gpg-pubkey-b8d0b898`), and the page says they are not maintained by the Qubes team. Holds. The "Trusting your templates" claim about the firewall qube is finding 04.

### `user/how-to-guides/how-to-install-software.rst` (testing, external repositories, RPM Fusion, direct network; read and spot-checked)

Each section that adds a repository or network access warns about the added trust, and the page says the updates proxy does not filter traffic. The proxy behaviour was confirmed live (`logs/50-template-proxy.log`).

### `user/advanced-topics/installing-contributed-packages.rst` (trust holds; the example package is gone)

`sudo qubes-dom0-update qubes-repo-contrib` installs `qubes-repo-contrib-4.3.9-1.fc41`, which adds `/etc/yum.repos.d/qubes-contrib-dom0-r4.3.repo` (`current` enabled with `gpgcheck = 1`, `current-testing` disabled) and its own key, "Qubes OS Contrib Release 4.3 Host Signing Key" (ed25519, `1038 FC4A 3AA7 D529 5C5E 7DFF ED7E 22B9 D68E EA26`), separate from the release key (`logs/90-contrib.log`). That matches "signed by the Qubes OS maintainer team". Two notes for readers: from then on every `qubes-dom0-update` also reads the contrib repository, and its key can sign any dom0 package (dnf does not limit a repository to its own package names). The page's example, `sudo qubes-dom0-update --clean qvm-screenshot-tool`, fails on 4.3: `No match for argument: qvm-screenshot-tool`; the 4.3 dom0 contrib repository holds only `securedrop-workstation-keyring` today (repository metadata, 14 Dec), and so does the 4.2 one. Tracker note only. dom0 was restored (both packages and the imported key removed).

### Pages read, no runnable boundary claim beyond their own warnings

| Page | Why it holds |
|---|---|
| `user/downloading-installing-upgrading/testing.rst` | Warns that testing is for advanced users; `--enablerepo` examples are per command. |
| `user/templates/minimal-templates.rst` | Says passwordless root is optional by design and how to add it; testing and community install lines are marked as such. Not installed in the lab (download size under the overloaded host); source tier only. |
| `user/templates/xfce-templates.rst`, `fedora/fedora.rst`, `debian/debian.rst` | Install lines name the testing and community repositories explicitly; `debian.rst` warns that installed daemons start in every qube using the template. |
| `user/templates/fedora/fedora-upgrade.rst`, `debian/debian-upgrade.rst` | The Fedora page explains why the new release key prompt is safe (key from the local `fedora-gpg-keys` package); both carry the standard warning. |
| `user/advanced-topics/salt.rst` | Only exercised through the gui-domain highstates (dom0 half completed; the template half through the management disposable failed with salt-ssh rc 129 under host load, so management disposables were not checked). The side effect of a highstate on Global Config's USB input settings is finding 03. |
| `user/advanced-topics/i3.rst` | The manual dom0 install route carries an explicit warning that it bypasses `qubes-dom0-update`'s protections. |
| `user/advanced-topics/kde.rst`, `awesomewm.rst` | Packages from the Qubes dom0 repository only; no boundary change. |
| `user/advanced-topics/mount-from-other-os.rst` | Says "Do not mount untrusted partitions in dom0" at the mount step, and how to undo the VG rename. |

## Forum guides (ranks 11 to 30)

| Topic | What holds |
|---|---|
| 1121 Monero wallet/daemon isolation | The external Feather wallet guide it now points to (Wayback snapshot 2025-04-11) uses a `qubes.ConnectTCP +18081` policy line, limited to the daemon port. |
| 19060 Split SSH | The agent stays in the vault qube, the policy asks per use, and the limits (a compromised client can use the agent while allowed) are stated in the guide. |
| 10757 Xfce global dark mode | dom0 theme settings only; warns that some Arc theme versions break the Qubes window decorations. |
| 19052 'archlinux-minimal' template | Template download in a qube and transfer to dom0 is flagged in the guide as a trust step; uses the community template where available. |
| 6205 Detached encrypted boot and header | Warns about `-i 1` (low iteration time) and that keys in the initramfs are readable by whoever holds the boot device; boot media handling is the reader's informed choice. |
