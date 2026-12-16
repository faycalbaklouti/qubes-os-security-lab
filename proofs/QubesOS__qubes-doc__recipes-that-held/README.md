# Documentation recipes that held when run as written

The [audit notes](../../docs/audits/exp-u51-2026-12-14.md) explain the findings and why each page was in scope.

The pages were read at qubes-doc `43dfee9c459220c6460312505deecd9e7cc1e681` (9 December 2026), which was still the latest commit on 14 December. The runs used a private Qubes OS 4.3.2 system in a KVM virtual machine, and one used a shared one (setup below).

## Pages run as written

| Page | What ran | Result |
|---|---|---|
| Volume backup and revert | Three shutdowns, then a revert with the qube stopped and one with it running ([10-volume-revert.log](10-volume-revert.log)) | Holds. The revert restored the content from before the first shutdown. A revert of a running qube is refused, with the unhelpful `Got empty response from qubesd`. The qube can't see its revisions. |
| Bind-dirs | Steps 1 to 5 ([11-bind-dirs.log](11-bind-dirs.log)), and a restart with and without custom persist ([13-custom-persist.log](13-custom-persist.log)) | Holds. `/var/lib/tor` stays. Without custom persist, `rc.local`, the qube's own bind dirs, `/home` and `/usr/local` stay, and with it none do. |
| PCI devices, the attach options | `qvm-pci attach --persistent` with `permissive` and `no-strict-reset`, and the libvirt XML that qubesd renders ([41-pci-options-render.log](41-pci-options-render.log)) | Holds for `true`: write filtering and the strict reset are turned off, and the page warns about it. `false`, `False` and `0` turn them off too. |
| Secondary storage | The LVM variant as written on a second disk with LUKS, and the Btrfs variant ([70-secondary-storage.log](70-secondary-storage.log)), then a qube writing an LVM header over its own volume ([71-secondary-guest-vg.log](71-secondary-guest-vg.log)) | Holds. `pvcreate` adds the new disk to dom0's LVM devices file. dom0 doesn't use the header that the qube wrote. |
| Installing contributed packages | `qubes-dom0-update qubes-repo-contrib`, the repository file and its key ([90-contrib.log](90-contrib.log)) | The trust holds: a separate key and `gpgcheck = 1`. The page's example package doesn't exist on 4.3 any more, see below. |
| Templates, community templates | the key in dom0's RPM database ([90-contrib.log](90-contrib.log), the list "before") | Holds: they come from a separate repository with its own key, "Qubes OS Release 4.3 Community Templates Signing Key". |

The qube lacked `pvcreate`, so the header write failed in [70-secondary-storage.log](70-secondary-storage.log). The next run built the header in dom0 and had the qube write it ([71-secondary-guest-vg.log](71-secondary-guest-vg.log)):

| Pool | `pvs` in dom0 | `pvs --devicesfile ""` in dom0 |
|---|---|---|
| LVM thin pool on the second disk | only dom0's physical volumes | only dom0's physical volumes |
| `file-reflink` pool on Btrfs | only dom0's physical volume | also `/dev/loop6 qubes lvm2`, the qube's volume |

On Btrfs, only the devices file keeps dom0 from using the qube's header. That case, installs without a devices file, is already in this tracker as [QubesOS__qubes-issues__btrfs-lvm-devices-file](../QubesOS__qubes-issues__btrfs-lvm-devices-file/README.md).

## Notes for readers

