# XV-003 summary

I re-checked all 15 leads that the Gemini 4 Neon reviewer lanes XF44-0021 to 0027, 0286, 0290 and 0298 noted. None is a new security issue under Qubes defaults. The one with a guest-to-host effect under the defaults is the `stime2tsc()` timer overflow, which is already proven and was mailed to security@xenproject.org on 16 Dec. Two are real power-management defects with no security impact. Ten more are real defects that only a non-default boot option (`vpmu=` or `iommu=intpost`) makes reachable. No lead needs a lab test, no lane needs a redo, and nothing was queued.

skills loaded: clear-human-communication, qubes-code-quality (references/repos/xen.md) 2026-12-21T00:51Z

## Verdict counts

| Verdict | Leads | Variants (V-003-xx) |
|---|---:|---:|
| refuted | 1 (X44-0027-04) | 0 |
| code-note | 12 | 4 (V-003-02 to 05) |
| needs-lab | 0 | 0 |
| confirmed-source | 1 (X44-0021-02) | 1 (V-003-01) |
| duplicate | 1 (X44-0022-01) | 0 |
| total | 15 | 5 |

By lane: XF44-0021 has 2 leads (one code-note, one confirmed-source), XF44-0022 has 1 (duplicate), XF44-0026 has 2 (two code-notes) and XF44-0027 has 10 (nine code-notes, one refuted). XF44-0023, 0024, 0025, 0286, 0290 and 0298 noted no leads.

## What each kind of result means

The duplicate, X44-0022-01, adds two more callers of the known overflow sink: `SCHEDOP_watchdog`, which wraps only on hosts with a TSC of 4 GHz or more, and `VCPUOP_set_periodic_timer`. The saturating `stime2tsc()` fix in `proofs/xenproject__xen__stime2tsc-overflow` already covers both. If the 16 Dec report gets a follow-up, they can be named there.

The two confirmed-source items, X44-0021-02 and V-003-01, are accounting errors in credit2. They leave `sched_urgent_count` non-zero on two CPUs, which only keeps those CPUs out of deep C-states. Any guest can cause this in normal operation on a host with two or more credit2 runqueues. They are non-security, so a tracker note at most.

The code-notes behind a non-default option, with what they would do if the option were on:

| Lead | Option | Effect with the option on |
|---|---|---|
| X44-0021-01 | `iommu=intpost` on VT-d | an HVM domain with an assigned device (sys-net, sys-usb) can corrupt the posted-interrupt blocking list: host hang, crash, or a stale pointer to a freed vCPU |
| X44-0027-08 | `vpmu=1` on AMD families 10h, 12h, 14h | a guest access to the Fam15h PMU MSRs is an unhandled #GP in Xen, so a host crash |
| X44-0027-10 | `vpmu=1` | two vCPUs of a PV domain that finish each other's vPMU spin forever; in Qubes only dom0 qualifies, since stub domains have one vCPU |
| X44-0027-09 | `vpmu=1` on AMD | an HVM guest's counters also count Xen's own execution |
| X44-0027-01, 02, 03, 05, 06, 07 | `vpmu=1` | smaller: the wrong CPU's counters stopped, PMU access the guest's CPUID removed, a guest masking the PMU interrupt during dom0's profiling, a false success code, a Spectre v1 index pattern, and dom0-only profiling races |

vPMU is "Supported, Not security supported" in SUPPORT.md (XSA-163), and `intpost` is documented as off by default because of unresolved corner cases. The remaining code-notes are hardening gaps reachable under the defaults but with no architectural defect (X44-0026-01 and V-003-03 to 05, all Spectre v1 index patterns), and one path only dom0 or the hardware reaches (X44-0026-02, a `BUG_ON()` in machine-check handling, plus V-003-02).

All lead functions are unchanged in QubesOS/xen `dev-qubes` at `119f9b8f47` and identical in r43, apart from cosmetic changes (`DEVQ-DIFF.txt`). No XSA covers them.

## Spot check of clean rows

All 22 sampled clean rows agree with my own reading of the code (`SPOTCHECK.tsv`). That is three per lane, except XF44-0023 (all 17 rows are unreachable, so none is clean), XF44-0025 (its chunk has no functions) and XF44-0286 (one clean row, sampled). None of the 22 rows misses a guest-supplied value. The sample was drawn per lane with `awk -F'\t' '$7=="clean"' LEDGER.tsv | shuf -n 3 --random-source=<(yes 003)` on copies of the ledgers, and their sha256 matches the lab host's files (`LEDGER-GATE.txt`, `SAMPLE.txt`).

