# EXP-U24-01: the stubdomain kernel in Qubes OS 4.3 is still Linux 6.6.44 and misses 28 months of fixes

Every HVM qube in Qubes OS 4.3.2 runs its device model in a small Linux stubdomain. The kernel of that stubdomain is Linux 6.6.44 (upstream release of 3 August 2024). The package that ships it, `xen-hvm-stubdom-linux-4.3.4-1.fc41`, was built on 24 March 2025 and is still the newest build for 4.3. No update is pending.

This is a maintenance gap, not a demonstrated security hole. The two Xen advisories that reach this kernel and are unfixed in it, XSA-522 and XSA-465, are denial of service only: the net qube of an HVM qube can crash that qube's stubdomain, which takes the qube down.

XSA-544 does not reach this kernel, although QSB-129 says the bug lets "a net qube attack its network-connected qubes". The stubdomain builds frontends only, and the XSA-544 patch only changes code that runs for backends. Lane EXP-U16 reached the same result independently (`EXP-U16/evidence/stubdom-xsa544.txt`).

## Who is affected

HVM qubes that have a net qube: Windows qubes, HVM standalones, and qubes switched to HVM for PCI passthrough that also use networking. The party that can crash them is their net qube.

Not affected: PVH qubes (no stubdomain). `sys-net` and `sys-usb` are HVM by default but have no net qube, so their stubdomains have no network frontend.

## What was checked

| Claim | Result | Evidence file |
|---|---|---|
| Kernel in the shipped package | `6.6.44-xen-stubdom ... #1 Mon Mar 24 14:22:43 UTC 2025` | `evidence/perf3bm/dom0-facts.log` ("stubdom kernel image") |
| Package and source | `xen-hvm-stubdom-linux-4.3.4-1.fc41`, changelog commit `45b6b86` = tag `v4.3.4` = head of `release4.3`; `.qubesbuilder` pins `linux-6.6.44.tar.xz` | `evidence/perf3bm/dom0-facts.log`, `evidence/aws2/logs/repo-facts.log` ("stubdom repo") |
| Distance to upstream | 6.6.y is at 6.6.164 (6 December 2026): 28,415 commits after 6.6.44, 87 of them in Xen paths | `evidence/aws2/logs/sd1.log` |
| XSA-522 fix | absent: `xsa522-linux.patch` applies cleanly to the 6.6.44 tree. Upstream has it since 6.6.160. | `evidence/aws2/logs/sd1.log` |
| XSA-465 fix | absent in the same way. Upstream has it since 6.6.67 (19 December 2024). | `evidence/aws2/logs/sd1.log` |
| XSA-544 | not applicable: frontends bind event channels with no xenbus device, and the patch only acts when one is set | `finding-01/poc/xsa544-frontend-check.out` |
| The stubdomain frontend talks to the net qube | live run, see below | `evidence/perf3bm/live-stubdom-vif.log` |
| No newer build for 4.3 | last updates-status item for the stubdomain on r4.3 is #5528 (v4.3.4, stable since July 2025); tag `v4.3.5` only bumps `version` and is not on `release4.3` | `evidence/github/github-facts.json`, `evidence/aws2/logs/repo-facts.log` |

Live run on a bare-metal Qubes OS 4.3.2 host (Xen 4.19.6-7, KSM off), with a throwaway HVM qube `e2e-u24-hvm` behind a throwaway net qube `e2e-u24-net`. Both were removed afterwards.

```
== xl list
e2e-u24-net                                395   500     1     -b----       3.8
e2e-u24-hvm                                396   800     1     r-----       0.9
e2e-u24-hvm-dm                             397   144     1     -b----       1.3
== xl network-list e2e-u24-hvm-dm (stubdomain)
Idx BE Mac Addr.         handle state evt-ch   tx-/rx-ring-ref BE-path
0   395 00:16:3e:5e:6c:00     0     4     -1   524/525         /local/domain/395/backend/vif/397/0
== xenstore: stubdomain vif frontend
/local/domain/397/device/vif/0/backend-id = "395"
/local/domain/397/device/vif/0/state = "4"
== stubdomain console log (kernel version, network)
Linux version 6.6.44-xen-stubdom (mockbuild@85ab88a589c84a8aaf367fcfc0acd175) (gcc (GCC) 14.2.1 20250110 (Red Hat 14.2.1-7), GNU ld version 2.43-2.fc41) #1 Mon Mar 24 14:22:43 UTC 2025
xen_netfront: Initialising Xen virtual ethernet driver
```

Domain 397 is the stubdomain, domain 395 is the net qube. State 4 means the frontend is connected.

## When the frontend is connected

libxl gives every guest NIC to the stubdomain as a PV NIC with the same backend (`tools/libs/light/libxl_dm.c`, `dm_config->nics[i] = guest_config->nics[i]`). The stubdomain init script bridges that `eth0` with QEMU's tap device.

