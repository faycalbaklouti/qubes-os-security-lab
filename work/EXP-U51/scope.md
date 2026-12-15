# EXP-U51 scope: pages and guides, with why each one is in

QubesOS/qubes-doc `main` at `43dfee9c459220c6460312505deecd9e7cc1e681` (2026-12-09), re-fetched 2026-12-14 11:00 UTC: no newer commit.

## qubes-doc pages

The eight pages EXP-U28 did not run:

| Page | Why it is in |
|---|---|
| `user/advanced-topics/gui-domain.rst` | Applies Salt states that create a GUI domain with Admin API rights (`rwx` by default), move clipboard and input handling to it, and add files under `/etc/qubes/policy.d`. Boundary: GUI qube to dom0's Admin API. |
| `user/advanced-topics/secondary-storage.rst` | dom0 LUKS, LVM and Btrfs setup for a second disk. Boundary: dom0's storage stack and volumes that qubes write (LVM devices file, EXP-U25 finding 03). |
| `user/advanced-topics/volume-backup-revert.rst` | dom0 keeps revisions of qube volumes. Question: what revert restores and what a qube can do to its own revisions. |
| `user/advanced-topics/managing-vm-kernels.rst` | Moves the kernel from dom0's control into the qube. Question: what dom0 still controls. |
| `user/how-to-guides/how-to-use-usb-devices.rst` | USB passthrough from the USB qube and whole-controller PCI passthrough chosen by an address the page tells the reader to find. Boundary: USB qube and devices to the target qube; dom0 device assignment. |
| `user/how-to-guides/how-to-use-pci-devices.rst` (attach options) | `permissive` and `no-strict-reset` turn off config-space write filtering and the device reset between qubes. |
| `user/advanced-topics/bind-dirs.rst` | Makes template paths persistent in app qubes; the custom-persist section says it takes persistence configuration away from the qube. |
| `user/how-to-guides/how-to-update.rst` (`qubes-vm-update` part) | The command-line update path, said to have "the same effect" as the Qubes Update tool. |

Template and repository pages (what a template or dom0 trusts):

| Page | Why it is in |
|---|---|
| `user/templates/templates.rst` | Community templates (a third maintainer trusted, RPM installed in dom0) and the "Trusting your templates" claim that template network access is limited to the Fedora repositories. |
| `user/how-to-guides/how-to-install-software.rst` (testing, external repositories, RPM Fusion, direct network) | Each section changes which signers a template trusts or gives it network. |
| `user/downloading-installing-upgrading/testing.rst` | Enables testing repositories in dom0 and templates, and community-testing templates. |
| `user/advanced-topics/installing-contributed-packages.rst` | Adds the QubesOS-contrib repository and key to dom0. |
| `user/templates/minimal-templates.rst` | Templates without passwordless root and with fewer Qubes agent packages; install commands with testing and community repositories. |
| `user/templates/xfce-templates.rst`, `fedora/fedora.rst`, `debian/debian.rst` | Install commands for templates, including testing and community repositories. |
| `user/templates/fedora/fedora-upgrade.rst`, `debian/debian-upgrade.rst` | In-place release upgrades change the repositories and keys a template trusts. |

Other `user/advanced-topics/` pages that touch a boundary and were not in EXP-U28's list:

| Page | Why it is in |
|---|---|
| `salt.rst` | Management disposables get root in their targets; `state.highstate` applies every enabled top file. |
| `kde.rst`, `i3.rst`, `awesomewm.rst` | Replace dom0's window manager; the qube label colours on window borders are part of the trusted UI. `i3.rst` also builds an RPM in a qube and installs it in dom0. |
| `mount-from-other-os.rst` | Mounting Qubes volumes from another system, including dom0 mounting another install's volumes. |

Read and left out, with the reason: `gui-configuration.rst` (video RAM and Xorg tearing settings, no boundary), `resize-disk-image.rst` (no boundary), `qubes-service.rst` (a reference list of services with no recipe; its boundary-relevant entry, `custom-persist`, is run under `bind-dirs.rst`), the Windows template pages (Qubes Windows Tools, a separate audit area), `anti-evil-maid.rst` (EXP-U48).

## Forum guides, ranks 11 to 30

Listing: <https://forum.qubes-os.org/c/guides/14.json?ascending=false&order=views>, fetched 2026-12-14 11:00 UTC (pages 0-2, 90 topics; `forum/listing-p*.json`).

| Rank today | Topic | Views | Status |
|---|---|---|---|
| 11 | 18987 Nvidia proprietary driver installation | 18,378 | EXP-U30 |
| 12 | 4244 PSA: using a VPN under Qubes for Dummies | 18,191 | ledger e5 |
| 13 | 23356 Waydroid template | 17,830 | EXP-U30 |
| 14 | 10757 Xfce global dark mode | 17,444 | **this lane** |
| 15 | 20126 Qubes Salt Beginner's Guide | 16,703 | EXP-U30 |
| 16 | 19072 Anonymizing your MAC address | 16,589 | ledger e5 |
| 17 | 19071 Creating a Kali Linux TemplateVM | 15,242 | **this lane** |
| 18 | 11786 arkenfox Firefox profiles for disposables | 14,086 | **this lane** |
| 19 | 21532 Really disposable (RAM based) qubes | 13,439 | EXP-U30 |
| 20 | 9515 NVIDIA GPU passthrough for CUDA | 13,350 | EXP-U30 |
| 21 | 19014 Whonix for Privacy & Anonymity | 13,077 | ledger e5 (pointer) |
| 22 | 13749 sys-dns qube | 12,998 | ledger e5 |
| 23 | 19052 'archlinux-minimal' template | 12,968 | **this lane** |
| 24 | 23380 Quick Quality-of-Life Improvements | 12,871 | EXP-U30 |
| 25 | 20984 Flatpak integration | 12,695 | EXP-U30 |
| 26 | 18988 Multibooting Qubes | 12,156 | **this lane** |
| 27 | 38868 Qubes OS live mode (dom0 in RAM) | 12,000 | **this lane** |
| 28 | 6205 Detached encrypted boot and header | 11,924 | **this lane** |
| 29 | 1121 Monero wallet/daemon isolation | 11,203 | **this lane** |
| 30 | 31973 Fortifying sys-net: OpenBSD | 10,926 | ledger e5 |
| 31 | 19060 Split SSH | 10,922 | **this lane** (rank 30 on 13 Dec; 4 views behind 31973 today) |

Rank 10 (23453, Qubes OS inside VirtualBox, 20,600 views) is outside the brief's range and was opened by neither EXP-U30 nor e5; it runs Qubes without its isolation by design, so it is noted, not audited.