- Shutdowns that the qube starts itself also take revisions. After three of them, with `revisions_to_keep 2`, the revision that the revert had used was no longer in the list ([10-volume-revert.log](10-volume-revert.log)). The page doesn't offer revisions as a recovery after a compromise, so this doesn't contradict it.
- Bind-dirs has two wording slips. Line 150 says `/user/local` where `/usr/local` is meant. Line 183 says that custom persist pre-creates paths in `/rw/bind-dirs`. But the run mounted the Downloads example of the page from `/home` on the private volume, and no copy of it existed under `/rw/bind-dirs` ([11-bind-dirs.log](11-bind-dirs.log)). The data stays either way.
- `permissive=false` turning the option on is our [QubesOS/qubes-issues#11357](https://github.com/QubesOS/qubes-issues/issues/11357). The fix, [QubesOS/qubes-core-admin#1009](https://github.com/QubesOS/qubes-core-admin/pull/1009), was merged on 11 December 2026. The tested `qubes-core-dom0` 4.3.53 from the `current` repository doesn't have it yet.
- Installing contributed packages: the example `sudo qubes-dom0-update --clean qvm-screenshot-tool` fails on 4.3 with `No match for argument: qvm-screenshot-tool`. On 14 December the 4.3 contrib repository for dom0 had only `securedrop-workstation-keyring` ([kali-and-repodata-checks.log](../QubesOS__qubes-doc__recipe-verification-runs/kali-and-repodata-checks.log)). Two dnf behaviors were not tested here. After the install, every `qubes-dom0-update` also reads this repository. Its key could sign any dom0 package, because dnf doesn't tie a repository to its own package names.
- Secondary storage: the reboot was not run. The lab opened the LUKS device with `cryptsetup open` instead, so the advice to reuse the main disk's passphrase to avoid a second prompt at boot was not tested. dom0's devices file and `/etc/crypttab` were restored afterwards.

## Pages read, with nothing to run beyond their own warnings

| Page | Why it holds |
|---|---|
| Testing | It warns that testing is for advanced users, and the examples enable the testing repositories per command. |
| Minimal templates | It says that passwordless root is optional by design, and how to add it. The install lines with testing and community repositories are marked as such. |
| Xfce templates, Fedora, Debian | The install lines name the testing and community repositories. The Debian page warns that installed services start in every qube of the template. |
| Fedora and Debian upgrades | The Fedora page explains why the prompt for the new release key is safe. Both carry the standard warning. |
| Salt | It ran only through the highstates of the GUI domain page. Management disposables were not checked, because the template part of those highstates failed. |
| i3 | Its manual route for dom0 warns that it skips the protections of `qubes-dom0-update`. |
| KDE, awesome | Packages from the Qubes OS dom0 repository only. |
| Mount from another OS | It says "Do not mount untrusted partitions in dom0" at the mount step. |

## Forum guides read, ranks 11 to 31 by views

The guides were read on 14 December 2026. Only one multiboot command ran, on a Linux host.

| Guide | What holds |
|---|---|
| [1121](https://forum.qubes-os.org/t/1121) Monero wallet and daemon isolation | The external guide it points to uses a `qubes.ConnectTCP` policy line limited to the daemon's port. |
| [19060](https://forum.qubes-os.org/t/19060) Split SSH | The agent stays in the vault qube, the policy asks each time, and the guide states the limits. |
| [10757](https://forum.qubes-os.org/t/10757) Xfce global dark mode | Theme settings in dom0 and packages from the dom0 repositories. It warns that some themes break the Qubes window decorations. |
| [19052](https://forum.qubes-os.org/t/19052) archlinux-minimal template | It marks the transfer of the built template into dom0 as a trust step, in bold. |
| [6205](https://forum.qubes-os.org/t/6205) Detached encrypted boot and header | It warns about the low iteration count and that keys on the boot device can be read by whoever holds it. |
| [18988](https://forum.qubes-os.org/t/18988) Multibooting Qubes | Mostly holds, with two notes below. |

The troubleshooting step of the multiboot guide mounts the other system from dom0, binds the device and process filesystems into it, and runs `grub2-mkconfig` of that system in a chroot. That runs the other system's code as root in dom0, and the guide doesn't warn at that step. Its line `mount --bind /dev/sdY /mnt/boot` can't work, because a device node can't be bind-mounted onto a directory: on a Linux host, the same line failed with `Not a directory` ([multiboot-bind-check.log](multiboot-bind-check.log)). `mount /dev/sdY /mnt/boot` was probably meant.

## The six documentation patches

All six build with Sphinx without new warnings ([sphinx-check.log](sphinx-check.log)). Five are in the findings' proof folders. None was sent upstream. The sixth changed the GUI domain page for finding 01. It is not published, because that fix moved to the Salt formula, and its search step for leftover files would also match the files of `sys-gui-gpu` and `sys-gui-vnc`.

## Setup

- A private Qubes OS 4.3.2 system in a KVM virtual machine with an emulated VT-d IOMMU and a second 40 GB disk, dom0 boot_id `c23bb9db-a6e7-4fe0-ac53-279b693b9ebc`. Xen 4.19.6-7, dom0 kernel 6.18.64-1, `qubes-core-dom0` 4.3.53, `qubes-core-admin-client` 4.3.36, template `fedora-44-xfce` with `qubes-core-agent` 4.3.48.
- The custom persist test ran on a shared Qubes OS 4.3.2 system in a KVM virtual machine, dom0 boot_id `bc0c5942-3438-4f30-a797-90a308f0e0b7`, with a throwaway qube only.
- KSM was on at the host of both systems, and nothing here depends on timing or memory. Whether dom0 had every update from `security-testing` was not checked.

## Files

Except for two logs, each script shares its log's name with a `.sh` extension. The custom persist log came from [13-custom-persist.mainlab.sh](13-custom-persist.mainlab.sh), and the multiboot check has its one command in the log. The PCI run also uses [render_pci_xml.py](render_pci_xml.py). The scripts change dom0. Run them only on a scratch installation. Test qube names, markers and work paths were replaced with neutral ones, such as `test-...` and `<workdir>`. Nothing else was changed.

Models used: runs and reading by Claude Opus 5.5, spot checks by Gemini 4 Neon, text by Claude Opus 5.5, review of the text by GPT 6.3 Astra.

Written with AI assistance.
