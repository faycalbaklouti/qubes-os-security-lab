# Audit notes: network and USB paths of the stubdomain kernel in Qubes OS 4.3 (14 December 2026)

The R4.3 stubdomain kernel answered DHCP requests wrapped in 9 and 12 priority VLAN tags, past the limit of eight
that later kernels set. That kernel, Linux 6.6.44, lacks this and other stable fixes in code that the net qube of an
HVM, or sys-usb, can reach. The development kernel, 6.18.62, answered them too. No finding
has a demonstrated security impact, so all stay in this tracker. A test build with Linux 6.6.164 didn't
answer these requests. With `xen_privcmd.unrestricted` on its kernel command line, it also passed the network,
audio and USB attach checks on both test systems.

## What was audited

- The stubdomain repository, `QubesOS/qubes-vmm-xen-stubdom-linux`, on two branches. On `release4.3` it is at
  `45b6b8687b08`, from 24 March 2025, with version 4.3.4 and Linux 6.6.44. Those are the versions of the shipped
  package, `xen-hvm-stubdom-linux{,-full}-4.3.4-1.fc41`. On `main` it is at `33cfacfd50a1`, from 29 November 2026,
  with version 4.4.0 and Linux 6.18.62. Both were still the branch heads on 16 December 2026.
- The kernel's receive path from the net qube: xen-netfront, the bridge and IPv4 receive.
- The USB/IP client of the full flavor.
- BusyBox `udhcpd` 1.36.1 and the root file system scripts.
- Three of the four pinned submodules: qrexec, usbproxy and the GUI agent under `pulseaudio/`.
- The 6,591 commits in Linux `v6.6.44..v6.6.164` that change networking code, xen-netfront included, or USB/IP
  code.

## How

-  The first pass built both kernel flavors from the R4.3 sources with the configuration
  of the package, ran the live tests and read the code. It also listed which of the 6,591 commits change compiled
  code that a less trusted qube can reach, using a call graph from the entry points.
- A separate verification checked findings 1, 2 and 4 in the kernel sources at the exact tags, and the
  configuration behind finding 3 in the stubdomain repository. On the bare-metal host it checked the installed
  packages and the kernel binaries.
- The live tests ran on two Qubes OS 4.3 systems with `xen-hypervisor-4.19.6-7`. One is a nested system: Qubes OS
  in a KVM virtual machine, on a host with kernel samepage merging on. The other runs on bare metal, without kernel
  samepage merging.
- The tests used four stubdomain packages: the shipped 4.3.4-1 and three test builds of the R4.3
  package: with Linux 6.6.164, with and without the privcmd parameter, and with Linux 6.18.62.
- Later source checks identified the remaining versions and commits. Their logs are in the
  proof folder.
- Nobody fuzzed the code or tried to crash or corrupt the stubdomain.

## Findings

| Finding | Verdict, kind and where it went |
|---|---|
| 1. Priority VLAN tags stripped without a depth limit (CVE-2026-99805), in 6.6.44 and 6.18.62 | The source has no limit. With 6.6.44, both systems answered frames with 9 and 12 tags, and the nested system did with 6.18.62 too. No security impact shown, `bug:low`. Tracker only: [proof][vlan]. |
| 2. USB/IP client trusts the packet count of a reply (CVE-2026-31607) | Confirmed in the 6.6.44 source and in a rebuild of the full kernel. `main` is fixed. Lowered from `bug:mid` to `bug:low` after verification. Tracker only: [proof][code]. |
| 3. An R4.3 kernel update needs the privcmd parameter | The R4.3 test build with Linux 6.6.164 needed it.  The shipped packages work. No kind or priority. Tracker only: [proof][privcmd]. |
| 4. xen-netfront leaks memory on an overlong receive chain (CVE-2026-99057) | Confirmed in the source. `main` is fixed. Denial of service of one HVM only, `bug:low`. Already in this tracker: [earlier proof][u24]. |

The [searches][search] of the Qubes issue tracker found no user report of these problems, and none of them has a
demonstrated security impact.  Upstream kernels already fix findings 1, 2 and 4, so a
kernel update of the stubdomain package would bring those fixes in. On R4.3 the update should also add the privcmd
parameter of finding 3.

## What the later checks changed

