# igb: a VF can take the PF's unicast traffic, and its MAC filters outlive a VF reset

A guest that is given an igb virtual function (Intel 82576 or I350) can ask the host driver to add a MAC filter for the address of the host PF. The driver then moves the receive entry of the PF to the pool of the guest, and the PF stops receiving its unicast traffic. A request for the address of another VF makes the guest receive copies of the unicast frames of that VF. The driver never removes filters a guest added, not on its own clear request and not on a VF reset. The next guest that gets the VF receives traffic for them.

The bug needs the default VF settings: trust off and no MAC set by the administrator. Setting a MAC for each VF on the host with `ip link set <pf> vf N mac <addr>` blocks the requests today. The T5 row below shows that.

## Is it a security issue?

- Attacker: a guest with an igb VF passed through, running any driver (here the stock igbvf driver plus `ip link add ... type macvlan`).
- Boundary: guest to host. The guest changes the receive filters of the host PF, takes the unicast traffic of the host on that port, and receives unicast meant for the VFs of other guests.
- Precondition: the host enabled SR-IOV on igb and left the VF's MAC unset (the default).
- Shown: on QEMU 8.2.2's emulated 82576, with stock Linux v6.18.66 and v7.4-rc7. Not shown: real 82576 or I350 hardware.

Qubes OS 4.3 doesn't support SR-IOV, and dom0 hides network cards by default, so the bug doesn't reach a default Qubes system. It matters for Linux hosts that give igb VFs to untrusted guests, and for Qubes only with a manual SR-IOV setup or the open qubes-core-admin#1013.

## Setup

One q35 KVM guest with 2 vCPUs and 2 GiB holds the igb PF and two VFs bound to igbvf. A virtio-net card on the same emulated wire is the outside peer. Each probe sends 3 frames from the peer to one destination MAC and counts what each interface receives with AF_PACKET sockets. The test reads the RAR table with `ethtool -d <pf> raw on`. The guest test is `u41ver_test.py`. The QEMU command line is in `run-arms.sh`.

| Arm | Kernel |
|---|---|
| v6.18.66-stock | v6.18.66 (kernel.org tarball, sha256 checked), x86_64 defconfig + igb/igbvf |
| mainline-stock | v7.4-rc7 (0c2bc7e77f8a) |
| mainline-refpatch | v7.4-rc7 + the finder's reference patch (not the patch to be sent) |
| mainline-reverted | v7.4-rc7 after reverting that patch and rebuilding the same tree |

## Results (frames received out of 3)

| Probe | v6.18.66 | v7.4-rc7 | reverted | ref. patch |
|---|---|---|---|---|
| T1 PF MAC after VF0 adds a filter for it | PF 0, VF0 3 | PF 0, VF0 3 | PF 0, VF0 3 | PF 3, VF0 0 |
| T1 same, after VF0 deletes the filter | PF 0, VF0 3 | PF 0, VF0 3 | PF 0, VF0 3 | PF 3, VF0 0 |
| T2 VF1 MAC after VF0 adds a filter for it | VF1 3, VF0 3 | VF1 3, VF0 3 | VF1 3, VF0 3 | VF1 3, VF0 0 |
| T4 VF0 filter after `ip link del` | 3 | 3 | 3 | 0 |
| T4 old VF0 filters after unbind, FLR, rebind | 3 | 3 | 3 | 0 |
| T4 new tenant's own MAC | 3 | 3 | 3 | 3 |
| T5 PF MAC with an admin MAC set on VF0 | PF 3, VF0 0 | PF 3, VF0 0 | PF 3, VF0 0 | PF 3, VF0 0 |

The RAR dumps show the mechanism. After T1 on stock kernels, entry 0 still holds the PF address but its pool select points to VF0, `[0]=52:54:00:12:34:56->vf0(RAH=0x80045634)`. With the patch it stays `->pf(RAH=0x80105634)`. After the FLR, the stock kernels still list both of the old tenant's filters (`[1]=02:41:aa:00:00:11->vf0`, `[2]=02:41:aa:00:00:12->vf0`). The kernel log shows every clear request rejected with `VF 0 attempted to set invalid MAC filter`.

The FLR really ran: the reset method of VF0 was `flr`, and the reset write succeeded in every arm.

## What this does not show

- Real hardware. The PF case writes a single RAR entry with a new pool select, which the datasheet defines. Nobody ran it on silicon. The VF1 case depends on how the NIC delivers a frame that matches two RAR entries in different pools. QEMU delivers it to both.
- Any Qubes OS configuration (see above).

## Files

Each `run-<arm>.log` holds the full serial console of one arm, with probe lines, RAR dumps and the kernel log. `u41ver_test.py` is the guest test, and `run-arms.sh` builds the initramfs and starts QEMU.

Models used: finding by Gemini 4 Neon and Claude Fable 5.2, verification by Claude Opus 5.5 and Claude Fable 5.2, text by Claude Fable 5.2.

Written with AI assistance.
