# Proposed tracker edits from EXP-U26 (for the orchestrator; nothing here goes upstream)

No judge-queue manifest was written: the lane has no security finding, and its one hardening item is tracker-only under the qubes-devel steer (code analysis, no user report).

## 1. Advisory `02-outside-threat-model-worth-fixing/45-...` (xenoprof row, patch `0003`)

Add after the existing "build Xen with `CONFIG_XENOPROF=n`" advice:

> Lane EXP-U26 found two more reasons, both without security impact. Any PV domain, including a device-model stubdomain, can still get a xenoprof buffer and the global PMU-ownership flag (`XENOPROF_get_buffer`, `rc=0` from an unprivileged PV domU). On Intel hosts where Xen's oprofile code initialises, HVM and PVH qubes' reads of `IA32_PERFEVTSEL4..7` go through xenoprof's passive-domain hook instead of the normal MSR path (seen on bare metal: reads return 0 instead of `#GP`). The one-line `config` change was booted in a nested Qubes OS 4.3.2 lab: `xenoprof_op` disappears and the XTF regression set and stubdomain-backed HVM qubes behave as on stock. Proof: `proofs/<EXP-U26 folder>/README.md` (from the lane's `finding-01/`).

## 2. `docs/uncovered-territories-coverage-2026-12-12.md`, table 2 (surfaces that held up)

| U26 | Xen 4.19.6-7 (Qubes R4.3): PV-only hypercalls a device-model stubdomain reaches; xenoprof; vMCE; compat, multicall and dispatch | stubdomain (PV) to Xen; HVM/PVH qube to Xen (vMCE MSRs) | PV trap/callback/descriptor/debug-register/segment code, PV MMU (`mm.c` PTE validation, type machinery, `mmu_update`, `mmuext_op`, `update_va_mapping*`), PV grant mappings, `physdev_op` and its IRQ permission checks, xenoprof (XSA-313 fixes present), vMCE MSRs and the `mca` gate, compat/multicall paths. Gates checked live on the shipped binary with an XTF probe acting as an unprivileged PV domain and as a stubdomain of a paused target (`XEN_DOMCTL_set_target`). |

## 3. Coverage ledger

Add EXP-U26's `covered-clean.md` next to `s1b-xen-deep-subsystems-coverage.md` in `verification/verified-patches/saturation/coverage-ledgers/` (it closes the "PV-only hypercalls are in no record" gap in the next-phase plan, row 2), with its "not covered" list (`arch/x86/msi.c` remains unreviewed).
