# EXP-U9: surfaces that were audited and held up, with the reason

Scope: installer, first boot, LUKS, dracut and repository trust of Qubes OS 4.3.2.
"Held up" means no new defect was found by reading the shipped code and checking
it on the hosts named below. It is not a proof of absence.

## Versions checked

| Item | Version | Where it was checked |
|---|---|---|
| Qubes OS | 4.3.2 (R4.3) | `perf3bm`, `perf2bm` (bare metal), nested lab dom0, all installed from the official ISO |
| Official ISO | `Qubes-R4.3.2-x86_64.iso`, sha256 `13bc750b4635939acf68e37994c57e200e2a0035e6ad43fc917d239fdc726776`, signature by `F3FA 3F99 D628 1F7B 3A3E 5E87 1C3D 9B62 7F3F ADA4` good | main lab host; second download on the KVM host has the same hash |
| `qubes-anaconda-addon` | 4.3.4-1.fc41 (tag `v4.3.4`) | dom0 package list; source read on the build host |
| `anaconda-core` (Qubes patches 0001 to 0045) | 41.35-3.fc41 (tag `v41.35-3`) | same |
| `qubes-mgmt-salt-dom0-virtual-machines` | 4.3.19-1.fc41 (tag `v4.3.19`) | same |
| `qubes-core-dom0-linux` | 4.3.26-1.fc41 (tag `v4.3.26`) | same |
| `qubes-release` | 4.3-6.fc41 (tag `v4.3-6`) | same |
| `qubes-repo-templates` | 4.3.2-1.fc41 | dom0 |
| `dracut` | 103-4.fc41 | dom0 and the installer initrd of the ISO |
| `cryptsetup` | 2.8.1-1.fc41 | dom0 |
| `usbguard` | 1.1.3-2.fc41 | dom0 |
| `rpm`, `dnf5` | 4.20.1-1.fc41, <public-ip>-1.fc41 | dom0 |
| kernel | 6.18.66-2.qubes.fc41 | dom0 (`/boot/config-*`) |

Caveat on the hosts: the two bare-metal hosts carry a lab file
`/etc/dracut.conf.d/99-lab-generic.conf` (`hostonly="no"`, `qubes-pciback` omitted)
and have no LUKS, so their initramfs is not representative. Statements about the
stock initramfs and LUKS come from the nested lab dom0, which has the stock dracut
configuration and the default encrypted layout. That dom0 was installed with a lab
kickstart that sets a root password.

## 1. `qubes-anaconda-addon` and the first-boot Salt states

| Surface | Result | Why |
|---|---|---|
| Kickstart `%addon org_qubes_os_initial_setup` parser | clean | `service/kickstart.py:100-115`: booleans accept only `true`/`false`, unknown parameters raise `KickstartValueError`, `lvm_pool` must be `vg/pool`. |
| Running the chosen configuration | clean, fails loudly | `service/tasks.py:36-66` raises on any non-zero command unless `ignore_failure`; `tasks.py:284-303` turns a failed `state.highstate` into an installer error naming the log. No option is skipped silently on failure. |
| Default network settings | clean | `tasks.py:339-342` sets `sys-firewall` netvm, `default-netvm`, `updatevm` (`sys-whonix` when updates over Tor were chosen) and `clockvm` explicitly. `qvm/updates-via-whonix.sls:16-20` prepends the `qubes.UpdatesProxy` rule. |
| `sys-usb` defaults | clean | `qvm/sys-usb.sls:59` no netvm; `:99-123` mouse defaults to ask, keyboard to deny, tablet always deny; `:21-31` leaves controllers named in `rd.qubes.dom0_usb` alone. |
| Hiding USB controllers from dom0 | clean on the default path | `qvm/hide-usb-from-dom0.sls:30-45` appends `rd.qubes.hide_all_usb` (or `usbcore.authorized_default=0` when the keyboard is allowed) to `/etc/default/grub` and regenerates `grub.cfg`. Seen on the nested lab: the line is in `/etc/default/grub` and `rd.qubes.hide_all_usb` is in `/proc/cmdline`. |
| "System installed on a USB disk" guard | clean | `utils.py:156-182` walks device-mapper slaves of every mounted device; `gui/spokes/qubes_os.py` disables the USB qube choice when it is true. |
| USB keyboard detection | clean | `utils.py:132-153` lists USB keyboards except those on `rd.qubes.dom0_usb` controllers. |
| Template installation with `--nogpgcheck` | by design, not reported | `tasks.py:158`. The packages come from `/var/lib/qubes/template-packages/`, which the installer fills from the ISO's own repository (`30-qubes-templates.ks`). The ISO signature is the trust anchor. The builder side is advisory 63. |
| Whonix, disposables, preload | clean | `anon-whonix.sls`, `whonix-workstation-dvm.sls` set netvm `sys-whonix`, tag `anon-vm` and a Whonix default DispVM; `disposable-preload.sls` only sets two dom0 features. |

