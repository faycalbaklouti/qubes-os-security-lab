# CHANGES: response to XEN-DEVEL-PLAN-REV-20261221/REVIEW.md

Every point of the Gemini 4 Neon review was checked against xen.git (staging and master 28bd01fa26a3, stable-4.17 to 4.22 at the heads listed in REPORTS.md), `SUPPORT.md`, `AGENTS.md`, `get_maintainer.pl`, the xen-devel archive and lore thread feeds, ACTIONS.md and the JUDGE-QUEUE. "Applied" means the revised PLAN.tsv and REPORTS.md carry the fix. Three points are applied with a correction, and the evidence is given. Row numbers are those of the original PLAN.tsv; they are kept as the `id` column, and the three added items are `O1`, `O2` and `O4`.

## Plan-wide

| Point | Result | Evidence |
|---|---|---|
| Patch series, `[PATCH v2]`, commit messages, container builds, the test commit S2 3/3 and the Signed-off-by decision | applied | SERIES.md is replaced by REPORTS.md: patchless reports only, with no diff, `Signed-off-by:`, `Tested-by:` or test commit. The Signed-off-by decision is gone from SUMMARY.md. Basis: Stefano's msg01088 ("Bug reports without a patch, ideally with a short description and a reproducer") and our msg01164 ("I won't send 2/2, and I won't resend the RFC patches that are already on xen-devel") |
| Stub-domain rows still labelled "pending user"; items 1, 2 and 4 missing | applied | rows 44 to 50, 52, 53 and 55 are public xen-devel items; 51 and 54 are plain tracker notes; O1, O2 and O4 are added. Basis: Xen AGENTS.md 5.1 step 1 ("the privileges of a device-model or stub domain over its target domain ... in public, as a bug") and the 21 Dec decision |
| Security route fixes | applied | rows 66, 67, 69 and 70 leave security@; row 31 joins row 68; gates on 60 to 62; S1 marked in progress; S2 proof page in progress |

## Rows

