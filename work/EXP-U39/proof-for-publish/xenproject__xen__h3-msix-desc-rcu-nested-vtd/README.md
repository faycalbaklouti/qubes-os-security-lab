# End-to-end nested VT-d verification of RCU freeing for MSI descriptors

A malicious HVM guest with two or more vCPUs can race Xen's immediate MSI-X descriptor free across the guest-to-hypervisor boundary. The guest controls MSI-X enable toggles and concurrent table reads on default Qubes OS 4.3 net and USB qubes. When a guest or stubdomain unmaps a vector, Xen unlinks and frees the descriptor while concurrent vCPUs walk the list under an RCU read lock only. On nested Xen 4.19.6-7 debug and release builds, we showed that the RCU patch passes 15,000 stubdomain map/unmap cycles and 2,900 guest toggles with zero regressions. Uninstrumented stock did not hit the narrow race window in nested KVM.

Source inspection confirms the race exists in Xen 4.19.6-7 and upstream Xen staging commit `fd1959f8f6f5`. This record proves functional correctness and zero regressions for the RCU patch rather than a live stock crash.

## Versions and environment

Tested on Xen 4.19.6 with the Qubes OS 4.3 patch queue (`4.19.6-7`). The same code is present on upstream Xen staging commit `fd1959f8f6f5`. Runs executed in nested Xen under QEMU Q35 KVM with emulated Intel VT-d.

| Build | `xen.gz` SHA-256 prefix |
|---|---|
| Stock debug | `6bc2bba551efb759` |
| Stock release | `bb132c07281e3084` |
| Patched debug | `363ab09110edc3ad` |
| Patched release | `9a193be6fd3c96b9` |

## Test matrix

| Workload | Stock debug and release | Patched debug and release |
|---|---|---|
| Direct stubdom map/unmap loop vs 3-AP table reads | 15,000/15,000 cycles, no panic | 15,000/15,000 cycles, no panic |
| Guest-driven MSI-X toggle + mask/unmask writes | 2,900 toggles, 240k+ reads, 4k+ writes, pass | 2,900 toggles, 240k+ reads, 4k+ writes, pass |
| Destroy mid-hammer (10x) and under ping flood (4x) | completed, no Xen panic | completed, no Xen panic |
| Repeated assign/deassign (6x) | 6/6 pass | 6/6 pass |
| Normal Linux HVM `e1000e` MSI-X network smoke | 3 MSI-X vectors, 0% ping loss | 3 MSI-X vectors, 0% ping loss |

## Must keep working

- Linux HVM network passthrough works with 3 MSI-X vectors and 0% ping loss on debug and release builds (`traces/07-regression-patched-debug.log` and `traces/08-regression-patched-release.log`).
- Repeated PCI assign/deassign and domain teardown under interrupt load complete cleanly.

## What was not covered

Uninstrumented stock Xen did not hit the narrow nanosecond window between `list_del()` and `xfree()` in nested KVM. Reproducing a live stock crash would require a fault-injection delay or bare-metal contention. We did not run on bare-metal VT-d silicon.

## Files

- `traces/01-stock-debug-race.log` through `traces/04-patched-release-race.log`
- `traces/05-stock-debug-destroy-stress.log` and `traces/06-patched-debug-destroy-stress.log`
- `traces/07-regression-patched-debug.log` and `traces/08-regression-patched-release.log`
- `poc/msix-race-main.c` and `poc/h3-hammer-main.c`
- `patch/0001-x86-msi-free-MSI-descriptors-via-RCU-H3-C1.patch`

Models used: analysis and prototype patches by Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, and Claude Opus 5.5, verification by Gemini 4 Neon and Claude Opus 5.5, text by Claude Opus 5.5.
Written with AI assistance.