| First assessment | What the evidence shows |
|---|---|
| Finding 2 is `bug:mid`, a kernel heap write from sys-usb | Lowered to `bug:low`. Nobody sent a reply with a larger packet count, and the attack needs a compromised sys-usb and a device that the user attached to the HVM. |
| Finding 1 lets the net qube wrap the 16-bit header offsets of a packet | Not shown. The longest test frame had 12 tags and 334 bytes. The frames were accepted. Offset wrap wasn't tested. |
| A Linux HVM with PV drivers is exposed for about 3 seconds at boot | Not measured. On the nested system, the link was still up 25.2 seconds after the start, and the next poll, at 98.0 seconds, found none. Bare metal wasn't timed. |
| The shipped full kernel was disassembled | The disassembly used a 6.6.44 rebuild from R4.3 sources. The verification checked the version and the `vhci_hcd` driver of the shipped kernel on the bare-metal host. |
| USB passthrough detached cleanly on both systems | Not shown. See [finding 3][f3]. |
| The privcmd change came to 6.6 in 6.6.64, as `1879319d79f8` | A lookup of that ID on kernel.org returned HTTP 404. The change came in 6.6.130, as `1879319d790f` and `1dacf6b3718a`. |
| An update of `main` to 6.18.64 brings both network fixes | The VLAN limit came in 6.18.63 and the headroom limit in 6.18.67. |

## Finding 1: priority VLAN tags without a depth limit

When an HVM has a net qube, its stubdomain connects to that net qube with xen-netfront. The stubdomain bridges this
link with the network card that QEMU emulates, and it runs a DHCP server for the guest. Linux 6.6.44 and 6.18.62
remove priority tags (802.1Q, VLAN ID 0) from a received frame in a loop with no limit. This loop is in the core
receive code, so it runs although the stubdomain kernel doesn't build the 802.1Q VLAN module. Linux limits the loop
to eight tags since commit `d3ff07f5acc5` ("net: limit priority VLAN untag depth"), which 6.6.163 and 6.18.63 have.
The commit message says that enough nested tags can wrap the 16-bit header offsets of a packet. A later handler can
then access memory outside the packet.

The test sent DHCP discover frames with up to 12 priority tags from the net qube to the stubdomain. An HVM has this
path for as long as it runs if it uses the emulated network card, for example without PV network drivers. A Linux
HVM with PV drivers has the path while it boots, until the guest unplugs the emulated card.

| Stubdomain kernel | 9 tags | 12 tags |
|---|---|---|
| 6.6.44, shipped | answered | answered |
| 6.6.164, test build | no answer | no answer |
| 6.18.62, test build | answered | answered |

Every kernel answered frames with 0, 2 and 8 tags. The 6.6.44 and 6.6.164 results hold on both systems. The
6.18.62 build ran only on the nested system. The [proof folder][vlan] has counts, logs and steps to
repeat the check.

The test showed no security impact. No frame came near the number of tags that wraps an offset, and the test
neither tried nor saw memory corruption. The test did show that the net qube can make the stubdomain strip more
than eight tags, which is the case the fix removes.

Linux 6.6.164 and 6.18.67 also limit the receive headroom of a packet to `U16_MAX / 2` bytes, about 32 KiB
(`b10c986f1769`, CVE-2026-143522). That limit guards against the same offset wrap after repeated decapsulation. The
kernel sources show it missing in 6.6.44 and 6.18.62. Nobody tested whether it matters for this path.

To see which kernel a stubdomain runs, look near the start of its console log in dom0,
`/var/log/xen/console/guest-<qube>-dm.log`. The shipped R4.3 package logs `Linux version 6.6.44-xen-stubdom`.

## Finding 2: the USB/IP client trusts the packet count of a reply

The libvirt template in dom0 selects the full stubdomain kernel when the HVM enables audio or stubdomain qrexec
([source check][cp]). That kernel includes the USB/IP client driver, `vhci_hcd`. If the HVM has `stubdom-qrexec`
and the user attaches a USB device from sys-usb to it, the USB proxy in dom0 routes the attachment to the
stubdomain. The stubdomain then imports the device over USB/IP, and its kernel parses the replies from sys-usb.

In 6.6.44, `usbip_pack_ret_submit()` copies the packet count of a reply into the request. It doesn't compare that
count with the original request count. Upstream commit `2ab833a16a82` adds the check, and 6.6.136 and 6.18.62 have
it. The commit message reports a KASAN slab-out-of-bounds write from a malicious USB/IP server.

The check is missing in the 6.6.44 source and in the machine code of a rebuild from the R4.3 sources. The 6.6.164
test build has it. On the bare-metal host, the shipped full kernel is 6.6.44 and contains `vhci_hcd`. With the
6.6.164 build, a USB disk was attached to an HVM through its stubdomain on both systems, and the guest read it.
Nobody sent a reply with a larger count.

 The attacker would be a compromised sys-usb, after
