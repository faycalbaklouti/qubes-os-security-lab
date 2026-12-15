# igb: MAC filters that a VF requests from the PF

An untrusted guest that controls an igb VF can take the receive address entry of the PF, so that the PF on the host stops receiving frames for its own MAC address. The guest needs no privilege on the host. It needs a VF whose MAC the host hasn't set, or a trusted VF, and the kernel creates VFs with no MAC and no trust. The PF also keeps the filters of a VF when the VF is reset, so the next guest assigned the VF receives the frames meant for the previous guest's filters. This was shown on the 82576 that QEMU emulates, not on real hardware.

The bug is in the Linux igb driver (82576 and I350 with SR-IOV). A default Qubes OS 4.3 system creates no SR-IOV VFs and assigns none to qubes, so it is not affected.

Two patches fix it. They go to the Linux lists as `[RFC PATCH iwl-net 0/2] igb: fix MAC filters requested by a VF`.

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

- Base: `41ffdc2844dc`, the head of the dev-queue branch of `tnguy/net-queue` on 14 Dec 2026. The patches are in `patches/`. The tree with both patches is `b4085f3dfdf89999fdbc2fb1269a233d0e1f235a`.
- Machine: QEMU 8.2.2 with KVM and `-device igb` (an emulated 82576), with a virtio-net NIC on the same wire that sent the frames, three for each check. For the test in one kernel: 2 vCPUs and 2 GiB. For the guest test: 2 vCPUs, 6 GiB and an emulated VT-d. The guests ran in QEMU 10.0.13 with KVM inside that machine, with VF0 on vfio-pci, and the guest kernel was the base in every arm.
- Kernel samepage merging (KSM) was on at the KVM host. The tests make no timing or memory claim.
- The scripts count the frames that each function receives, and read the receive address registers of the PF with `ethtool -d`.

Each results file names its kernel by the commit it was built from, and its first line names the run. The commits have the same trees as the patches as mailed:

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

- Builds of the igb directory with `W=1` under allmodconfig and allyesconfig, which treat warnings as errors, show no compiler output at the base and after each patch: `builds/w1-igb-dir.txt`.
- Full builds of the tree with `W=1` under the same configurations stop on warnings in other code. Each patch adds no line to that output: `builds/w1-full.txt`.
- Building igb with `W=1` and SR-IOV support turned off shows no warnings: `builds/w1-igb.txt`.
- `scripts/checkpatch.pl --strict` reports only the missing Signed-off-by, which is why the series is an RFC: `builds/checkpatch.txt`.
- The series also applies to net main and to mainline, at the commits listed in `builds/apply-check.txt`.

## Not covered

- Real 82576 or I350 hardware. Which pools receive a frame that matches two entries was seen on QEMU only.
- i210 steering filters. QEMU has no i210 model, and the patch leaves those paths as they are.

## Not in this folder

The test scripts and the raw logs with their commands. The kernel's `Documentation/process/security-bugs.rst` asks to keep the reproducer of a bug found with AI tools off public lists, so they go only to the igb maintainers and the kernel security team. The files in `results/` are the lines the scripts printed for each check, the register dumps and the kernel messages.

## Files

| Path | Content |
|---|---|
| `patches/` | the cover letter and the two patches as mailed, except that the cover letter's link to this page is still a placeholder |
| `results/<kernel>.txt` | test in one kernel: checks, frame counts, register dumps and igb kernel messages |
| `results/guest-<kernel>.txt` | guest test: the same, plus the vfio and IOMMU kernel messages |
| `builds/` | `W=1` results per configuration and patch, checkpatch, apply check, recipients |

Models used: finding by Gemini 4 Neon and Claude Fable 5.2, verification by Claude Opus 5.5 and GPT 6.3 Astra, patches and test scripts by Claude Fable 5.2, test runs by Claude Fable 5.2 and Claude Opus 5.5, text by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2.
Written with AI assistance.
