# XV-030 summary

This lane is the second review, from another model family, of the 23 leads that the Gemini 4 Neon lanes XF43-0027 to XF43-0036 noted in the r43 chunks X43-0027 to X43-0036: `pv/emul-priv-op.c`, `pv/ro-page-fault.c`, `traps.c`, `x86_64/traps.c`, `hvm/grant_table.c` and `common/grant_table.c`. Every verdict comes from reading the code in r43, r44, dev-qubes 119f9b8f47 and upstream staging, stable-4.19 and stable-4.22, plus two already-built object files. No test was run, no test or fix code was written, nothing was queued, and there is no proof folder.

## Verdicts

| Verdict | Count | Leads |
|---|---:|---|
| refuted | 3 | X43-0027-02 (deliberate MSR-read fallback; the host value is dropped), X43-0028-01 (PV32 code, compiled out), X43-0030-01 (the mapcache flush never runs in the release build) |
| code-note | 7 | X43-0027-04 (dom0 only), X43-0028-03, X43-0031-01, X43-0033-03, X43-0034-01, X43-0036-02, X43-0036-03 |
| needs-lab | 1 | X43-0034-02 |
| confirmed-source | 0 | |
| duplicate | 12 | X43-0027-01 and X43-0028-02 (XSA-551), X43-0027-03 (X44-0087-03), X43-0032-01 (X44-0092-01), X43-0033-01 (X44-0096-01), X43-0033-02 (XSA-517), X43-0033-04 (X44-0096-02), X43-0033-05 (tracker 11327-09), X43-0035-01 (tracker EXP-U67-01), X43-0035-02 (XSA-520), X43-0035-03 (upstream c0e548d920), X43-0036-01 (XSA-540) |

Variants (VARIANTS.md): 4 new locations. V-030-01 is a duplicate of XSA-551, V-030-02 is a code-note (dom0 or console only), V-030-03 is a duplicate of X43-0034-02 and V-030-04 is a duplicate of V-PILOT-01. None of them needs its own lab run.

## What the orchestrator should know

1. One lab item. X43-0034-02: on one path the grant unmap returns two bytes of old hypervisor stack as its status. That path is `unmap_common()` crashing the caller because the granting domain no longer exists. It is reachable from a PV stub domain that overwrote its own grant PTE, with two more cooperating domains. XV-011 called the r44 copy (X44-0097-03) needs-lab, but that verdict came only from Gemini 4 Carbon. This lane is its cross-family confirmation, and one test on r43 covers both trees and V-030-03. VERIFY.md says what the test should observe. Priority looks low.
2. XV-011's other Gemini-only verdicts touch the same code. For X44-0097-01 (the double read of `map->ref`) I agree with code-note, and the r44 binary also reads the field once. For X44-0099-01 (the speculative index in `gnttab_acquire_resource()`) the r43 copy is only a code-note, because r43's `virt_to_mfn()` has no dependent load. r44's build does have one (`CONFIG_PDX_OFFSET_COMPRESSION=y`, which indexes `pdx_pfn_lookup[]`), so XV-011's needs-lab for r44 stands.
3. Upstream fixes to these files that r43 doesn't carry: XSA-551 (stable-4.19 43da705865dd), XSA-517 (6199bad871), XSA-520 (3fce8895d9), XSA-540 (ec3a50438b), c0e548d920 (set_version check under the lock, never backported to 4.19) and 5642a6055c (x86 no longer implements `GNTTABOP_cache_flush`, never backported to 4.19). Under Qubes defaults only XSA-551 and the cache-flush overrun (EXP-U67-01) are reachable. Both need a compromised PV stub domain, both only crash the host, and the tracker already records both. Backporting 5642a6055c to r43 would also remove X43-0033-03 and X43-0035-02.
4. X43-0031-01 is a code-note for Qubes only because the stub domains have one vCPU. A PV guest with two vCPUs, which Qubes has only when a user picks `virt_mode=pv` and upstream has whenever PV guests run, can make `show_page_walk()` read frames it chooses, and probably crash the host. Whether that is worth an upstream check is the orchestrator's call; VERIFY.md describes what a test would look for.

## Clean-row sample

