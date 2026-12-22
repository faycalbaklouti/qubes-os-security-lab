# REV2 corrections, 22 December 2026

All five blockers and four cleanups are resolved in the internal plan. S1 is a receipt and S2 is a queue record. Neither needs another mail.

## Blocking changes

1. [x] Complete the security records. All eight sections now give the recipient, empty Cc, rows, code, commit subjects, affected branches, evidence and state. All 11 corresponding rows have explicit To and Cc columns. The first 15 columns retain their positions. Rows 57 and 58 share S1. Rows 60 and 61 have separate commits under S3. Rows 68 and 31 share S8. S7 identifies its own msg00880 and both related item 23 messages separately.

   | Report | Rows | History checked in xen.git | Scope |
   |---|---|---|---|
   | S1 | 57, 58 | c7b091601998, shared definition | 4.17 to 4.22 and staging |
   | S2 | 59 | abf5fb62f73d | 4.17 to 4.22 and staging |
   | S3 | 60, 61 | 7242e0dc2c6c, b8a7efe8528a | 4.17 to 4.22 and staging |
   | S4 | 62 | 8eb223559992 | 4.17 to 4.22 and staging |
   | S5 | 63 | ccfe4e08455f | 4.17 to 4.22 and staging |
   | S6 | 64 | 496306324d8d, plus cdbcfd5d0552 on 4.22 and staging | 4.17 to 4.22 and staging |
   | S7 | 65 | 0d4a8ec7a93f, f2bebf72c4d5 | 4.17 to 4.22 and staging |
   | S8 | 68, 31 | 84f04d8f0dbf, e850049bbc83 | 4.17 to 4.21 only. 38492dc098a1 switches to system liblz4. |

   S1's commit moved an existing definition. It does not establish the earliest affected release. For S3, staging blame confirms `vlapic.c:513` and `compat/memory.c:202`. The latter commit has a 3.1.0 branch tag before its first release candidate tag, 3.2.0-rc1.

2. [x] Correct S6 on all seven revisions. Each has `domain_tree_remove_sub()`. The 4.22 change added non-owner cleanup to it. Each `write_node_raw()` calls `domain_adjust_node_perms()`. In contrast, `finalize_transaction()` writes the transaction record directly. The table gives source lines, not live test results.

   | Branch | Cleanup in domain.c | Adjustment in core.c | Generation in transaction.c | Direct write in transaction.c |
   |---|---:|---:|---:|---|
   | stable-4.17 | 251 | 799 | 415 | `do_tdb_write()` 416 |
   | stable-4.18 | 510 | 846 | 404 | `db_write()` 407 |
   | stable-4.19 | 525 | 826 | 404 | `db_write()` 407 |
   | stable-4.20 | 525 | 826 | 404 | `db_write()` 407 |
   | stable-4.21 | 528 | 824 | 404 | `db_write()` 407 |
   | stable-4.22 | 568 | 824 | 406 | `db_write()` 409 |
   | staging | 568 | 824 | 406 | `db_write()` 409 |

   Since 4.18, the three files live under `tools/xenstored/`. On 4.17 they use the `xenstored_` prefix under `tools/xenstore/`.

3. [x] Reconcile files and recipients. T3 includes `xen/arch/x86/domctl.c:628-636` and line 656 from msg00879. That file adds Daniel P. Smith to the original four. N11 includes `xen/arch/x86/hvm/ioreq.c:138` for the legacy mapping. That adds Teddy Astie to the original seven. N5, N6, N7 and N18 now spell out all source paths. N15 also lists the later error exit from beb54596cfda.

4. [x] Reconcile every flagged field. The public route describes classification, not permission to send.

   | Rows | Decision |
   |---|---|
   | 2, 11, 13, 61 | Describe reports and shared causes, not proposed patches. |
   | 45 to 49, 52, 55 | Record the settled device-model route. Keep N14 separate from T3. |
   | 31, 68 | Use the dom0 libxenguest path on 4.17 to 4.21. Keep the boot-only path separate. |
   | 60 | Remove the asserted output rate from both the finding and the effect. No demonstrated host stall. |
   | 66, 67, 69, 70 | Remove the security recipient. Keep 66 on hold. Record the unused helper on 69 and checked loads on 70. |
   | 79 | Include 4.17 and 4.18. Only 4.19 and 4.20 were reported on 18 Dec. |
   | 36 | Use the same missing-value marker as other tracker-only rows. |

5. [x] Refresh dispatch and Qubes records. The S1 receipt supersedes the earlier send decision. S1 tracking is assigned but paused. S2 has published proof and a queued mail, not a send receipt. The issue list separates four open Xen trackers from the Qubes QEMU ticket. All six closures are complete, including the ones referenced by N13 and N14.

## Non-blocking changes

1. [x] Direct the S5 warning to row 6 if reopened, N5 and N12. N4 is AMD-Vi.
2. [x] Update T2 and O1 to the advisory at 7aa976581772. Its last change at that revision is 01aab4324.
3. [x] Show the N9 author copy separately. The maintainer script returns Anthony PERARD. Git identifies Marek Marczykowski-Górecki as author of 14fe3ace50c3.
4. [x] List the four held RFC manifests for N1, N8, N9 and N19 alongside the held T2 manifest. The two superseded U39 entries now have hold records but no active manifests.

Written with AI assistance: GPT-6.3 Astra checked the revisions and records and prepared this internal checklist without a manual test.