the user attached a device to the HVM, and while the guest uses an isochronous endpoint, as webcams and audio
devices do. Such a sys-usb already controls what the attached device presents to the HVM. The Qubes documentation
also warns that USB passthrough "will expose your target qube to most of the security issues associated with the
USB-stack" ([device handling security][dhs]). The test didn't trigger the write.

The fix table of the first pass also lists CVE-2024-43883 ("usb: vhci-hcd: Do not drop references before new
references are gained", 6.6.46) for the full kernel. Nobody checked that fix further.

At startup, the full kernel logs `vhci_hcd` lines to the stubdomain console.

## Finding 3: an R4.3 kernel update needs `xen_privcmd.unrestricted`

The fix for XSA-482 restricts privcmd in an unprivileged domU to hypercalls against the domain it serves as device
model. The `unrestricted` parameter lifts that limit, unless the kernel is locked down. The 6.6 branch has this fix
from 6.6.130 on.

In the tests, the toolstack passed an empty command line to the stubdomain kernel. So that kernel used only
`CONFIG_CMDLINE` from `linux/config/05-base`. On `release4.3` that is `clocksource=tsc`. On `main` it is
`clocksource=tsc xen_privcmd.unrestricted`. The parameter came with the update to Linux 6.18.62, commit `75aa467`.

The 6.6.164 test build without the parameter booted, but QEMU in the stubdomain logged `xen: failed to create
ioreq server`, and the HVM never answered. With the parameter, the same HVM started normally. The build then passed
these checks ([proof][regress]):

- An HVM with the emulated card got its DHCP lease and answered ping, on both systems.
- A Fedora HVM with PV drivers unplugged the emulated card and used its PV network, on both systems.
- A 440 Hz tone from the guest reached the audio qube through the stubdomain, on both systems.
- A USB disk attached through the stubdomain was readable in the guest, on both systems.
- `sys-net` and `sys-usb` started as HVMs, on the nested system.

The USB detach was inconclusive on the nested system: `qvm-usb ls` after `qvm-usb detach` still listed the device
as attached, and nobody followed that up. Bare metal didn't reach the detach or the service-qube check, because a
syntax error in the command string of the test ended the run after the USB read.

 Since 6.6.130 is the first 6.6 release with the restriction, an update of
the R4.3 stubdomain kernel to 6.6.130 or later should add the parameter, as `main` did.

## Finding 4: xen-netfront leaks memory on an overlong receive chain

In 6.6.44, when the net qube sends a receive chain with more slots than fit in one packet, `xennet_poll()` takes its
error path without freeing that packet and its pages. Upstream commit `93ccaf1c26e2` fixes the leak, and 6.6.160 and
6.18.62 have it. Repeated chains could use up the memory of the stubdomain and stop the device model of that one
HVM. The stubdomains in these runs had 128 or 144 MiB ([bare-metal log][bm], lines 29 and 167). That is a denial of
service of one qube by its own net qube, which Qubes does not count as a security issue. The source check is in the
[proof folder][code]. Nobody triggered the leak.

The [earlier kernel audit][u24] lists CVE-2026-99057. That page also lists two other fixes in the
same driver that 6.6.44 lacks, XSA-522 and XSA-465, which are denial of service only as well.

## Other paths read in the code

The first pass reported no security issue on the paths below. It read them at the audited commits, and the
verification didn't repeat that reading. Later source checks confirmed some of the items, as noted.

### Kernel fixes in 6.6.44..6.6.164

- Of the 6,591 commits, 799 change a file that the standard kernel compiles and fix a bug that 6.6.44 has. In the
  [fix table][ft], 218 of them reach code that the net qube, or the guest through the emulated network card, can
  drive. 121 of those have a CVE. The full kernel adds sys-usb over USB/IP, and its counts are 805, 222 and 123.
- The first pass read the 123 CVE fixes of the full kernel against the build configuration and the setup of the
  stubdomain. By that reading, a less trusted qube can reach the fixes of findings 1, 2 and 4, XSA-522, XSA-465,
  CVE-2026-143522 and CVE-2024-43883. Nobody examined the last two further. The first pass reported no further
  findings among the other CVE fixes. The fix table records whether each change is compiled and reached by the call
  graph, not the reasons for ruling a fix out.
- The shipped [kernel configurations][cfg] don't build IPv6, netfilter, traffic control, the 802.1Q VLAN module or
  BPF system calls.
- The startup scripts of the stubdomain add two ports to its bridge: the link to the net qube and the tap device of
  QEMU ([source check][cp]). Spanning tree is built, but a new Linux bridge starts with it off, and the scripts
  never turn it on ([kernel check][kr]).
- QEMU runs with its sandbox on, as the startup script ([source check][cp]) and the console logs show, for example
  line 104 of the [nested log][arms]. The first pass also noted that no TCP service listens in the stubdomain.
- The first-pass notes omit the 99 reached fixes without a CVE (97 for the standard kernel).

### User space in the stubdomain

The [later source check][cp] confirmed these R4.3 settings:

- The DHCP server has a pool of one address and `/dev/null` as its lease file. It is BusyBox `udhcpd` 1.36.1.
- The startup script starts the proxy for the QEMU control socket with dom0 as its peer.
- The USB hot-plug rule runs its helper only for paths of the form `bus/usb/00[1-9]/00[2-9]`. The helper names
  the QEMU device after the major and minor numbers of the device.
- The root file system has two qrexec services, `qubes.SetAudioVM` and, in the full flavor, `qubes.USBAttach`. The
  qrexec agent that serves them is installed only in the full flavor.
- At the commit that the stubdomain pins, `usb-import` accepts only known speed values. It checks the range of the
  device ID before it writes to the vhci driver.

Only the first pass checked these:

- BusyBox `udhcpd` 1.36.1 checks the length of each DHCP option against what is left of the packet, and it
  handles option overload at most once per field. It clamps the host name to its one-byte length.
- The device model arguments come only from dom0, through XenStore.
- The PulseAudio module bounds each vchan read by its buffer size and parses no length field from the peer. dom0
  sets the peer.

## Not assessed

- Frames with enough tags to wrap a header offset, a USB/IP reply with a larger packet count, an overlong receive
  chain, and any crash of the stubdomain.
- Windows HVMs. The emulated-card case used a small Linux guest.
- The 4.4.0 package of `main`. Its kernel version ran only inside the R4.3 package. In that run the guest got its
  DHCP lease about 41 minutes after the start, and nobody looked into why.
- How long a PV-driver HVM keeps the path open on bare metal.
- The fourth submodule, `qemu/gui-agent`, and the device emulation of QEMU.

[vlan]: ../../proofs/QubesOS__qubes-vmm-xen-stubdom-linux__r43-kernel-6.6.44-net-path-audit/README.md#1-priority-vlan-tags
[privcmd]: ../../proofs/QubesOS__qubes-vmm-xen-stubdom-linux__r43-kernel-6.6.44-net-path-audit/README.md#2-the-privcmd-parameter
[regress]: ../../proofs/QubesOS__qubes-vmm-xen-stubdom-linux__r43-kernel-6.6.44-net-path-audit/README.md#3-regression-checks-of-the-66164-build
[code]: ../../proofs/QubesOS__qubes-vmm-xen-stubdom-linux__r43-kernel-6.6.44-net-path-audit/README.md#4-source-and-machine-code-checks
[ft]: ../../proofs/QubesOS__qubes-vmm-xen-stubdom-linux__r43-kernel-6.6.44-net-path-audit/source/fix-table.csv
[cfg]: ../../proofs/QubesOS__qubes-vmm-xen-stubdom-linux__r43-kernel-6.6.44-net-path-audit/build/
[bm]: ../../proofs/QubesOS__qubes-vmm-xen-stubdom-linux__r43-kernel-6.6.44-net-path-audit/live/bare-metal-run.log
[arms]: ../../proofs/QubesOS__qubes-vmm-xen-stubdom-linux__r43-kernel-6.6.44-net-path-audit/live/nested-four-arms.log
[cp]: ../../proofs/QubesOS__qubes-vmm-xen-stubdom-linux__r43-kernel-6.6.44-net-path-audit/source/clean-paths-check.log
[kr]: ../../proofs/QubesOS__qubes-vmm-xen-stubdom-linux__r43-kernel-6.6.44-net-path-audit/source/kernel-recheck.log
[search]: ../../proofs/QubesOS__qubes-vmm-xen-stubdom-linux__r43-kernel-6.6.44-net-path-audit/source/verifier-search-and-tag-checks.log
[u24]: ../../proofs/QubesOS__qubes-vmm-xen-stubdom-linux__r43-kernel-6.6.44-xsa-audit/README.md
[dhs]: https://doc.qubes-os.org/en/latest/user/security-in-qubes/device-handling-security.html#usb-security
[f3]: #finding-3-an-r43-kernel-update-needs-xen_privcmdunrestricted

Models used: builds, fix table and call graph of the first pass by Claude Fable 5.2, its live tests and source reading by Gemini 4 Carbon and Gemini 4 Neon with a few turns by Claude Opus 5.5, verification by Claude Fable 5.2 and Claude Opus 5.5, later source checks and text by Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
