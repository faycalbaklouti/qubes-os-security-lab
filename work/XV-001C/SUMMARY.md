# XV-001C summary

I checked all 14 LEAD lines that the Gemini 4 Neon reviewers of XF44-0001 to XF44-0010 wrote on r44 chunks X44-0001 to X44-0010, from the code. None is refuted. Five need a lab test to show their effect, one is confirmed from the source alone (low impact), five are code-notes, and three are published XSAs whose fixes the Qubes 4.22 package doesn't carry yet. The variant search added six locations: one needs a lab test, one is a code-note, and four are covered by an XSA, the tracker or another wave lead. All 27 clean ledger rows I re-reviewed agree with the reviewers, every ledger passes `ledger_check.py`, and no lane needs a redo.

## Verdicts

| Verdict | Leads | Count |
|---|---|---:|
| needs-lab | X44-0003-01, X44-0003-02, X44-0005-01, X44-0005-03, X44-0005-04 | 5 |
| confirmed-source | X44-0005-05 | 1 |
| code-note | X44-0002-01, X44-0004-01, X44-0007-01, X44-0008-01, X44-0010-01 | 5 |
| duplicate | X44-0002-02 (XSA-548), X44-0003-03 (XSA-552), X44-0005-02 (XSA-509) | 3 |
| refuted | none | 0 |

Variants (VARIANTS.md): V-001C-03 needs-lab, V-001C-01 code-note, V-001C-02 duplicate of tracker lead X43-0058-01, V-001C-04 duplicate of XSA-552, V-001C-05 and V-001C-06 duplicates of wave lead X44-0018-01.

## What the lab items would show

| Item | Reach | What a test should observe |
|---|---|---|
| X44-0003-01 | 64-bit PV guest with two vCPUs, so a qube set to `virt_mode=pv`, not a Qubes default | `VCPUOP_initialise` installs a partially devalidated top-level page table; Xen stops with `Xen BUG at mm.c:2814` when the domain is destroyed |
| X44-0003-02 | as X44-0003-01 | a failed and then repeated `VCPUOP_initialise` leaks one page reference; the destroyed domain stays listed as dying |
| X44-0005-03 | the stub domain of sys-net or sys-usb, under defaults | rebinding an MSI while the device's interrupt lands on the same pCPU leaves that pCPU spinning in `pt_irq_create_bind()` with `pcidevs_lock` held; later PCI operations hang |
| X44-0005-04 | any PVH or HVM qube, under defaults | `XEN_DOMCTL_gsi_permission` return codes reveal the host IO-APIC layout; on a host with a GSI gap, each call adds one unrate-limited `Unable to locate IOAPIC` line |
| X44-0005-01 | stub domain of an HVM qube with a passed-through device that has an I/O BAR, plus a live detach | after the detach the qube still reaches the device's I/O ports through a stale mapping |
| V-001C-03 | as X44-0005-01, any passed-through device | the same for the device's MMIO BARs |

Impact in plain terms: X44-0005-03 is a host hang, X44-0005-04 a host log flood on some hardware plus a hardware-layout leak, and X44-0003-01 and X44-0003-02 a host crash and a host memory leak. These are denial of service, which the Qubes XSA tracker doesn't count as a security impact; for X44-0003-01 a wider PV isolation effect is inferred, not established. X44-0005-01 and V-001C-03 could give one qube access to a device after it moves to another domain, but only through a rare workflow and a misbehaving device model. None of them meets the claim bar yet, and none is queued.

X44-0005-05 (confirmed from the source) lets any qube tell which domain IDs exist and whether each is PV or HVM/PVH, from domctl error codes that run before the privilege check. It is low impact: domain metadata only.

## Clean-row sample

Three clean rows per lane, drawn with `awk -F'\t' '$7=="clean"' LEDGER.tsv | shuf -n 3 --random-source=<(yes 001C)`: 24 rows, because XF44-0005 has one clean row, XF44-0008 two and XF44-0006 none. I also re-reviewed three more of XF44-0002's rows (see below), 27 in all. All 27 agree with the reviewers, and none misses a guest-supplied value.

## Ledger checks

`ledger_check.py` prints `OK` for all ten ledgers. Every LEDGER.times has one time per row.

