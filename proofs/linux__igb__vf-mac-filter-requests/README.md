# igb: MAC filters that a VF requests from the PF

An untrusted guest that controls an igb VF can take the receive address entry of the PF, so that the PF on the host stops receiving frames for its own MAC address. The guest needs no privilege on the host. It needs a VF whose MAC the host hasn't set, or a trusted VF, and the kernel creates VFs with no MAC and no trust. The PF also keeps the filters of a VF when the VF is reset, so the next guest assigned the VF receives the frames meant for the previous guest's filters. This was shown on the 82576 that QEMU emulates, not on real hardware.

The bug is in the Linux igb driver (82576 and I350 with SR-IOV). A default Qubes OS 4.3 system creates no SR-IOV VFs and assigns none to qubes, so it is not affected.

Two patches fix it. They go to the Linux lists as `[RFC PATCH iwl-net 0/2] igb: fix MAC filters requested by a VF`. AI agents wrote and tested them, and models of other families reviewed them. No person has reviewed them. The finding and an earlier reproducer have been public since 15 Dec, in [advisory 69-LOW-OPTIN](../../advisories/02-outside-threat-model-worth-fixing/69-LOW-OPTIN-linux-igb-vf-mac-filter-takeover-and-reset-leak.md) and [its proof folder](../linux__igb__vf-mac-filter-takeover-and-reset-leak/README.md).

## Result with the VF in a guest

VF0 went to a KVM guest through vfio-pci, and the guest drove it with igbvf on the unpatched kernel. After the first guest was killed, a second guest got the same VF. Each cell is the number of passed checks in a group: "reset" holds the checks of patch 1, "owner" those of patch 2, and "keep" what must work on every kernel.

| Host kernel | keep | reset | owner |
|---|---|---|---|
| net-queue dev-queue `41ffdc2844dc` (7.4.0-rc6) | 6/6 | 0/4 | 0/2 |
| with patch 1 | 6/6 | 4/4 | 0/2 |
| with patches 1 and 2 | 6/6 | 4/4 | 2/2 |
| series reverted (same tree as the first row) | 6/6 | 0/4 | 0/2 |

Before the series, receive address register 0 points to the VF while the guest holds a filter for the PF address. The PF gets none of three frames sent to its address, and after the guest is gone the next guest gets the frames for the old filters (`results/guest-base.txt`):

```text
CHECK owner pf-entry-stays-with-pf                       FAIL  entry 0: 52:54:00:12:34:56 -> vf0
CHECK owner pf-still-receives-its-address                FAIL  pf=0/3 guest=3/3
CHECK reset next-guest-gets-no-frames-for-old-filter     FAIL  pf=0/3 guest=3/3
```

With the series the PF keeps its entry, and the next guest gets nothing for the old filters (`results/guest-series.txt`):

```text
CHECK owner pf-entry-stays-with-pf                       PASS  entry 0: 52:54:00:12:34:56 -> pf
CHECK owner pf-still-receives-its-address                PASS  pf=3/3 guest=3/3
CHECK reset next-guest-gets-no-frames-for-old-filter     PASS  pf=3/3 guest=0/3
```

The emulated 82576 delivers a frame to every pool that has an entry for its address, so the guest still gets the frames for the PF address while it holds its filter. The series doesn't change that: a trusted VF, or one whose MAC the host hasn't set, may ask for any address, as it may choose its own MAC. Setting a MAC for the VF on the host and leaving trust off makes the PF reject such requests (`ip link set <pf> vf <n> mac <address>`).

## Result with the PF and the VFs in one kernel

A second test drives the PF and both VFs in one kernel and covers more cases: a filter of the other VF, a PF macvlan address, a full table, unbind and FLR. The group "clear" tests the request of a VF to clear its filters, which the PF has rejected since commit 584af82154f5. That bug has no security impact once patch 1 is in, so the series doesn't fix it, and the group fails on every kernel.

