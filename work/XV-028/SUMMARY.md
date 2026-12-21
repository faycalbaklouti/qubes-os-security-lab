# XV-028 summary

skills loaded: qubes-code-quality repository guide `references/repos/xen.md` 2026-12-21T06:23Z. This lane writes no patch, commit message, submitted text, tracker note or proof README, so the description skills and `style-check` do not apply. VERIFY.md, VARIANTS.md and this file are internal wave records.

This lane gave the 32 LEAD lines of finder lanes XF43-0009 to XF43-0018 (Xen 4.19.6 as Qubes R4.3 ships it) a second review from another model family. It also ran a variant search for the 30 leads not refuted, re-reviewed 3 sampled clean rows per finder lane, and ran the ledger gate and the LEDGER.times check. It was source review only: no tests and no test code.

## Verdicts

| Verdict | Leads |
|---|---:|
| needs-lab | 1 |
| confirmed-source | 0 |
| code-note | 10 |
| duplicate | 19 |
| refuted | 2 |
| total | 32 |

| Lane | Leads | needs-lab | code-note | duplicate | refuted |
|---|---:|---:|---:|---:|---:|
| XF43-0009 | 0 | | | | |
| XF43-0010 | 0 | | | | |
| XF43-0011 | 2 | | 1 | 1 | |
| XF43-0012 | 2 | | 1 | 1 | |
| XF43-0013 | 10 | 1 | 6 | 2 | 1 |
| XF43-0014 | 7 | | | 7 | |
| XF43-0015 | 4 | | | 4 | |
| XF43-0016 | 2 | | | 1 | 1 |
| XF43-0017 | 1 | | | 1 | |
| XF43-0018 | 4 | | 2 | 2 | |

The duplicates come from three kinds of earlier record. Two were reported upstream: XSA-510, and the stime2tsc report mailed to security@xenproject.org on 16 Dec. Six are tracker items: advisory 37 with its issue and PR, advisory 45, the xenoprof build-option note, V-PILOT-01, and the sub-page MMIO proof (two leads). Eleven are r44 twins that XV-004 already verified, whose code is identical in r43.

## What the orchestrator needs to know

1. X43-0013-01 is the one new needs-lab lead. `share_xenoprof_page_with_guest()` reads a page's count without a lock and resets its owner. A PV64 stub domain can drop the allocation reference of its own xenoprof page, and let a grantee (dom0's blkback, or its HVM target) drop the last reference on another pCPU, while it re-calls `XENOPROF_get_buffer`. That can leave `free_domheap_pages()` with a NULL owner (host crash) or corrupt the stub domain's `xenpage_list`. This contradicts the tracker's "no security impact" conclusion for xenoprof if the lab confirms it. The fix stays the existing one-line `CONFIG_XENOPROF=n` for release4.3, since xenoprof is gone upstream and in r44. The test to run is described in VERIFY.md.
2. X43-0017-01 and X43-0018-02 are the r43 instance of XV-004's needs-lab X44-0035-01: an `insn_len` of 0 from `XEN_DMOP_inject_event` reaches `get_instruction_length()`'s `BUG_ON` through a task gate. The same lines exist in r43 (`vmx.c:2099`, 3087, 4439-4457). That lab run should use an r43 Intel host (perf3bm or perf2bm) whose `IA32_VMX_MISC` has bit 30 set, because r43 is what R4.3 users run.
3. V-028-01 has the same race shape in the grant table v2 status-frame code. It is not reachable on Qubes (patch 1015 limits grant tables to v1, as EXP-U67 verified live), but upstream allows v2. It may deserve an upstream check in a non-Qubes configuration.
4. XV-002's reach note for X44-0018-01 says HVM and PVH guests get `-ENOSYS` for domctl. The hypercall table has `do_domctl` in every column in r43, r44 and dev-qubes, so every guest reaches the pre-XSM paths. Its code-note verdict is unaffected.
5. Upstream `a89ca78901` (domctl error codes for unprivileged callers, in 4.22.0) is missing from release4.3. It is a small hardening backport candidate (X43-0012-02).
6. Two finder claims of host impact did not hold. X43-0016-01 claimed a NULL dereference when an INIT/SIPI tasklet races domain teardown, but no vCPU runs after `domain_kill()`'s `domain_pause()`, and a pending tasklet runs before relinquish ends. X43-0013-08 claimed an NMI use-after-free, but the freed struct still reads as not profiled. Several xenoprof leads rated "high defect" (-04, -07) need a dom0 profiling session or a PV domain with 4096 or more vCPUs.

## Variants

There are 3 new locations in VARIANTS.md: V-028-01 (grant-table v2 status-frame race, code-note under Qubes defaults), V-028-02 (`__hvm_copy()` steps past 4 GiB without the 32-bit wrap, code-note, guest-local) and V-028-03 (xenoprof printk on allocation failure, refuted). Every other lead's top hits were read and are listed there with the reason they are not variants.

## Sample of clean rows

The rows were chosen with `awk '$7=="clean"' LEDGER.tsv | shuf -n 3 --random-source=<(yes 028)` on the lab host.