Known issue touched but not re-reported (i-3, advisory 03, "USB keyboard checkbox
ignored"). Two observations for whoever carries that item:

- The text-mode screen (`tui/spokes/qubes_os.py`) has no USB keyboard option at
  all, so there the setting always stays at its detected default.
- `tasks.py:289-293` disables the Salt states after first boot but leaves the
  pillars enabled (only `disposable-preload` is disabled again). A leftover
  `qvm.usb-keyboard` pillar makes a later `qubesctl state.sls qvm.sys-usb` write
  `qubes.InputKeyboard * sys-usb dom0 allow` and use `usbcore.authorized_default=0`
  instead of hiding the controllers. Source reading only, not run.

## 2. Qubes patches to anaconda

| Surface | Result | Why |
|---|---|---|
| Old partitions are not mounted or probed for an OS | clean | `0019`: `find_existing_installations()` returns early unless in rescue mode. |
| Installer boot options carried into the installed system | clean | `0016` with `0042`: options written as `inst.*` are never preserved; `root`, `rd.luks`, `rd.lvm`, `ks`, `repo`, `resume` and others are on the deny list. |
| No `resume=` | clean | `0034` removes it; `/proc/cmdline` on the nested lab has none. |
| Root account | clean by default | `0031`: setting a root password is optional, and anaconda locks the account when none is set. (Not observed on an interactive install: the bare-metal hosts' kickstart locks root explicitly, the nested lab's kickstart sets a password.) `0018` removes the "root SSH login" option. |
| Network during installation | clean | `qubesos.conf`: the Network module is forbidden and the spokes hidden. |
| Keys imported by anaconda itself | clean | `qubesos.conf` `default_rpm_gpg_keys` lists Fedora 41 and Qubes 4.3 primary only. The extra keys come from `50-qubes.ks` (finding 01). |
| Clock check against the ISO build date | clean | `0040`. |
| `QUBES_OEM` boot entry | by design, not reported | `/EFI/BOOT/grub.cfg` lines 48-55 of the ISO: a volume labelled `QUBES_OEM` adds a visible, preselected "OEM installation" entry. Intended (`qubes-lorax-templates#19`), documentation pending in `qubes-doc#1751`. The silent `OEMDRV` path is finding 02. |

## 3. dom0 initramfs and boot hardening

| Surface | Result | Why |
|---|---|---|
| Hiding network and USB controllers before any driver loads | clean | `dracut/modules.d/90qubes-pciback/qubes-pciback.sh` is a `cmdline` hook (`module-setup.sh:11`), which runs before udev. USB and network drivers are modules (`CONFIG_USB_XHCI_HCD=m` and so on), none is built in. Under Xen a failure ends in `die` (`qubes-pciback.sh:95-106`). The weaknesses of that block (repeated `rd.qubes.hide_pci`, `set -e` in a subshell) are advisory 32 and were not re-reported. |
| No network stack in the initramfs | clean | `dracut.conf.d/30-qubes.conf` omits `network` and `kernel-network-modules`. |
| USB while the keyboard must work for the LUKS prompt | clean | `usbcore.authorized_default=0` plus usbguard in the initramfs. `qubes-usbguard.conf`: `ImplicitPolicyTarget=block`, `PresentDevicePolicy=apply-policy`, `AuthorizedDefault=none`. `02-qubes.conf` allows only devices whose interfaces are all hub or HID (`match-all`), so a keyboard that also carries a storage interface is refused. If usbguard does not start, nothing is authorised. |
| Storage drivers in the stock (hostonly) initramfs | clean | Listing of the nested lab's `initramfs-6.18.66-2` (`facts/stock-initramfs-modules.log`): no `usb-storage`, `uas`, `mmc`, `sdhci`, `firewire` or `nvme` module; it has the host's own disk driver (`virtio_scsi` there), device-mapper, `thunderbolt` and the USB host controllers. AHCI and SCSI disk support are built into the kernel (`CONFIG_SATA_AHCI=y`, `CONFIG_BLK_DEV_SD=y`), so internal SATA disks are always visible. A machine that boots from NVMe will have `nvme` in its image. |
| LVM activation in the initramfs | clean as far as tested | `rd.lvm.lv=qubes_dom0/root` and `/swap`: `lvm_scan` activates only the named volumes (`lvm_scan.sh:136-154`). After boot, `/etc/lvm/devices/system.devices` (written by the installer) limits LVM to the LUKS device (`IDTYPE=crypt_uuid`). See open lead L-01. |
| Emergency shell | accepted behaviour | `rd.shell` is on by default and `dracut-emergency` runs `sulogin -e`. With the default locked root account it opens a shell without a password, before the disk is unlocked. It gives nothing that the unencrypted `/boot` does not already give. |
| Hibernation and swap | clean | `/sys/power/state` is `freeze mem` (no `disk`). Swap is an LV inside LUKS plus zram. |
| Kernel lockdown, module signatures | not judged | `CONFIG_MODULE_SIG=y`, `CONFIG_LOCK_DOWN_KERNEL_FORCE_NONE=y`; dom0 root is fully trusted in Qubes, so this is outside the lane. |

## 4. LUKS defaults (nested lab, default encrypted layout)

| Item | Value | Comment |
|---|---|---|
| Format | LUKS2, `aes-xts-plain64`, 512-bit key, 512-byte sectors | current upstream default |
| Key slot | `argon2id`, time 4, memory 1004223 KiB, 4 threads | cryptsetup benchmarks this at install; the memory figure reflects the lab VM's RAM |
| Digest | `pbkdf2`/`sha256`, 309132 iterations | |
| Tokens, flags | none | no TPM or FIDO2 enrolment by default |
| `discard` | set in `/etc/crypttab`, `allow_discards` active | deliberate (`0021-enable-discard-option-for-dom0-filesystems-by-defaul.patch`); the known trade-off is that free-space patterns are visible on the raw disk |
| `/boot` | unencrypted ext4 | by design; Anti Evil Maid is the answer for tampering |

## 5. Repositories and keys

| Surface | Result | Why |
|---|---|---|
| dom0 repositories (`qubes-dom0.repo`, `fedora*.repo`) | clean | every section has `gpgcheck=1`, an HTTPS metalink and `skip_if_unavailable=False`. |
| No `repo_gpgcheck` | by design | dom0 never uses remote metadata: the UpdateVM downloads, dom0 checks each package and builds its own metadata (`qubes-receive-updates:130-137`, comment in `qubes-cached.repo`). |
| Receiver of dom0 updates | clean | `qubes-receive-updates`: sender must be the UpdateVM (`:63-67`), file names must match a strict pattern (`:41`), regular files only, `rpmcanon` then `rpmkeys -K` with forced digest and signature checks (`:104-127`). An unsigned package and one signed with an unknown key were refused in the live run (`finding-01/poc/f1-e2e.log`). Which keys count is finding 01. |
| Template repositories | clean | `/etc/qubes/repo-templates/qubes-templates.repo`: `gpgcheck=1`, HTTPS metalinks; `qvm-template` verifies with a private keyring from `/etc/qubes/repo-templates/keys/` (`qvm_template.py`, `verify_rpm()`). |
| Old keys | clean | `qubes-release` `%posttrans` removes eleven keys of earlier releases. |

Small things seen and not reported as findings:

- `qubes-cached.repo` names `RPM-GPG-KEY-qubes-4-primary`, a file that does not
  exist. It only shows in dnf's error text when a signature check fails.
- `/etc/qubes/repo-templates/qubes-templates.repo` is not a `%config(noreplace)`
  file: already recorded (advisory 03, DOM0-REM-03).
- `conf/iso-online*.ks` in `qubes-release` use `http://` metalinks: already noted
  in advisory 63.

## 6. Open leads, not confirmed, not reported as findings

| Lead | What is known | What is missing |
|---|---|---|
| L-01: a second volume group named `qubes_dom0` | The dom0 root is addressed by name (`root=/dev/mapper/qubes_dom0-root`, `rd.lvm.lv=qubes_dom0/root`), the name is the same on every install, and the initramfs holds `lvm.conf` but not the devices file. An unencrypted volume group with that name on a disk the initramfs can see might be activated before the LUKS passphrase is typed. | Not tested. It needs a disk on a bus the stock initramfs has a driver for (internal SATA or NVMe, or Thunderbolt enabled before boot); USB storage and card readers are not reachable in the stock image. That is physical access to the inside of the machine, which Qubes covers only with Anti Evil Maid. A KVM test of the stock initramfs with two volume groups would settle it. |
| L-02: root password hash in the initramfs | dracut copies root's `/etc/shadow` line into a hostonly initramfs. On the nested lab, where the lab kickstart set a root password, `etc/shadow` in `/boot/initramfs-*.img` holds a `$y$` hash. `/boot` is not encrypted. | Only users who enable the root account in the installer are affected; the default is a locked account. It is upstream dracut behaviour. The hash is useful to a thief only if the same password protects something else, for example the disk. Hardening at most. |
| L-03: `rd.qubes.dom0_usb` without `usbcore.authorized_default=0` | `qubes-pciback.sh:66-73,107-111` keeps the named controller in dom0, logs "Restricting USB in dom0 via usbguard" and starts `usbguard.service`, but the unit's drop-in requires `usbcore.authorized_default=0` on the command line. systemd's evaluator on a bare-metal dom0 reports "Conditions failed" for `rd.qubes.hide_all_usb rd.qubes.dom0_usb=00:14.0` (`leads/f3-cond.log`). The controller would then accept every USB device. | Not booted with that command line. The documentation tells users to add both options, so this is a missing warning for a half-applied setting. A two-line `warn` in `qubes-pciback.sh` would do. |

## 7. Not audited in this lane

`blivet`, `pykickstart`, `initial-setup` itself, `plymouth`, `grub2`, the `lorax`
templates beyond the boot menu, Anti Evil Maid, MD RAID and Btrfs assembly in the
initramfs, the driver-update half of finding 02 beyond source reading, and
Thunderbolt or card-reader controllers that stay in dom0 (long-standing upstream
items `qubes-issues#2454`, `#6620`, `#2055`).