| Kernel | keep | reset | owner | clear |
|---|---|---|---|---|
| net-queue dev-queue `41ffdc2844dc` (7.4.0-rc6) | 25/25 | 0/6 | 0/11 | 0/5 |
| with patch 1 | 25/25 | 6/6 | 0/11 | 0/5 |
| with patches 1 and 2 | 25/25 | 6/6 | 11/11 | 0/5 |
| series reverted (same tree as the first row) | 25/25 | 0/6 | 0/11 | 0/5 |

## What ran

- Base: `41ffdc2844dc`, the head of the dev-queue branch of `tnguy/net-queue` on 14 Dec 2026. The tested tree with both patches is `b4085f3dfdf8`.
- The mailed patches in `patches/` carry the same two diffs on the rebased 17 Dec head, `78bbcc7d51cb`. On that head their tree is `0a534dfe095d909bf8a0df2c1a1262d1a93bdb39`. `igb_main.c`, the only file they change, is identical on both heads. The igb driver differs from the tested one only in its AF_XDP zero-copy code, by one `memcpy()` length (`builds/rebase.txt`). The tests were not run again on the new head.
- Machine: QEMU 8.2.2 with KVM and `-device igb` (an emulated 82576), with a virtio-net NIC on the same wire that sent the frames, three for each check. For the test in one kernel: 2 vCPUs and 2 GiB. For the guest test: 2 vCPUs, 6 GiB and an emulated VT-d. The guests ran in QEMU 10.0.13 with KVM inside that machine, with VF0 on vfio-pci, and the guest kernel was the base in every arm.
- Kernel samepage merging (KSM) was on at the KVM host. The tests make no timing or memory claim.
- The scripts count the frames that each function receives, and read the receive address registers of the PF with `ethtool -d`.

Each results file names its kernel by the commit it was built from, and its first line names the run.

| Run | First line | Kernel commit | Tree |
|---|---|---|---|
| base | `arm=stock` | `41ffdc2844dc` | `f79217652c3d` |
| patch 1 | `arm=p1` | `64bfbfa1b2c1` | `0e4187d932ff` |
| patches 1 and 2 | `arm=p13` | `c7669aaae5cc` | `b4085f3dfdf8` |
| series reverted | `arm=reverted` | `d816714a730c` | `f79217652c3d` |

## What must keep working

The group "keep" passed on every kernel:

- a guest brings the VF up, receives frames for its own MAC and for its filter, and sends frames
- the next guest that gets the VF does the same
- a VF adds two filters and both receive
- a VF gets its filter back after it goes down and up, and after the PF goes down and up
- a VF changes its own MAC, and one VF takes the old MAC of another after an FLR
- a host-set MAC on an untrusted VF: filter requests are rejected, and a trusted VF can add one
- a VF filter works again once receive address registers are free
- IP traffic (ping) between the peer, the PF, a PF macvlan and both VFs, each in its own network namespace

## Builds and checks

- On the new head, `78bbcc7d51cb`, builds of the igb directory with `W=1` show no compiler output before and after the series. They ran under allmodconfig, which treats warnings as errors, and under x86_64 defconfig with SR-IOV support off: `builds/w1-igb-dir-78bbcc7d51cb.txt`.
- On the tested base, builds of the igb directory with `W=1` under allmodconfig and allyesconfig show no compiler output at the base and after each patch: `builds/w1-igb-dir.txt`.
- Full builds of the tree with `W=1` on the tested base stop on warnings in other code. Each patch adds no line to that output: `builds/w1-full.txt`.
- `scripts/checkpatch.pl --strict` reports only the missing Signed-off-by: `builds/checkpatch.txt`.
- The series applies with `git am` to the new head, to net main, to net-next and to mainline, at the commits listed in `builds/apply-check.txt`.

## Test scripts

