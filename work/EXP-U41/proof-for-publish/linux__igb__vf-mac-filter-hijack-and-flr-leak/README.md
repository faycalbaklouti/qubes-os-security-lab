# Proof Record: Linux `igb` VF MAC Filter Hijack (`RAR[0]`), Sibling Interception, `CLR` Regression, and Cross-FLR Leak

- **Affected code:** `drivers/net/ethernet/intel/igb/igb_main.c` in Linux `6.18.64`, `6.18.66`, `7.3.7`, and mainline.
- **Patch:** `igb-fix-vf-mac-filter-hijack-and-reset-leak.patch` (compiled cleanly with `W=1` on `v6.18.66`; applies cleanly to `7.3.7`).
- **Environments:**
  1. **Nested Qubes OS 4.3.2 lab (before-fix live multi-qube reproduction):** QEMU 8.2.2 + KVM (`KSM on at L0, off in dom0`), emulated VT-d with snoop control, emulated Intel 82576 (`igb`) PF + 2 VFs, dom0 `kernel-6.18.64-1.qubes.fc41`, `xen-hypervisor-4.19.6-7`, `qubes-core-dom0-4.3.53-1` (qube names normalized to `qube-a`/`qube-b` in scrubbed logs).
  2. **Standalone QEMU 8.2.2 Linux `v6.18.66` (before vs after + regression):** minimal `v6.18.66` kernel with `CONFIG_PCI_IOV=y`, `CONFIG_IGB=y`, `CONFIG_IGBVF=y`, `CONFIG_MACVLAN=y`, `-machine q35 -device pcie-root-port -device igb`, static C verifier `u41_igb_verify.c`.

## Before / After Table (Linux `v6.18.66` in QEMU 8.2.2)

| Test Case | Stock `v6.18.66` (Before) | Patched `v6.18.66` (After) |
|---|---|---|
| Normal VF macvlan (`mv1`) RX (regression) | `eth1=3/3` | `eth1=3/3` |
| Deleted macvlan (`mv2`, `E1000_VF_MAC_FILTER_CLR`) | `eth1=3/3` (`RAR[2]` stuck, `invalid MAC filter` warning) | `eth1=0/3` (`RAR[2]` cleared, 0 warnings) |
| Stale `mv1` / `mv2` after VF PCIe FLR + rebind | `eth1=3/3` / `3/3` (leaked across FLR) | `eth1=0/3` / `0/3` (`RAR` cleared on FLR) |
| Rebound VF own MAC RX (regression) | `eth1=3/3` | `eth1=3/3` |
| VF macvlan with PF MAC (`RAR[0]` hijack) | `RAR[0]->vf0`; `pf=0/3`, `vf0=3/3` | `RAR[0]->pf`; `pf=3/3`, `vf0=0/3` |
| VF macvlan with sibling VF1 MAC | `RAR[1]->vf0`; `vf1=3/3`, `vf0=3/3` | rejected (`-EADDRINUSE`); `vf1=3/3`, `vf0=0/3` |
| VF primary MAC set to PF / VF1 MAC | `rc=0` / `rc=0` | `rc=-1 (EADDRNOTAVAIL)` / `rc=-1` |

## Nested Qubes OS 4.3.2 Live Reproduction Summary (Before Fix)
- **VF reuse across FLR (`nested-qubes-01-vf-reuse.log`):** `qube-a` (HVM, VF0) added `mv1`/`mv2` and deleted `mv2`. After `qube-a` stopped, `xen-pciback` ran PCIe FLR (`resetting` -> `reset done`) and Xen quarantined VF0 (`DomIO:8007`). Unconfigured, non-promiscuous `qube-b` (HVM, VF0) received `3/3` `STALE-A-MV1` and `3/3` `STALE-A-MV2` (while `STALE-A-PRIM` and `STALE-A-VLAN42` were `0/3`).
- **PF `RAR[0]` hijack & sibling interception (`nested-qubes-02-spoof-and-policy.log`):** Baseline `qube-b -> dom0 PF` delivered `3/3`. Untrusted HVM `qube-a` (`trust off`, `spoofchk on`) installed `RAR[1] -> vf0` with `qube-b`'s MAC (`3/3` `UNICAST-TO-B` intercepted) and overwrote `RAR[0]` to `vf0` (`hi=0x80045634`) with dom0 PF's MAC, cutting dom0 PF off (`PF-AFTER: 0/3`) while `qube-a` received `3/3` `TO-PF-AFTER`.

## Must-Keep-Working Regression List
- Legitimate non-colliding VF secondary unicast MAC filter (`macvlan` `mv1`): verified `3/3` RX after patch (`linux-6.18.66-patched.log`).
- Removing a VF `macvlan` (`mv2`): removes `RAR[2]` while keeping `mv1` active.
- Rebinding VF after PCIe FLR: VF gets a fresh MAC and receives `3/3` unicast frames to its own MAC.
- PF and sibling VF normal unicast RX (`pf=3/3`, `vf1=3/3`): unaffected by rejected hostile VF requests.

## Untested Scope & Caveats
- Tested on QEMU 8.2.2's emulated Intel 82576 (`-device igb`), not physical 82576 hardware.
- QEMU 8.2.2 does not emulate 82576 TX source-MAC anti-spoofing (`DTXSWC`); TX spoofing pass-through in `nested-qubes-02-spoof-and-policy.log` is an emulation limit and not claimed as a kernel bug.
- Third-arm revert verification (re-reverting patch after patched run) should be executed by the independent verification / judge lane alongside cross-family review before upstream mail submission.
