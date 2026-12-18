# Audit coverage on 18 December 2026

At 05:34 UTC, our coverage map showed 96 of 98 rows covered.

The map spans Qubes OS R4.3 as shipped, the public R4.4 code, Whonix, Kicksecure and community projects.

Coverage requires a recorded component review, live tests where our lab can run them, and a second model family's check of the results.

## Not covered

| What | Why |
|---|---|
| CPU side channels on Intel hybrid CPUs (12th to 15th generation): E-core L2 clusters, CPUID leaf 0x1F, the HWP frequency channel | We have no such host. The AMD Zen 5 part ran on bare metal. |
| User-reported bugs with no security impact | We stopped non-security submissions on 14 December. |

## Covered

| Area | Components |
|---|---|
| Xen | Xen 4.19 as HVM and PVH guests reach it (emulation, VMX and SVM exits, p2m, grants, event channels, memory operations); MSI, MSI-X and IOMMU for passed-through devices; Xen and kernel security fixes and default mitigations |
| Stub domain and toolstack | The device-model stub domain to Xen; QEMU and Linux in the stub domain; firmware inside HVM qubes (SeaBIOS, OVMF, pvgrub2); the dom0 toolstack (xenstored, xenconsoled, libxl, libvirt, libxenguest) |
| R4.4 hypervisor and kernel | Xen 4.19.6 to 4.22.0 code that guests reach; the QubesOS/xen `dev-qubes` branch; the VirtIO kernel patches on QubesOS/linux-next `qubes-dev` |
| Kernels and buses | Linux Xen back ends and front ends (blkback, netback, pciback, scsiback, gntdev, evtchn, privcmd, xenbus); USB/IP behind `qvm-usb`; SD readers, PCIe hotplug and FireWire in dom0; SR-IOV virtual functions; v4l2loopback |
| qrexec and the Admin API | qrexec (daemon, agent, protocol, policy and its parser); the confirmation prompt in dom0; Admin API, qubesd, extensions and the admin client; QubesDB; libvchan; qmemman; the device API (PCI, block, USB, microphone) |
| Storage, backups and updates | Storage pools (LVM thin, Btrfs reflink, ZFS); backups and restore; dom0 updates, template installs and the Update tool; the third-party Fedora 41 packages in dom0; the in-place upgrade from R4.2 |
| Newer features | Preloaded disposables; RemoteVM and relay qubes; the R4.4 branches, run live; newer `main` features (deferred templates, `qubes.Log`, QubesDB `vm-config`) |
| GUI | GUI daemon (shmoverride, clipboard, tray, icons, notifications); GUI agents in Linux qubes and in the stub domain; dom0 GUI tools; screen lock, suspend and resume; KDE, i3 and AwesomeWM in dom0; GUI domains (sys-gui, sys-gui-vnc) |
| R4.4 graphics | The VirtIO-GPU and Wayland stack; the Wayland agent and `qubes-gui-rust` |
| Audio and devices | Audio (pacat-simple-vchan, PipeWire, sys-audio); input proxy; CTAP and U2F proxy; USB proxy; video companion |
| Networking | Firewall, sys-net, sys-firewall, DNS and IPv6; the network path while the system changes state; updates proxy; VPN qubes and the forum's VPN guides; Whonix and Kicksecure; Mirage firewall, dnshole, miragevpn and ssh-agent |
| Boot and firmware | Installer and first boot; initramfs, dracut and GRUB on BIOS boots; UEFI boot (`xen.efi`, the unified image, kernel-install); Anti Evil Maid and TrenchBoot; Heads; coreboot and Dasharo; the Qubes plugin of fwupd; firmware and microcode packaging |
| Management | Salt; qubes-ansible; the qubesos Ansible collection |
| Build and release | qubes-builderv2 with its executors and plugins; ISO builds and template signature checks; CI and infrastructure code; release verification and `qubes-secpack` |
| Templates | Fedora; Debian, with its minimal and GNOME flavours; Flatpak and GNOME Software; Arch; Gentoo; NixOS; Devuan; Kali and other recipes |
| Windows | Qubes Windows Tools; Xen Windows PV drivers; QWT-NG; qvm-create-windows-qube |
| Cross-qube apps | File copy, open in qube, open URL and the converters; Split GPG, Split GPG2 and Split SSH; YubiKey login; split-browser; the smaller Qubes and contrib apps |
| Friends and community | SecureDrop Workstation; shared-folders; qubes-mcp; RF Swift, the Terraform provider, qubes-air and qubes-task; OpenBSD guests; 34 other community tools |
| Documentation | Official documentation recipes; forum guides on networks and VPNs; forum guides that change dom0 |

