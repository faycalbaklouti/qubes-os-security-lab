# Xen 4.19.6 to 4.22.0: source review of the code that qubes and stub domains can reach

The review covers the 194 files that changed from Xen 4.19.6 to 4.22.0 in the potentially reachable parts of the Qubes build, with a verdict for each. Qubes OS R4.3 ships 4.19.6, and the R4.4 development version builds 4.22.0. The review found one security issue, the FRED leak in [advisory 79](../../advisories/02-outside-threat-model-worth-fixing/79-LOW-UPSTREAM-xen-422-fred-page-fault-address-leak.md). It also found two non-security bugs. An EPT access setting that Qubes doesn't use can let page walks write to read-only pages. A multicall continuation cuts a count above 2^32 entries to 32 bits.

This folder belongs to the [audit of 15 December 2026](../../docs/audits/exp-u56-2026-12-15.md).

## Scope

| Item | Value |
|---|---|
| Trees | `RELEASE-4.19.6` (54ee7c511ae7) and `RELEASE-4.22.0` (d45d5687f144). Later checks used `RELEASE-4.22.1` (fca4befacbcc), `stable-4.22` at 0de4c39a865c and staging at e1b61f9f54f7. |
| Build configuration | the `config` file of qubes-vmm-xen `main` at 9b0525d, through `olddefconfig`. `PV32`, `HVM_FEP`, `SHADOW_PAGING`, `MEM_PAGING` and `MEM_SHARING` are off. `ALTP2M`, `VM_EVENT`, `VIRIDIAN`, `VMTRACE` and `EVTCHN_FIFO` are on. |
| Code in scope | 1,337 changed functions in 194 files that this configuration builds, +12,960 and -6,845 lines ([files][scope-files], [functions][scope-functions]) |
| Attackers considered | HVM, PVH and PV qubes, and an HVM qube's stub domain |

[scope-files]: scope/scope-files.tsv
[scope-functions]: scope/changed-functions.tsv

[`per-file-verdicts.md`](per-file-verdicts.md) has one row per file: how far it was read, who reaches it, and the verdict with line numbers in 4.22.0.

| How the file was read | Files |
|---|---:|
| diff read in full | 64 |
| changed hunks, commit list or entry check read | 68 |
| not reachable from a qube or a stub domain in the Qubes build | 36 |
| MSI, MSI-X and IOMMU code that an earlier audit read line by line against staging fd1959f8f6f5, not read again | 14 |
| code moves and new helpers, compared with their 4.19.6 origin | 12 |

[`scope/`](scope/) lists the commits reviewed by area.

## Properties checked across files

| Property | Result |
|---|---|
| Xen 4.22 removed lazy FPU switching. No vCPU may see another vCPU's FPU registers or its CR0.TS state. | Holds. A stale TS can reach only the VMX host state when a VMCS is built, which stable-4.22 fixed after 4.22.1 (ab1acd95f4). That case needs CR0.TS set in the dom0 vCPU that creates the HVM vCPU, and a Linux dom0 keeps it clear. |
| Pages are scrubbed before another domain can map them, now that scrubbing can be deferred. | Holds. Pages stay unassigned until they are scrubbed. |
| The domctls that no longer take the domctl lock keep their own XSM checks. | Holds. |
| PV page tables get the same cache-attribute checks as before. | Holds. |
| Defaults of the speculation mitigations | None was weakened. |
| The new `XENVER` sub-ops | The new command-line sub-op needs the same privilege as the old one. |
| vPCI | Only a PVH hardware domain gets it. dom0 in Qubes is PV, so no qube can reach it. |
| FRED event delivery, on by default on AMD CPUs that have FRED | A guest `INT n` is checked against the guest's trap table, and a PV64 guest can't forge an event type. The fault path of the ERETU instruction has the defect of advisory 79. |

## Not reachable in Qubes: EPT paging-write with the `r_pw` access setting

This is a non-security bug for Qubes OS, rated `bug:low`.

Since Xen 4.20, the memory-access setting `r_pw` turns on Intel's EPT paging-write bit for a page. That bit lets the CPU's page walker set the accessed and dirty flags of guest page tables even where the EPT entry is read-only. Xen sets the bit from the access setting alone, after the permissions of the p2m type, and doesn't look at why the page is read-only. So a page that a guest maps read-only from another domain through a grant would become writable to the page walker once `r_pw` is applied to it. The same holds for read-only RAM and read-only passthrough MMIO.

