# igb: a guest with a VF can take the host's unicast traffic, and its MAC filters survive a VF reset

An untrusted guest that controls an igb virtual function (VF) can take the unicast traffic of the host, and its MAC filters outlive a reset of the VF. In the four runs recorded here, VF0 stood in for that guest, because one kernel drove the physical function (PF) and both VFs. With the default VF settings, VF0 moved the receive entry of the PF to itself on both stock kernels and on the reverted build. On those builds the PF then received none of the frames sent to it. On the same builds VF0 also received copies of frames sent to the other VF. With the reference patch the PF kept its traffic, and VF0 got no copies. The runs used an Intel 82576 emulated by QEMU 8.2.2, with stock Linux v6.18.66 and v7.4-rc7, and no real hardware. A separate HVM qube showed the takeover across a real guest boundary on a nested Qubes OS system, in the [Qubes OS reset path proof](../QubesOS__qubes-linux-kernel__sriov-vf-reuse-and-pciback-checks/README.md).

## Why it is a security issue

The VF needs no extra rights: trust stays off and spoof checking stays on. The host must have SR-IOV enabled on the card and no MAC address set for the VF, which is the default. A guest that holds such a VF can take traffic meant for the host. Here the PF received 0 of 3 frames sent to its own MAC address, while VF0 received all 3. The filters of VF0 also kept working after a function-level reset (FLR) and a driver rebind.

A default Qubes OS system is not affected. Qubes OS 4.3 doesn't support SR-IOV, and in a default install the network cards belong to `sys-net`, so dom0 doesn't drive them. The bug matters for Linux hosts that pass igb VFs to untrusted guests. On Qubes OS it matters only after an administrator binds the card to igb in dom0 and enables VFs. The open pull request [QubesOS/qubes-core-admin#1013](https://github.com/QubesOS/qubes-core-admin/pull/1013) would then automate the assignment of free VFs to disposables. The [Qubes OS reset path proof](../QubesOS__qubes-linux-kernel__sriov-vf-reuse-and-pciback-checks/README.md) also shows the filter leak on a nested Qubes OS 4.3.2 system, through xen-pciback and the Xen quarantine. The advisory is [69-LOW-OPTIN](../../advisories/02-outside-threat-model-worth-fixing/69-LOW-OPTIN-linux-igb-vf-mac-filter-takeover-and-reset-leak.md).

## Results

Each probe sends 3 frames from a peer on the wire to one destination MAC address and counts what each interface receives. In the logs the PF is `eth1`, and VF0, which stands in for the attacking guest, is `eth2`. VF1 is `eth3`. "Patched" is v7.4-rc7 with the reference patch, and "Reverted" is the same tree after the patch was reverted.

| Probe (frames of 3) | v6.18.66 | v7.4-rc7 | Patched | Reverted |
|---|---|---|---|---|
| T1: VF0 filter for the PF address | PF 0, VF0 3 | PF 0, VF0 3 | PF 3, VF0 0 | PF 0, VF0 3 |
| T1: after VF0 asks to delete it | PF 0, VF0 3 | PF 0, VF0 3 | PF 3, VF0 0 | PF 0, VF0 3 |
| T2: VF0 filter for the VF1 address | VF1 3, VF0 3 | VF1 3, VF0 3 | VF1 3, VF0 0 | VF1 3, VF0 3 |
| T4: filter that VF0 asked to delete | 3 | 3 | 0 | 3 |
| T4: two old VF0 filters after FLR and rebind | 3, 3 | 3, 3 | 0, 0 | 3, 3 |
| T4: own address of the new tenant | 3 | 3 | 3 | 3 |
| T5: PF address, host set a MAC address for VF0 | PF 3, VF0 0 | PF 3, VF0 0 | PF 3, VF0 0 | PF 3, VF0 0 |

The receive address dumps show the cause. After T1 on the stock kernels, entry 0 still holds the PF address, but its pool select points at VF0:

```text
RAR after-hjpf             [0]=52:54:00:12:34:56->vf0(RAH=0x80045634)
PROBE T1-pf-after-hijack       dst=52:54:00:12:34:56  eth1=0/3  eth2=3/3
```

With the reference patch the entry stays with the PF (`->pf(RAH=0x80105634)`). After the FLR, the stock kernels still list both filters of the old tenant, for 02:41:aa:00:00:11 and 02:41:aa:00:00:12. The reset did run: the reset method of VF0 was `flr`, and each log has `ENV vf0 reset written: ok`. On the stock kernels the PF logged `VF 0 attempted to set invalid MAC filter` for each clear request, so VF0 couldn't even remove its own filters.

In T2, on the two stock kernels and the reverted build, both VFs received the frames. QEMU delivers a frame that matches two receive entries to both pools. A real card may behave differently.

In T5 the host set a MAC address for VF0 first. The PF then kept its traffic, and the kernel log has `VF 0 requested MAC filter but is administratively denied`. T5 starts from freshly created VFs, so it says nothing about filters added before the MAC address was set. In T3, VF0 sets its own MAC address to the PF address and then to the VF1 address. T3 ran after T1 and T2 had already moved entry 0, so it shows nothing on its own and isn't in the table.

## Setup

The emulated card sits in one q35 KVM virtual machine with 2 vCPUs and 2 GiB of memory. A single kernel in it drives the PF with igb and two VFs with igbvf. A virtio-net card on the same emulated wire is the peer, so every test frame passes the receive filters of the card like LAN traffic. The test, [`igb_vf_filter_test.py`](igb_vf_filter_test.py), runs inside that machine. It uses `ip`, `ethtool -d` for the receive address table, and packet sockets. The KVM host had KSM on, as `ksm_run=1` in every log shows. KSM can change timing and memory figures, but not frame counts or register values.

| Part | Version |
|---|---|
| QEMU | 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.20) with `-device igb` |
| v6.18.66 | kernel.org tarball, checked against `sha256sums.asc` |
| v7.4-rc7 | torvalds/linux at 0c2bc7e77f8a, cloned on 14 December 2026 |
| Kernel config | x86_64 defconfig plus the fragment in `build-kernels.sh` |
| Guest userland | Debian trixie: iproute2 6.15.0-1, ethtool 1:6.14.2-1, python3 3.13.5-1 |

