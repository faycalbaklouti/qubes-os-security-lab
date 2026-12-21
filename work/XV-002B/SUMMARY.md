# XV-002B summary

All 22 leads from reviewer lanes XF44-0011 to XF44-0020 have a verdict from the code. Eleven are already reported, two need a lab test of their effect, five are real but stay inside the calling domain, and four are refuted. All 31 clean rows I sampled agree with the reviewers, every ledger passes the gate, and no lane needs a redo.

This lane ran only on Claude Opus 5.5. The ten reviewer lanes ran only on Gemini 4 Neon (every assistant message of their transcripts), so this is a check by another model family. I did not open XV-002's lane dir or its tracker copies (`work/XV-002/`).

## Verdicts

| Verdict | Leads | Count |
|---|---|---:|
| duplicate | X44-0011-03, X44-0013-01, X44-0013-02, X44-0013-03, X44-0014-01, X44-0014-02, X44-0014-03, X44-0014-04, X44-0017-01, X44-0017-02, X44-0018-02 | 11 |
| needs-lab | X44-0011-02, X44-0020-01 | 2 |
| code-note | X44-0011-04, X44-0018-01, X44-0019-01, X44-0019-02, X44-0019-03 | 5 |
| refuted | X44-0011-01, X44-0016-01, X44-0016-02, X44-0019-04 | 4 |
| confirmed-source | none | 0 |

The duplicates are of these items:

| Lead | Already covered by |
|---|---|
| X44-0011-03 | tracker advisory 85 (MSI-X descriptor race), mailed to security@xenproject.org on 17 Dec |
| X44-0013-01, X44-0017-01 | XSA-552 / CVE-2026-142569 |
| X44-0013-02, X44-0014-01 | EXP-U71-ver F01 (FRED SYSENTER callback runs with IF clear), tracker only |
| X44-0013-03, X44-0014-02 | EXP-U71-ver F02 (FRED skips the PV speculation controls), mailed on 17 Dec |
| X44-0014-03 | XSA-516 / CVE-2026-79609 |
| X44-0014-04 | EXP-U71-ver N02 (FRED SS metadata in the bounce frame), lane note |
| X44-0017-02 | XEN-KITS-stime2tsc (far single-shot timer livelocks a host CPU), mailed on 16 Dec |
| X44-0018-02 | XSA-538 / CVE-2026-119787 |

VARIANTS.md has four new locations. V-002B-01 (`allocate_and_map_gsi_pirq()` reports success without a mapping) and V-002B-03 (`arch_do_domctl()` checks before XSM) are code notes. V-002B-02 (`SCHEDOP_poll` timeout) is a duplicate of XEN-KITS-stime2tsc, and V-002B-04 (compat runstate and time areas near 4 GiB) is a duplicate of X44-0020-01. None of them needs a lab test of its own.

## For the orchestrator

- **X44-0011-02 (MSI IRQ leak):** XL-003 already showed the host-wide MSI denial of service with the stub domain's privilege. Still open is the path from the guest alone: QEMU 11.1.3 in the stub domain takes the pirq from MSI data with vector 0, so a guest with an MSI-X device may cause the leak without a compromised QEMU. VERIFY.md says what a test should observe. Upstream `master` fixed the leak on 10 Dec (3b5ad9efd286), but r43, r44 and dev-qubes don't have the fix.
- **X44-0020-01 (PAE walk reads past the PDPT):** XL-003 showed the read of slot 4 and past the PDPT's page, but only into a frame the test owned. Still open is whether a qube can read a frame of Xen or of another domain this way, or make Xen fault. V-002B-04 adds a trigger that Xen itself runs at every context switch.
- **V-002B-02:** the stime2tsc report of 16 Dec doesn't name `SCHEDOP_poll`. A fix inside `stime2tsc()` covers it, but a clamp in `VCPUOP_set_singleshot_timer` alone would not.
- **R4.4 XSA gap (known):** the r44 queue (qubes-vmm-xen `main` 9b0525d, 8 Dec) lacks the fixes for XSA-516, 535, 537, 538, 543 and 552, all published after RELEASE-4.22.0. That is why three of the leads are XSA duplicates in r44. The tracker already records this (`proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap`, EXP-U67-N01, XV-013) and notes that R4.4 is not released yet.
- Nothing was queued and no proof folder was prepared, because all new material is internal verdicts.