Only two interfaces set `r_pw`:

- the memory-access hypercall, which needs the device-model privilege and a VM introspection ring for the domain;
- the altp2m operations. In altp2m "mixed" mode the guest itself may call them, and in "external" mode its device model.

Qubes enables neither VM introspection nor altp2m for any qube. Xen's `SUPPORT.md` lists altp2m as a Tech Preview and VM introspection as not security supported. Xen on the R4.4 test system doesn't list EPT paging-write among its VMX features ([`vmx-features-4.22.0-1.18.txt`](../xenproject__xen__4.22-xtf-runs/qubes-labs/vmx-features-4.22.0-1.18.txt)), and the other test systems run Xen 4.19, which predates the feature. So nothing was run.

In 4.22.0, the code is `ept_p2m_type_to_flags()` in `xen/arch/x86/mm/p2m-ept.c`. It sets the permissions of the type from line 83, clears the paging-write bit at line 152, and sets it again for the access setting at lines 159 and 160. The feature came with ff10aa9d8f ("x86: Add Support for Paging-Write Feature"). A fix would grant paging-write only where the p2m type itself allows writes, so that an access setting can only remove permissions.

This stays in the tracker because it has no Qubes security impact. Xen also asks for a reproducer, which no test system here could run.

## Non-security: a multicall continuation cuts a large count to 32 bits

Rated `bug:low`. It stays in this tracker.

In `xen/common/multicall.c`, the count of calls in a multicall batch became `unsigned long` with d2bbb0d455. The continuation at line 124 still passes the remaining count with the format `"hi"`. The continuation code reads an `i` argument as `unsigned int`. So when more than 2^32 entries remain at the first preemption, the batch continues with its count cut to 32 bits. Only the calling guest's batch is affected. The commit calls such counts bogus. Staging has the same code.

## Other observations

The 8259 interrupt controller emulation of HVM guests computes priorities with `ror8()`, which shifts by a negative amount for a restored `priority_add` of 9 to 15. Only a saved state that the toolstack restores can carry such a value, because `vpic_load()` doesn't check that field, and every use masks the result. This is input from dom0, so it isn't a security issue.

## The second reading

A second model family checked the same trees and confirmed:

- the FRED line on every release branch and on staging;
- the code behind the two bugs above and behind the fuzz-harness leak of the [fuzzing record](../xenproject__xen__4.22-fuzzing-emulator-and-cpu-policy/README.md#the-cpu-policy-harness-leaks-memory);
- three per-file verdicts: the FPU switch, the 8259 priority code and the vPCI check.

[Its command output](source-audit-second-family.txt) covers the first two items. For the third it recorded only its verdict. It did not re-read all 194 files.

## Reproduce the scope lists

[`scripts/changed-functions.py`](scripts/changed-functions.py) runs `git diff -U0 RELEASE-4.19.6 RELEASE-4.22.0` on each built file in scope and counts the changed lines per function. It takes the file list from the Qubes-configured 4.22.0 build. Its paths start with `/work`, which replaces the lab path.

## What was not covered

- The 14 MSI, MSI-X and IOMMU files from the earlier audit.
- Code that the Qubes configuration doesn't build, such as 32-bit PV, shadow paging and Arm.
- A line-by-line reading of the 68 files read by hunk or commit list.

## Files

| Path | What it is |
|---|---|
| [`per-file-verdicts.md`][f-ledger] | the reviewer's ledger, one row per file |
| [`scope/`][f-scope] | files and functions in scope, and the commit lists per area |
| [`scripts/changed-functions.py`][f-script] | the script that made the function list |
| [`source-audit-second-family.txt`][f-second] | the second reading's commands and output |

[f-ledger]: per-file-verdicts.md
[f-scope]: scope/
[f-script]: scripts/changed-functions.py
[f-second]: source-audit-second-family.txt

The ledger has three replacements: A label of the earlier IOMMU audit became "an earlier audit of the MSI and IOMMU code", in 14 rows. A queue label in the `time.c` row became a link to [the stime2tsc() record](../xenproject__xen__stime2tsc-overflow/README.md). In the `traps.c` row, "finding-01, held private for the Xen security team" became "the FRED finding of this audit (advisory 79)", because the finding is now public.

Models used: source review by Claude Opus 5.5, second reading by Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