## Ledger audit

`ledger_check.py` passes all ten ledgers on the lab host's own files: rows 51, 42, 17, 17, 0, 6, 21, 18, 14 and 43 (`LEDGER-GATE.txt`).

| Lane | LEDGER.times lines | distinct seconds | first to last row (UTC) | session (dir created to STATUS) |
|---|---:|---:|---|---|
| XF44-0021 | 51 | 7 | 00:15:53 to 00:38:54 | 00:10:41 to 00:47:01 |
| XF44-0022 | 42 | 42 | 00:14:14 to 00:28:37 | 00:10:44 to 00:37:15 |
| XF44-0023 | 17 | 17 | 00:13:09 to 00:18:13 | 00:10:48 to 00:22:30 |
| XF44-0024 | 17 | 17 | 00:13:40 to 00:18:34 | 00:10:52 to 00:20:29 |
| XF44-0025 | missing | - | - | 00:10:55 to 00:26:34 |
| XF44-0286 | 6 | 6 | 00:13:56 to 00:18:08 | 00:10:59 to 00:22:11 |
| XF44-0290 | 21 | 21 | 00:18:50 to 00:25:29 | 00:14:52 to 00:30:01 |
| XF44-0298 | 18 | 18 | 00:17:17 to 00:24:20 | 00:14:56 to 00:27:06 |
| XF44-0026 | 14 | 14 | 00:18:38 to 00:28:53 | 00:15:00 to 00:34:16 |
| XF44-0027 | 43 | 9 | 00:20:28 to 00:29:57 | 00:15:04 to 00:41:30 |

Session starts are the lanes' `started.at` on aws2. Each LEDGER.times has one line per ledger row, with the same function names. XF44-0021 and XF44-0027 wrote their rows in batches of related functions, in file order, at seven and nine points spread over 23 and 9.5 minutes. XF44-0021's last batch, which holds its two lead functions, came after a 14-minute gap. Neither ledger was written in one go.

XF44-0025 has no LEDGER.times because its chunk (`xen/include/hypercall-defs.c`) has no functions, so there is no row to time. Its header-only ledger passes the gate, and the lane reviewed all 44 hypercall-table rows in its TABLE.tsv. A redo would produce the same empty ledger, so I didn't add it to REDO.tsv despite the literal rule about a missing file. `REDO.tsv` has only its header.

## Earlier records used

- The stime2tsc record: tracker `proofs/xenproject__xen__stime2tsc-overflow`, `work/XEN-KITS-PUBLIC/VERDICTS.md` and `council/evidence-stime2tsc.md`, and `ops/completion-2026-12-12/ACTIONS.md:859`.
- EXP-U26's vMCE review (`work/EXP-U26/notes/04-vmce-mca.md`, `covered-clean.md` item 4), which agrees on reach and bounds and doesn't cover speculation.
- XF44-0028, the lane for `vpmu_intel.c`, has its own vPMU leads in another chunk. None duplicates the leads here.
- `docs/submissions.md` lists no issue or PR of ours on these functions.

## Models and steps

| Step | Model |
|---|---|
| Reading leads and code, reach and defect analysis, verdicts | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) |
| dev-qubes and r43 comparison, XSA and tracker checks | Claude Opus 5.5 |
| Variant search (xenidx runs, code checks) | Claude Opus 5.5 |
| Spot check and ledger audit | Claude Opus 5.5 |
| VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, SUMMARY.md, STATUS | Claude Opus 5.5 |

My transcript (`/srv/lanes/XV-003/out.jsonl` on aws2) has 303 assistant messages, all from `claude-opus-5-5`, and no refusal fallback answered. The reviewer lanes' transcripts show `gemini/gemini-4-neon` for every assistant message; the single Opus entry in each is a memory-reflection job started after the review. So this second review comes from a different model family than the first.

## Other notes

- No patch, public text, queue item or proof folder was prepared, so there was nothing to run the style check on for posting.
- Code was read on aws2 (boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636). dev-qubes, the tracker and the lane files were read on the lab host (boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88). No test or demonstration code was written, and no VM was started.
- Evidence files in this directory: `XENIDX-RUNS.txt` (all 43 index runs), `DEVQ-DIFF.txt` (r44 to dev-qubes diff of the lead files), `SAMPLE.txt` (the sample draw and gate output on aws2) and `LEDGER-GATE.txt` (the gate on the lab host).