## Sample of clean rows

| Lane | Clean rows | Sampled | Agree | Ledger written in one go |
|---|---:|---:|---:|---|
| XF44-0011 | 0 | 0 | - | no (5 times over 10 min) |
| XF44-0012 | 4 | 4 | 4 | yes: 6 rows within 3.4 min of a 14.5-min session |
| XF44-0013 | 2 | 2 | 2 | no (14 min) |
| XF44-0014 | 53 | 6 | 6 | yes: 57 rows under 8 distinct timestamps |
| XF44-0015 | 3 | 3 | 3 | yes: 5 rows within 5.0 min of a 21-min session |
| XF44-0016 | 22 | 3 | 3 | no (40 distinct times over 12 min) |
| XF44-0017 | 18 | 6 | 6 | yes: 35 rows under 9 distinct timestamps |
| XF44-0018 | 6 | 3 | 3 | no (28 min) |
| XF44-0019 | 4 | 3 | 3 | no (29 min) |
| XF44-0020 | 1 | 1 | 1 | yes: 2 rows within 55 s |

All 31 sampled rows agree with the reviewer's `clean` verdict. One row has a reach note: for `knownalive_domain_from_domid()`, XF44-0016 names the grant v2 transitive path, but Qubes builds with `GNTTAB_MAX_VERSION 1` (grant_table.c:186), so that path is unreachable by default. The verdict is still right.

I drew the sample with `awk -F'\t' '$7=="clean"' LEDGER.tsv | shuf -n 3 --random-source=<(yes 002B)`. I counted a ledger as written in one go when all its times fall within 5 minutes or most rows share a timestamp with other rows. For those ledgers, the extra rows are the first rows of the same command with `-n 6` that the 3-row sample didn't already have. XF44-0012 had one more clean row, and XF44-0014 and XF44-0017 had three each. XF44-0015 and XF44-0020 had no clean rows left beyond their first sample. None of the sampled rows is wrong, so none of these lanes goes into REDO.tsv.

## Ledger gate

`ledger_check.py` prints OK for all ten ledgers (rows: 5, 6, 6, 57, 5, 43, 35, 14, 19, 2). REDO.tsv has only its header.

## Model record

| Step | Model |
|---|---|
| Lead verification, earlier-report and XSA checks, variant searches and their review, clean-row re-review, ledger checks, every file in this lane dir | anthropic/claude-opus-5-5 (all 447 assistant messages in out.jsonl when checked, no refusal fallback) |
| Findings and ledgers under review (XF44-0011 to XF44-0020) | ai-gateway gemini/gemini-4-neon, only (175 to 730 assistant messages per lane) |

## Hosts, sources, skills

- aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636: source reading in `trees/r44` and `trees/r43`, the index runs (`xenidx/`), the sampling and the ledger gate.
- Lab host aws, boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88: read-only git and file reads (QubesOS/xen `dev-qubes` 119f9b8f47, the upstream xen.git bare clone with `master` as of 18 Dec, qubes-vmm-xen and qubes-vmm-xen-stubdom-linux, the tracker, the reviewer lane dirs) and the writes to this lane dir. No VM, build, test or lock. The bare-metal hosts were not used.
- Web: QEMU v11.1.3 sources from raw.githubusercontent.com (`hw/xen/xen_pt_msi.c`, `hw/i386/xen/xen-hvm.c`, `hw/xen/xen_pt_config_init.c`).
- skills loaded: qubes-code-quality repository guide `references/repos/xen.md` 2026-12-21T08:18Z. This lane writes no patch, commit message, text to post, tracker note or proof README, so I didn't need the description skills or `style-check`, and there are no WARNs to answer.

STATUS: done: 22 leads verified, 2 needs-lab, 0 redo