For a Linux guest with PV drivers, the stubdomain removes its frontend when the guest unplugs the emulated NIC. `rootfs/init` reacts to QEMU's `DEVICE_DELETED` event for `nic0` by running `/etc/qemu-ifdown`:

```
echo vif-0 > /sys/bus/xen/drivers/vif/unbind
xenstore-rm device/vif/0
```

In the live run the frontend was connected 3 seconds after `qvm-start` and gone once the guest had booted. So for Linux HVM qubes the exposure is the boot phase. A guest that keeps the emulated NIC (for example Windows without PV network drivers) keeps the stubdomain frontend for its whole run time.

## The two advisories that apply

XSA-522 (9 October 2026): "If a RX packet sent from the networking backend to the Linux xen-netfront driver is split into multiple slots and the first slot is shorter than an Ethernet header, a BUG() will crash the guest." The stubdomain kernel is built with `CONFIG_PANIC_ON_OOPS=y`, so this ends the stubdomain and with it the HVM qube.

XSA-465 (17 December 2024): after a suspend and resume of the guest that owns the frontend, "a malicious network backend can crash the guest via a NULL-pointer dereference". Qubes carries a libxl patch to suspend stubdomains (`0612-libxl-Properly-suspend-stubdomains.patch`), so this could apply to a stubdomain that still holds its frontend at that time. Not tested.

Both are DoS only by the advisory text. Qubes' XSA tracker marks XSA-522 "not affected" and does not list XSA-465.

## Why XSA-544 does not apply

The first XSA-544 patch takes a reference on the xenbus device stored in the event channel's `irq_info` (`info->u.interdomain`). In 6.6.44 only `bind_interdomain_evtchn_to_irq*()` stores a device there, and only backends call it (blkback, netback, pciback, scsiback, pvcalls-back). netfront, blkfront, pcifront and the console bind through `bind_evtchn_to_irq*()`, which passes `NULL`. With no device stored, the code the patch protects does nothing. The second patch is for blkback only.

This lane first read QSB-129's sentence as covering the stubdomain frontend and then checked the code. The check does not support that reading.

## What was not done

- Nobody tried to trigger XSA-522 or XSA-465 against a stubdomain. That would need a modified backend in the net qube.
- The 28,415 newer commits were not reviewed. The kernel CVE database lists 48 Xen-path CVEs fixed in 6.6.y after 6.6.44, 24 of them in areas the stubdomain kernel uses (frontends, xenbus, events, privcmd, gntdev, PV arch code). Most of those 24 are in interfaces that only QEMU inside the stubdomain can reach (privcmd, gntdev, gntalloc).
- Unreviewed lead: the stubdomain bridges all traffic between the net qube and the guest (`br0`, tun/tap, netfront). The CVE database lists 138 CVEs fixed after 6.6.44 in that part of the kernel (by area, with overlaps: bridge 44, tun 10, tap 5, packet sockets 21, net core 51). The stubdomain kernel is built from an all-no config plus five small fragments (`merge_config.sh -n /dev/null`), so many of these features are probably not built. Nobody checked which ones are, or whether any is reachable from the net qube. List: `evidence/aws2/logs/sd2.log`.
- QEMU 9.0.2 in the same package was not reviewed.
- No updated package was built or tested.

## Possible fix

Rebuild `xen-hvm-stubdom-linux` for 4.3 with the current 6.6.y release. `main` (4.4.0) already moved the stubdomain to Linux 6.18.62 and QEMU 11.1.3 on 19 November 2026.

A fix needs a package build and a boot test of Linux and Windows HVM qubes with networking on a live system. That work is not part of this lane.

## Duplicate check

- Tracker (`/srv/qubes-lab/tracker`, head `53a848b`): `6.6.44` appears once in a review note and in raw logs, as a version, with no statement about missing fixes.
- Lane EXP-U16 lists the stubdomain kernel version as a note and shows that XSA-544 does not reach it. It does not list XSA-522, XSA-465 or the distance to 6.6.y.
- `QubesOS/qubes-issues`: searches for "stubdom kernel update", "6.6.44 stubdom" and "stubdomain linux kernel XSA" return nothing about this.
- `QubesOS/qubes-vmm-xen-stubdom-linux`: two open PRs (#75, #51), neither updates the kernel.

## How to check on any Qubes OS 4.3 system

```
# dom0: which kernel does the stubdomain use?
rpm -q xen-hvm-stubdom-linux
file /usr/libexec/xen/boot/qemu-stubdom-linux-kernel
# today: "version 6.6.44-xen-stubdom ... Mon Mar 24 14:22:43 UTC 2025"

# dom0: does a running HVM qube's stubdomain have a frontend to its net qube?
xl network-list <qube>-dm
# the "BE" column is the domain ID of the net qube; state 4 means connected
```

## Suggested handling

Non-security under the Qubes threat model (DoS only), found by code and version analysis with no user report, so tracker-only. If it is ever raised with the maintainers, the honest title is "stubdomain kernel on 4.3 not updated since March 2025" with `[bug:low]`. The network-path lead above would need its own review before anyone claims more.