| Row | Review point | Result | Evidence |
|---|---|---|---|
| 1 | add stable-4.20 to the releases | applied | `git merge-base --is-ancestor 343eb57023c7` is true on all six stable branches; 4.20 is supported until 2028-03-05 (its `SUPPORT.md`). Releases are now "4.12.0 and later: stable-4.17 to stable-4.22, staging" |
| 3 | continue msg00936 instead of a new thread | applied, with no mail at all | msg00936 already holds the description, reproducer and proof link, and msg01164 promised not to resend RFC patches. So no follow-up unless a maintainer asks |
| 6 | no Wave 1, no `priority: maintainer`, in-thread only | applied, with no mail at all | the thread index shows msg00926, msg00976 (Jan), msg01030 (ours), msg01088 (Stefano), msg01164 (ours). Nobody asked for more; msg00926 already has a QEMU reproducer (`FRCD[0..3].F=[0,1,1,0]` in the 12 Dec proof). Planned as "already reported, no new mail" |
| 7 | Fixes is f800030ddb9d; keep 2/2 unsent | applied | `git log -L` on the macro: f800030ddb9d created `for (idx = 0; (bdf = rmrr->scope.devices[i]) && idx < ...)`, read before the bound; 7d621b2b1205 only changed `[i]` to `[idx]`. f800030ddb9d is first in 3.3.0-rc1. No mail (msg01030, msg01164) |
| 8 | include `amd_setup_hpet_msi()` | applied | `iommu_intr.c:703` `get_intremap_lock(hpet_sbdf.sbdf.seg, hpet_sbdf.sbdf.bdf)` and `:706` `alloc_intremap_entry(iommu, hpet_sbdf.sbdf.bdf, 1)`; dcbff3aeac60 is in 4.4.0. Report N4 names both functions and both commits |
| 12, 13 | Fixes ff38d3faa7d0 and b6fa4c81b24e; releases; Daniel P. Smith in Cc | applied | ff38d3faa7d0 (4.2.0) added `vc->processor = new_cpu` in credit2's migrate; b6fa4c81b24e (4.7.0) added `svc->vcpu->processor = cpumask_any(...)` and `vc->processor = new_cpu`; RELEASE-4.12.0 `schedule.c` already counts urgency per `v->processor`. a76255b42665 and 207589dbacd4 only moved these writes. `get_maintainer.pl -f xen/common/sched/core.c` lists Daniel P. Smith; N7 Cc has him |
| 15 | reply in thread msg00883 | applied | T1, `In-Reply-To: <email>`. msg00883 has 44 words and no reproducer, so the follow-up adds one (4.22 kit run, proof work) |
| 16 | split from row 17, reply in thread msg00784 | split applied; no follow-up mail | msg00784 already has the reproducer ("reproduced in a qube of a nested Qubes OS 4.3 system"), the fix and a proof link. The only new fact would be the Qubes copy (QubesOS/qubes-vmm-xen#224), which isn't useful to Xen maintainers |
| 17 | standalone report; add the verbose print with `ret = -1` | applied | `vchan-socket-proxy.c` on staging: `if (ret < 0 && errno != EAGAIN) exit(1); if (verbose) fprintf(stderr, "from-unix: %.*s\n", ret, ...)` then `if (ret) insiz += ret`. Report N9, Cc the author Marek Marczykowski-Górecki (`git log` of 14fe3ace50c3) |
| 18 | flag belongs in `struct console`; first release 3.3 | applied | `io.c`: `static int log_time_guest_needts` (line 73), `struct console` holds `int log_fd` (line 96), `struct domain` holds `struct console console[NUM_CONSOLE_TYPE]` (line 147). `git tag --contains 7b1566db123d` starts at 3.3.0-rc1 |
| 31 | the `lz4_uncompress_unknownoutputsize()` part reaches dom0 on 4.17 to 4.21 | applied | on stable-4.17 to 4.21, `tools/libs/guest/Makefile.common:46` has `OBJS-$(CONFIG_X86) += xg_dom_decompress_lz4.o` outside the `CONFIG_LIBXC_MINIOS` block (lines 1-4 and 56-59), and `xg_dom_decompress_lz4.c` includes `../../xen/common/lz4/decompress.c` under `#ifndef __MINIOS__` and calls `lz4_decompress_unknownoutputsize()` (line 89 on 4.17, 95 on 4.21). stable-4.22 has no such line; it uses the system liblz4 since 38492dc098a1. Merged into S8; the `__init lz4_uncompress()` boot path stays a tracker note |
| 44 | xen-devel, thread msg00937, two fixes described apart, Daniel P. Smith in Cc | applied, with no mail unless asked | msg00937 already holds the timing and proof. Blame: memory.c MAX_ORDER handling from 4a578b316eb9 (4.7.0), p2m-pod.c chunk loop from 182c737b9ba5 (4.16.0). `get_maintainer.pl -f xen/common/memory.c` lists Daniel P. Smith. A reply, if asked, keeps the two fixes separate |
| 45 | Fixes 3eb214917f45 | applied | `git blame intremap.c`: the `found`/`nr` loop and `return i` lines come from 3eb214917f45 (4.4.0); d1b6d0a02489 doesn't touch intremap.c |
| 46 | Fixes d1b6d0a02489, 4.4.0 and later | applied | d1b6d0a02489 added the `MAP_PIRQ_TYPE_MULTI_MSI` count check inside the "no explicit pirq" branch of `physdev.c`; 0762e2502f1f moved it into `allocate_pirq()`. Both 4.4.0 |
| 47 | cite 69d99d1b223f and 8c97eb6551f2 | applied | `git blame`: `guest_mask_msi_irq(desc, false)` (line 414) from 69d99d1b223f (4.10.0), `guest_mask_msi_irq(desc, true)` (line 620) from 8c97eb6551f2 (4.11.0) |
| 48 | Fixes 23b9e9a992b3, 4.8.0 and later | applied | `git blame vmsi.c:594` gives 23b9e9a992b3; its diff replaced `pci_msix_get_table_len(pdev)` (which read config space) with `pdev->msix->nr_entries`. b2cd07a0447b touches only line 253 |
| 49 | route to xen-devel; Fixes verified | applied | as the review says |
| 50 | Fixes b5aadd4248d6, 4.1.0 and later | applied | b5aadd4248d6 added `dev->msix_pba.last = PFN_DOWN(pba_paddr + BITS_TO_LONGS(nr_entries) - 1)`; 1035bb64fd7f renamed the field |
| 51, 54 | plain tracker notes | applied | |
| 52 | Fixes ab2d47eb1353, 4.18.0 and later | applied, corrected | blame and the diff agree: before ab2d47eb1353 the function returned early on `rc <= 0`, `-ENOSPC` and `-ENOMEM`; after it, they fall through to `p2m_memory_type_changed()`/`flush_all()`. But stable-4.17 also has the fall-through, through backport a2a915b3960e ("x86/HVM: serialize pinned cache attribute list manipulation"), so the affected list is stable-4.17 to 4.22 and staging, not only 4.18 and later. On staging the flush is `memory_type_changed(d)` behind `flush`, still reached on failure |
| 53 | Jason Andryuk in Cc | applied | `get_maintainer.pl -f xen/arch/x86/hvm/svm/svm.c` lists him; N18 Cc also has Daniel P. Smith (`dm.c`) |
| 55 | Fixes a40e753fa1fe | applied | `git blame libxl_qmp.c:1514` (`assert(!ev->tx_buf)`) gives a40e753fa1fe, 4.12.0 |
| 56 | fix only in staging and master | applied | 3b5ad9efd286 is on staging only of the checked heads (master equals staging) |
| 57, 58 | in progress under XEN-X0020-MAIL-20261221 | applied | that lane's STATUS is `done: mail item queued (XEN-X0020-mail)`, and JQ-MAIL-XEN-X0020-20261221 is the running judge. No writer lane to queue |
| 59 | (task brief) proof page in progress | applied | DOCS-PROOF-X0075-20261221 started 12:37 UTC, no STATUS yet |
| 60, 61 | gate the claim bar; no host stall, no unbounded per-instruction claim | applied | `vlapic.c:511-519`: `WARN()` only while `init_sipi.icr != 0`, and the first ICR write calls `vcpu_pause_nosync()`; `serial.c:151` sets `tx_quench`. `compat/memory.c:202` has a plain `printk()` with no pause. Route security@ stays (5.1 "cannot rule out", 5.2) |
| 62 | gate on a `vpid=0` run or source-verified wording | applied | `vpid` is a documented boolean, default true (`xen-command-line.pandoc:2945`) |
| 63 | Fixes ccfe4e08455f; source-only and layout caveat | applied | `git log -S'fault_index > cap_num_fault_regs'` ends at ccfe4e08455f (3.2.0-rc1). Blame shows 692ee9a0e851 because that 1285-line cleanup rewrote the file. The check is `>` where `>=` is needed (`cap_num_fault_regs()` adds 1) |
| 64 | Fixes 496306324d8d; releases; cite msg00882; no embargo; harness only | applied, with a note | `git log -S chk_domain_generation` ends at 496306324d8d (4.15.0); cdbcfd5d0552 (4.22.0) added the removal in `domain_tree_remove_sub()`. msg00882 is our RFC "tools/xenstored: prune stale domain permissions ...". On 4.17 to 4.21, `write_node_raw()` calls `domain_adjust_node_perms()`, so the S6 writer has to confirm that the commit path still keeps the stale ID there, before claiming those branches |
| 65 | agree | applied | msg00880 confirmed as "account transaction accessed_node records to ACC_MEM". Introducing commit added: the per-domain memory accounting came with 0d4a8ec7a93f (4.17.0) |
| 66 | not security@; hold | applied | `h10-02-physmap-m2p-race.md` line 11 "What is missing is harm", line 24 "Missing before anything is sent: a user of the wrong M2P value that harms Xen". Not public either, while harm can't be ruled out |
| 67 | not security@ | applied: tracker note | `elf_load_bsdsyms()` is the last statement of `elf_load_binary()` (libelf-loader.c:550); `xc_dom_load_elf_kernel()` returns after it; `xg_dom_hvmloader.c` reads only `elf->ehdr`, matched against `image_base` first in `elf_access_ok()` (libelf-tools.c:58-62) |
| 68 | 4.17 to 4.21; merge row 31; steps; no embargo | applied | `xg_dom_decompress_lz4.c` on 4.17 `malloc(out_len)`, then registers `output` with `out_len` when the input runs out, never checking `outp - output == out_len` |
| 69 | dead code | applied: tracker note | `git grep xc_inflate_buffer` on stable-4.17, 4.21 and staging: only `xg_private.c:102` and `xg_private.h` |
| 70 | no out-of-bounds access | applied: tracker note | `elf_access_unsigned()` returns 0 unless `elf_access_ok(elf, ptrval, size)`; `elf_ptrval_in_range()` checks start and size against each region |
| 80 | branch detail | applied | 5b1185cf2602 on stable-4.22 and staging only |
| 82 | add stable-4.21 | applied | cb3ab4570650 on stable-4.21; also 575fa8af391d (4.20), 8d6db324a961 (4.22) |
| O1 (item 1) | add, in thread msg00877, Fixes 108788e81706 | added, Fixes corrected | T2 replies to `<email>`. 108788e81706 ("x86/hvm: separate ioreq server code from generic hvm code") is a 2016 code move. Our own msg00877 named 85a787c97be0 ("ioreq-server: remove p2m entries when server is enabled", 4.5.0), which introduced the add/remove of the GFN in the guest map. The plan keeps 85a787c97be0 and asks the writer to check 3fefa0f15d0f too |
| O2 (item 2) | add as a new report, Fixes 6e387461ed6d | added | N11. 6e387461ed6d added `hvm_ioreq_server_alloc_pages()` with the same rollback (4.11.0); the lines now blame to the 4.15 renames 1723e4a08c59 and ed52180b22c7. No xen-devel thread exists (the RFC item EXP-U19-ver-01 was retired on 16 Dec) |
| O4 (item 4) | add, in thread msg00879, Fixes 85715f4bc7c9 / fba004942682 | added, Fixes corrected | T3 replies to `<email>`. fbe487b996b5 ("PCI passthru: VT-d I/O hooks.", 3.2.0-rc1) already used `u.pci.device` and `u.pci.intx` unchecked for `hvm_pci_intx_gsi()`, and msg00879 named it. 85715f4bc7c9 and fba004942682 reworked the same unchecked use |

## Send order (review Check 6)

Applied with one change. The pilot is N1 plus T1, as the review proposed. Wave 2 adds N13 and N14 only after the orchestrator retires the held security@ items `XEN-U39-03-mail` and `XEN-U39-05-mail`, which route items 5-03 and 5-05 to security@ (found in the JUDGE-QUEUE). The review didn't mention them, and sending both would be a duplicate submission. The security@ count is 8, as the review computed.

## Found beyond the review

- The two held security@ items above (5-03, 5-05) conflict with the 21 Dec decision. They're listed in REPORTS.md for the orchestrator.
- Row 64's 4.17 to 4.21 scope needs a writer check (see the row).
- Row 52 includes stable-4.17 through backport a2a915b3960e.