Sampled per lane with `awk -F'\t' '$7=="clean"' LEDGER.tsv | shuf -n 3 --random-source=<(yes 030)`. XF43-0032 has one clean row, so 28 rows were taken. I agree with all 28 verdicts (SPOTCHECK.tsv). Two reasons need a note, but neither is a redo. XF43-0033 `active_entry_acquire` claims every guest-facing caller fences the index, which isn't true for `grant_map_exists()`, but the same lane recorded that as X43-0033-03. XF43-0034 `unmap_grant_ref` is clean as a function, and its row itself points at the uninitialised status that the lane recorded as X43-0034-02. REDO.tsv has only its header.

## Ledger checks

`python3 /srv/lanes/xenwave/ledger_check.py X43-00NN LEDGER.tsv` exits 0 with `OK` for all ten ledgers. Every LEDGER.times has exactly one line per ledger row, with the same function names, and its times spread over the session:

| Lane | Rows | Distinct times | LEDGER.times span (UTC) | Session start (started.at) | STATUS written |
|---|---:|---:|---|---|---|
| XF43-0027 | 26 | 8 | 05:19:53-05:32:22 (12.5 min) | 05:11:05 | 05:40:27 |
| XF43-0028 | 9 | 9 | 05:22:29-05:31:45 (9.3 min) | 05:16:27 | 05:41:24 |
| XF43-0029 | 29 | 29 | 05:24:59-05:42:07 (17.1 min) | 05:16:31 | 05:47:49 |
| XF43-0030 | 28 | 28 | 05:24:36-05:39:15 (14.7 min) | 05:16:35 | 05:46:17 |
| XF43-0031 | 10 | 10 | 05:28:36-05:41:45 (13.2 min) | 05:21:57 | 05:49:36 |
| XF43-0032 | 2 | 2 | 05:35:49-05:39:40 (3.9 min) | 05:22:00 | 05:43:06 |
| XF43-0033 | 37 | 8 | 05:34:06-05:45:32 (11.4 min) | 05:27:23 | 05:53:11 |
| XF43-0034 | 15 | 15 | 05:34:31-05:43:07 (8.6 min) | 05:27:26 | 05:47:55 |
| XF43-0035 | 20 | 20 | 05:40:08-05:54:04 (13.9 min) | 05:32:49 | 06:00:42 |
| XF43-0036 | 12 | 12 | 05:35:14-05:42:51 (7.6 min) | 05:32:52 | 05:55:08 |

XF43-0027 and XF43-0033 wrote their rows in batches (8 batches each, over 11 to 13 minutes), which is still spread over the session. XF43-0032 has only two functions.

## Model record

| Step | Model |
|---|---|
| Lead verification (code reading in all trees, reach, XSA and upstream history, tracker and earlier lanes, object-file reads), VERIFY.md | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) |
| Variant search: choosing the queries, reading the hits, the extra greps, VARIANTS.md (the index itself is Qwen3-Embedding-0.6B) | Claude Opus 5.5 |
| Clean-row re-review, SPOTCHECK.tsv | Claude Opus 5.5 |
| `ledger_check.py` and LEDGER.times checks, REDO.tsv, this summary, STATUS | Claude Opus 5.5 |

All assistant messages in this lane's transcript (`/srv/lanes/XV-030/out.jsonl` on aws2, 127 when this was written) are `anthropic/claude-opus-5-5`, and no refusal fallback answered any turn. The ten reviewed lanes' transcripts contain only `ai-gateway/gemini/gemini-4-neon` assistant messages (XF43-0027 56, -0028 61, -0029 89, -0030 88, -0031 64, -0032 42, -0033 50, -0034 53, -0035 68, -0036 54). So this review comes from another model family. The earlier verifier records cited as duplicates also came from Claude Opus 5.5 for XV-010 and XV-PILOT-C, but XV-011's grant-table verdicts came from the Gemini fallback (see point 2).

## Housekeeping

- Hosts: aws2 (`qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636) for all reading and the index runs; the lab host (boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88) for git history, the tracker and `objdump` of the existing builds. No VM was started and no lock was taken.
- The skills and the Xen repository guide were loaded at 06:03Z (NOTES.md). This lane writes no patch, commit message, submitted text, tracker note or proof README, so I ran no `style-check`; nothing here goes out as written.
- The raw index outputs are in `variants/`.