| Lane | Rows | LEDGER.times span | Session (start to STATUS) | Treated as written in one go |
|---|---:|---|---|---|
| XF44-0001 | 3 | 23:51:29-23:53:58 (2.5 min) | 23:47:54-23:56:42 | yes |
| XF44-0002 | 25 | 23:50:29-00:07:18 (16.8 min), in same-second batches | 23:47:58-00:14:11 | no, extra sample taken |
| XF44-0003 | 21 | 23:55:22-00:05:13 (9.9 min) | 23:48:02-00:11:26 | no |
| XF44-0004 | 8 | 23:53:35-00:01:26 (7.9 min) | 23:48:05-00:06:33 | no |
| XF44-0005 | 5 | 23:50:29-00:03:19 (12.8 min) | 23:48:09-00:12:32 | no |
| XF44-0006 | 1 | 00:11:11 | 23:48:32-00:13:12 | yes (one row) |
| XF44-0007 | 5 | 23:56:29-00:06:19 (9.8 min) | 23:48:36-00:11:48 | no |
| XF44-0008 | 4 | 00:05:02-00:09:51 (4.8 min) | 23:48:40-00:20:24 | yes |
| XF44-0009 | 6 | 23:52:21-23:59:04 (6.7 min) | 23:48:43-00:05:45 | no |
| XF44-0010 | 5 | 23:55:01-23:59:06 (4.1 min) | 23:48:47-00:05:57 | yes |

I applied the brief's test literally: all times within about five minutes. Four lanes meet it, but each has distinct per-row times, so the label follows the test rather than evidence of bulk writing. None of the four has a clean row beyond those already sampled, so their whole clean set is reviewed, and SPOTCHECK.tsv marks those rows `ledger written in one go`. XF44-0002 doesn't meet the test, but it wrote its rows in same-second batches (eight at 23:57:07). So I re-reviewed three more of its clean rows, the first three new ones of `shuf -n 6` with the same seed: `arch_vcpu_regs_init`, `default_idle` and `init_hypercall_page`. All three are clean.

## Model record

| Step | Model |
|---|---|
| Lead verification (14 leads), newer-code and earlier-report checks | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) |
| Variant search (42 `xenidx.py` runs) and review of the hits | Claude Opus 5.5 |
| Clean-row re-review, `ledger_check.py`, LEDGER.times check | Claude Opus 5.5 |
| VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, SUMMARY.md | Claude Opus 5.5 |

From my session transcript, every assistant-message model record (133 at the time of the check) is `anthropic/claude-opus-5-5`. The provider declined three earlier attempts of this turn; each was rerun on the same model, and no other model answered any part. Fable was unavailable at the start (`family.note`). The reviewers' transcripts (`/srv/lanes/XF44-00NN/out.jsonl` on aws2) show only `ai-gateway gemini/gemini-4-neon`, so this check comes from another model family. I didn't open the lane dirs of XV-001 or XV-001B. One wave lane's findings (XF44-0281) mention XV-001B in passing, and I used nothing from it.

## Notes

- Upstream code was read in the wave setup's clone on aws (`XEN-WAVE-SETUP-20261219/work/xen.git`: `staging` 4d908c5ec8, `stable-4.22` 59e7e39179, `stable-4.19` f671f965a5), because the audited clone `/srv/qubes-lab/repos/xen` holds only `dev-qubes` (119f9b8f47) and `master`.
- X44-0010-01 was checked against the shipped objects: every fixup in the r44 `copy-guest.o` and `copy-unsafe.o`, in r43 `usercopy.o` and in the r44 `xen-syms` is `xchg %eax,%eax`, so the clobber is dormant in these builds.
- The same code as several of these leads is also a lead in parallel wave lanes: X44-0169-02 (the `pt_irq_create_bind()` loop), X44-0169-08 (XSA-509), X44-0018-01 (pre-XSM domctl checks) and X44-0337-01 (the `mp_find_ioapic()` printk). They can be merged.
- Seen in passing: the lock leaks of Qubes patch 1200 (`XENMEM_get_mfn_from_pfn`) are already wave lead X44-0114-02 and tracker item C-02.
- This lane prepared no patch, issue, comment, mail, proof folder or queue item, ran no tests, and wrote no test code.

## Files in R/XV-001C

VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, SUMMARY.md, STATUS, NOTES.md (work log and hosts), xenidx-runs.tsv (raw search hits) and xenidx_batch.py (the search driver).