| Lane | Clean rows | Sampled | Verdicts agree |
|---|---:|---:|---:|
| XF43-0009 | 0 (no functions) | 3 rows of MACROS.tsv instead | 3 |
| XF43-0010 | 28 | 3 | 3 |
| XF43-0011 | 11 | 3 | 3 |
| XF43-0012 | 5 | 3 | 3 |
| XF43-0013 | 11 | 3 | 3 |
| XF43-0014 | 21 | 3 | 3 |
| XF43-0015 | 23 | 3 | 3 |
| XF43-0016 | 9 | 3 | 3 |
| XF43-0017 | 19 | 3 | 3 |
| XF43-0018 | 17 | 3 | 3 |

All 30 sampled verdicts agree: 27 LEDGER rows, plus 3 MACROS rows for the function-less XF43-0009. One row's text is wrong. XF43-0010's `get_domain_by_id` row says only dom0 supplies the domid, while any guest reaches it before the XSM check through `XEN_DOMCTL_set_target`. It is in REDO.tsv.

## Ledger gate and LEDGER.times

`python3 /srv/lanes/xenwave/ledger_check.py <chunk> LEDGER.tsv` printed `OK` for all ten lanes.

| Lane | Gate | Rows | Distinct stamps | Most rows in one second | Span of stamps | Session (start to STATUS) |
|---|---|---:|---:|---:|---|---|
| XF43-0009 | OK rows=0 | 0 | no LEDGER.times | | | 04:53:47Z to 05:05:26Z |
| XF43-0010 | OK rows=47 | 47 | 7 | 10 | 04:56:24Z to 05:02:38Z (6.2 min) | 04:53:51Z to 05:05:33Z |
| XF43-0011 | OK rows=15 | 15 | 15 | 1 | 15.0 min | 04:53:55Z to 05:19:52Z |
| XF43-0012 | OK rows=15 | 15 | 15 | 1 | 11.8 min | 04:59:21Z to 05:19:40Z |
| XF43-0013 | OK rows=27 | 27 | 21 | 7 | 13.4 min | 04:59:24Z to 05:29:39Z |
| XF43-0014 | OK rows=32 | 32 | 32 | 1 | 18.2 min | 04:59:28Z to 05:37:58Z |
| XF43-0015 | OK rows=38 | 38 | 22 | 5 | 17.3 min | 04:59:32Z to 05:26:35Z |
| XF43-0016 | OK rows=12 | 12 | 12 | 1 | 17.6 min | 04:59:35Z to 05:27:08Z |
| XF43-0017 | OK rows=37 | 37 | 37 | 1 | 14.5 min | 04:59:39Z to 05:27:45Z |
| XF43-0018 | OK rows=29 | 29 | 29 | 1 | 17.1 min | 04:59:43Z to 05:34:06Z |

XF43-0010 wrote its 47 rows in 7 batches within 6.2 minutes, so it is in REDO.tsv as `ledger written in one go`. XF43-0013 and XF43-0015 each have one batch of small helpers stamped in the same second, inside an otherwise spread ledger, which I did not count. XF43-0009 has no LEDGER.times because the chunk has no functions (gate OK with rows=0). Its MACROS.times has all 20 macro rows at 05:03:45Z. I did not count that as a redo, because a 42-line macro file has no per-function review to spread.

REDO.tsv: 1 lane (XF43-0010), with two rows.

## Hosts

aws2 (`qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`) handled the source reads of both trees, the xenidx runs and these files. The lab host (boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`) was used for reads of the finder lanes, the tracker and dev-qubes, objdump of the setup lane's `xen-syms`, and the `shuf` sampling. No VM was started, no lab capacity was used, and nothing was posted or queued.

## Model record

| Step | Model |
|---|---|
| Lead verification (reach, defect, effect, newer code, earlier reports) | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) |
| Variant search and reading of hits | Claude Opus 5.5 |
| Spot-check of sampled clean rows | Claude Opus 5.5 |
| Ledger gate and LEDGER.times check | Claude Opus 5.5 |
| VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, this file | Claude Opus 5.5 |

From this lane's transcript, all 58 assistant messages were `anthropic/claude-opus-5-5`, with no refusal fallback. The finder lanes ran on `ai-gateway/gemini/gemini-4-neon` (their own SUMMARY.md model records), so the families differ. The earlier verifier records cited for the r44 twins are XV-002 and XV-004.

## Files

- `VERIFY.md`: the 32 verdict lines, then the reasoning for each lead.
- `VARIANTS.md`: the new locations V-028-01 to V-028-03 and the per-lead record of checked hits.
- `SPOTCHECK.tsv`, `REDO.tsv`, `STATUS`.
- `variants/`: `vardrv.py` (driver), `leadsq.json` (functions and queries), `variants-raw.tsv` (all 1,080 hit rows).
- `checks/`: `do_vm_assist-objdump.txt` (r43 and r44), `fdiff.py` and `fdiff.txt` (r43 against r44 bodies of the emulate.c functions behind the duplicate verdicts), `ledger-check.txt`, `ledger-times.txt`, `spotcheck-sample.txt`.