## Gaps in covered components

| Component | Not run or not read | Why |
|---|---|---|
| Xen p2m and IOMMU | The IOMMU half of the XSA-538 bug class, with a test domain driving DMA | It ran only in a virtual machine. |
| pvgrub2 | The GRUB patches from Fedora | They run inside the qube. |
| USB/IP behind `qvm-usb` | A physical xHCI controller in sys-usb | Hardware |
| Buses dom0 keeps | Physical FireWire, Thunderbolt 3 or USB4, and CardBus controllers | Hardware |
| SR-IOV | Intel GPU virtual functions (`xe`) | Hardware |
| Btrfs pool | An install upgraded from an older release | Not run |
| Newer `main` features | Two of the checks, on R4.4 | Not run |
| Screen lock | Several monitors with hotplug (qubes-issues #8225) | Hardware |
| GUI domains | sys-gui-gpu | It needs a GPU to pass through. |
| R4.4 VirtIO-GPU | The GPU path | Hardware |
| R4.4 VirtIO-GPU | An end-to-end run | The components can't yet run together. |
| CTAP and U2F proxy | A real FIDO2 or U2F key | Hardware. A software key ran the protocols. |
| Network during state changes | HVM clients through net-qube restarts | Not run |
| Whonix | 57 `icon-pack-dist` files (icons and packaging) | Read by one model family only |
| UEFI boot | Signing with a real `pesign`, and two UUID routes (backup and update channel) | Reasoned, not run |
| Anti Evil Maid and TrenchBoot | The measured launch itself | Hardware: Intel TXT or AMD SKINIT with a TPM |
| coreboot and Dasharo | SPI write protection, BIOS_CNTL and PRx locks, Boot Guard, AMD PSB, Intel ME, SMM lockdown and pre-boot DMA protection | Hardware. QEMU doesn't model them. |
| CI | Runner configuration | It isn't in the repositories. |
| CI | `tests-hw-setup`, the Salt states for the project's test lab | Not read. It isn't on user systems. |
| Templates | `debian-12-xfce` and `fedora-44-gnome` | Read only at repository level |
| Qubes Windows Tools | Windows 10 and Windows Server | Not run. Windows 11 was. |
| YubiKey login | The screen locker and the login manager with a real key | Hardware |
| split-browser | Mullvad Browser | Not run |
| RF Swift, Terraform provider, qubes-air, qubes-task | The cloud and remote-agent paths | Mocked |
| Forum guides that change dom0 | Guides ranked 32 and lower, each under 11,000 views | Not read |
| R4.4 Xen | FRED entry paths | Hardware: Intel Panther Lake or Diamond Rapids, or AMD Zen 6 |


## What we didn't look for

- We skipped 28 repositories R4.3 doesn't build, including R4.2-only packages, archived forks, the old builder and test-lab tools. Another 39 hold no security-relevant code. The [repository ledger](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/433e4ec5b16c483873bf53c1f1fe8b22e4add4a8/docs/coverage-ledger-2026-12-12.md) lists them.
- We rated but didn't further review repositories with no code or no code crossing a qube boundary: 60 of the 78 QubesOS repositories added on 17 December and 44 Whonix and Kicksecure repositories.
- For closed firmware and CPU microcode, we reviewed only packaging and updates.
- We didn't test the project's own servers or CI runners.
- We excluded attacks requiring control of dom0 or root in the same qube because the Qubes threat model trusts both. We tracked such bugs as hardening rather than security issues.

## In progress and planned reviews

- Input diversion in dom0: whether a qube can steal focus or divert keyboard or pointer input, beyond the prompt overlay of QubesOS/qubes-issues#6768. The [audit notes](audits/input-diversion-2026-12-18.md) of 18 December cover all four tracks. A second model family checked the window managers and dom0 tools. The audit confirmed two `bug:low` findings and no security issue there. The GUI daemon and Xorg tracks still lack that check, because the safety filters of both other providers declined or stopped verification.
- We will review new code when it lands: the install-software UI ([QubesOS/qubes-manager#460](https://github.com/QubesOS/qubes-manager/issues/460)), the SR-IOV redesign in [QubesOS/qubes-core-admin#1013](https://github.com/QubesOS/qubes-core-admin/issues/1013), and a Xen preview of the whole R4.4 VirtIO stack.

Written with AI assistance: Claude Opus 5.5 wrote this page from our coverage map and repository ledger, and GPT 6.3 Astra shortened and reviewed it.