The test scripts are in `scripts/`. Only a header comment in `igb_vf_filter_test.py` changed after testing. `igb_vf_filter_test.py` drives the PF and two VFs in one kernel. `igb_vf_guest_test.py` repeats the main cases with VF0 passed through to a KVM guest with vfio-pci, and it imports the first script. `guest_init.py` runs in each guest. Each script prints one CHECK line per expectation and exits with the number of failed checks. `results/` contains their output without the commands.

The scripts need root, Python 3, iproute2, ethtool, ping and dmesg, an igb port with SR-IOV whose VFs igbvf drives in the same kernel, and a second NIC on the same wire. They use the first virtio_net device as the second NIC. The kernel was x86_64 defconfig with IGB, IGBVF, PCI_IOV, MACVLAN, VLAN_8021Q, PACKET, VIRTIO_NET, NET_NS, DEVTMPFS and BLK_DEV_INITRD built in. It ran from a small initramfs whose shell init mounted `/proc`, `/sys`, `/dev`, `/tmp` and `/run` first:

```sh
qemu-system-x86_64 -machine q35,accel=kvm -cpu host -m 2048 -smp 2 \
  -nodefaults -display none -serial stdio -no-reboot \
  -kernel bzImage -initrd initramfs.cpio.gz \
  -append "console=ttyS0 panic=-1 loglevel=4" \
  -device pcie-root-port,id=rp1,chassis=1,slot=1 \
  -netdev socket,id=wire,udp=127.0.0.1:47411,localaddr=127.0.0.1:47412 \
  -device igb,netdev=wire,bus=rp1,mac=52:54:00:12:34:56 \
  -netdev socket,id=peer,udp=127.0.0.1:47412,localaddr=127.0.0.1:47411 \
  -device virtio-net-pci,netdev=peer,mac=52:54:00:ee:00:01
```

For the guest test, the host kernel also has KVM, KVM_INTEL, INTEL_IOMMU, IRQ_REMAP, VFIO_PCI and VFIO_IOMMU_TYPE1, and its initramfs has `qemu-system-x86_64` with the guest kernel and initramfs under `/guest`. That machine got an emulated IOMMU and the same five `-device` and `-netdev` options:

```sh
APPEND="console=ttyS0 panic=-1 loglevel=4 intel_iommu=on"
APPEND="$APPEND vfio_iommu_type1.allow_unsafe_interrupts=1"
qemu-system-x86_64 -machine q35,accel=kvm,kernel-irqchip=split \
  -cpu host -m 6144 -smp 2 -nodefaults -display none -serial stdio \
  -no-reboot -kernel bzImage -initrd initramfs.cpio.gz \
  -append "$APPEND" -device intel-iommu,intremap=on \
  ...  # then the same five -device and -netdev options as above
```

## Not covered

- Real 82576 or I350 hardware. Which pools receive a frame that matches two entries was seen on QEMU only.
- i210 steering filters. QEMU has no i210 model, and the patch leaves those paths as they are.

## Files

| Path | Content |
|---|---|
| `patches/` | the cover letter and the two patches as mailed, except that the cover letter's link to this page is still a placeholder |
| `scripts/` | the three test scripts |
| `results/<kernel>.txt` | test in one kernel: checks, frame counts, register dumps and igb kernel messages |
| `results/guest-<kernel>.txt` | guest test: the same, plus the vfio and IOMMU kernel messages |
| `builds/` | `W=1` results per configuration and patch, the rebase check, checkpatch, apply check, recipients |

Models used: finding by Gemini 4 Neon and Claude Fable 5.2, verification by Claude Opus 5.5 and GPT 6.3 Astra, patches and test scripts by Claude Fable 5.2, test runs by Claude Fable 5.2 and Claude Opus 5.5, rebase and builds of 17 Dec by Claude Opus 5.5, text by Claude Opus 5.5 and Claude Fable 5.2, review of the patches and the text by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, with Claude Opus 5.5 and Claude Fable 5.2 in some rounds.
Written with AI assistance.
