# B1 revision decisions, 22 December 2026

The December 21 source directory already contained a second pass.
It corrected the Intel gate and identified a type check missing from
the review. The old Qubes filing plan still appeared in all four files.
This revision uses the second pass as its baseline.

## Decisions

| Record | Resolution |
|---|---|
| X44-0053-01 | Accept the VMX correction. `apicv=0` doesn't remove APIC-access virtualisation. The gate is an emulated xAPIC page on AMD, nested AMD SVM or nested Intel with the capability masked by L0. |
| X44-0130-02 | Keep advisory 45 as the existing record. Its dom0 run is not guest evidence. Both log rows point to the revised fact sheet. |
| S3, rows 60 and 61 | Apply the 21 December restriction. No Qubes ticket for log spam or DoS alone. Retain `tracker-note` until guest evidence permits the conditional `xen-security` route. Remove the filing instructions, title and proof placeholder. |
| X44-0216-03 | Accept guest control of exit 6 and Step 1 YES. No stub-domain compromise is needed. Step 3 is NO because libvirt destroys the guest after the failure. One small saved configuration can leak per admin-initiated start. |
| X44-0159-01 | Keep the mixed V-001B-01 record and link the clean XV-017 verification, 88/88 Claude Opus 5.5 turns. No separate finding. |

## Why the PVH qualification matters

The review says any unprivileged PVH or HVM guest can reach exit 6.
Both can own the Xenstore node, but the saved configuration must be HVM.
The only caller checks the type **before** the copy:

| `tools/libs/light/` | r44 | r43 |
|---|---|---|
| `libxl_types.idl`: HVM = 1, PVH = 3 | 85, 87 | 84, 86 |
| `libxl_internal.c`: load saved configuration from JSON | 516-540 | 518-542 |
| `libxl_domain.c`: separate HVM and PVH branches during retrieval | 2528-2540 | 2537-2553 |
| `libxl_create.c`: reject a non-HVM build type with `ERROR_INVAL` | 2480 | 2502 |
| Same file: call `do_domain_soft_reset()` only after that check | 2482 | 2504 |

Libvirt passes the retrieved configuration to libxl. Handling the
shutdown event for both types doesn't bypass the libxl check.
The [triage](TRIAGE.md) records both the node permissions and the
failure branches in libvirt 10.5.0 and 12.8.0. The HVM qualification
doesn't change the grade, policy answer, lab decision or route.

## Inputs and scope

- [B1](../XEN-WAVE-TRIAGE-B1-20261221/SUMMARY.md), including its
  second-pass answers, historical searches and seven-tree comparison.
- [B1-REV](../XEN-WAVE-TRIAGE-B1-REV-20261221/REVIEW.md), read in full.
- [S3 plan](../XEN-DEVEL-PLAN-FIX2-SOL/REPORTS.md), revised 22 December.
  This lane follows the stricter instruction to keep source-only cases
  in the tracker rather than send a source-only report.

The TSV retains the B1 header, order and ten decisions. Only the four
named rows differ. The narrative points to the original search record
instead of treating it as a new search. No source repository changed.

Written with AI assistance: GPT-6.3 Astra compared the supplied records with the pinned trees and wrote these internal notes without manual testing.