The third run used [`reference-patch-not-for-upstream.patch`](reference-patch-not-for-upstream.patch), which the first audit pass wrote. The build log shows the applied diff with 67 insertions and 18 deletions in `igb_main.c`, the size of that patch. After the revert, `igb_main.c` had the same hash as in the stock tree. The patch refuses filters and MAC addresses that the PF or another pool already uses, lets clear requests through, and clears the filters of a VF on reset. The effects went away with the reference patch and came back after the revert. The patch is not meant for upstream.

## Check added for publication

The "Am I affected?" loop from the advisory ran on a Qubes OS 4.3.2 test dom0 that has no igb card. The igb driver wasn't loaded there, and the loop printed nothing: [`igb-self-check-on-test-dom0.log`](igb-self-check-on-test-dom0.log).

## How the tests were run

These are the scripts used for the runs, with the substitutions listed below. They are a record, not a turnkey reproduction. They expect an x86_64 Linux host with KVM, QEMU with the `igb` device, podman, a kernel build environment and passwordless `sudo` for QEMU. They keep everything under one work directory, `R=/srv/work/sriov-verify`, set at the top of each script.

1. Copy the guest test and the reference patch from this folder into `$R/scripts/`.
2. [`build-kernels.sh`](build-kernels.sh) downloads and checks v6.18.66, clones the mainline head of the day and builds both kernels. These runs used mainline at 0c2bc7e77f8a, so check out that commit to repeat them.
3. [`build-rootfs.sh`](build-rootfs.sh) builds the Debian trixie userland in a podman container. It first removes a container named `sriov-verify-rootfs` and an older copy of the userland under `$R`.
4. [`build-refpatch-and-first-run.sh`](build-refpatch-and-first-run.sh) applies the reference patch, builds, reverts it and builds again. Its own test run failed on all four kernels, because that initramfs had no `PATH` for `ethtool`.
5. [`run-arms.sh`](run-arms.sh) rebuilds the initramfs with a `PATH` and runs the four kernels. Each run writes one log.

## What this doesn't show

- Real 82576 or I350 hardware. The PF case is one receive address register whose pool select the driver rewrites, so a real card probably behaves the same. No run used one.
- How a real card delivers a frame that matches two receive entries, which is the VF1 case.
- Separate guests. One kernel drove the PF and both VFs, so VF0 only stands in for a guest. A repeat of these runs with a separate guest is missing. The runs on the nested Qubes OS system used separate qubes.
- Any Qubes OS setup. The Qubes OS reset path proof covers that.

## Files

- [`run-v6.18.66-stock.log`](run-v6.18.66-stock.log), [`run-mainline-stock.log`](run-mainline-stock.log): serial console of the two stock runs, with probes, receive address dumps and the kernel log
- [`run-mainline-refpatch.log`](run-mainline-refpatch.log), [`run-mainline-reverted.log`](run-mainline-reverted.log): the same for the patched and the reverted run
- [`igb_vf_filter_test.py`](igb_vf_filter_test.py): the test that runs inside the virtual machine
- [`build-kernels.sh`](build-kernels.sh), [`build-kernels.log`](build-kernels.log): kernel download, checksum and build
- [`build-rootfs.sh`](build-rootfs.sh), [`build-rootfs.log`](build-rootfs.log): guest userland
- [`build-refpatch-and-first-run.sh`](build-refpatch-and-first-run.sh), [`build-refpatch-and-first-run.log`](build-refpatch-and-first-run.log): reference patch build, revert check and the failed first run
- [`run-arms.sh`](run-arms.sh): the four runs used above
- [`reference-patch-not-for-upstream.patch`](reference-patch-not-for-upstream.patch): the reference patch
- [`igb-self-check-on-test-dom0.sh`](igb-self-check-on-test-dom0.sh), [`igb-self-check-on-test-dom0.log`](igb-self-check-on-test-dom0.log): the check added for publication

Before publication the run files changed in these ways only. The logs already had `lab-host` in place of the name of the build host when this audit copied them. This audit replaced the names of internal work directories, and the name of the build host in the top comments of two scripts. It renamed the test script, the build scripts and three build logs, and changed the comment line at the top of the three files that have one to match. Inside the files, five more names were replaced to match: the completion marker of the test, its frame label prefix, the name of the kernel config fragment, the container name and the patch file name. All other bytes are as recorded.

Models used: finding by Gemini 4 Neon and Claude Fable 5.2, reference patch by Gemini 4 Neon, verification by Claude Opus 5.5, GPT 6.3 Astra and Claude Fable 5.2, self-check by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5, text by Claude Opus 5.5, Claude Fable 5.2 and Claude Fable 5.1.

Written with AI assistance.
