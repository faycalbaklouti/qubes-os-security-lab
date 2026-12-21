# XV-022 summary

This lane was the second, other-family review (Claude Opus 5.5) of the leads that the Gemini 4 Neon finder lanes XF44-0206 to XF44-0214 and XF44-0314 noted in chunks X44-0206 to X44-0214 and X44-0314. All 15 LEAD lines have a verdict. Lanes XF44-0206, XF44-0209, XF44-0210 and XF44-0314 had no leads.

## Verdicts

| Verdict | Leads | Count |
|---|---|---:|
| refuted | X44-0207-01, X44-0207-02, X44-0212-04 | 3 |
| code-note | X44-0208-01, X44-0212-03, X44-0213-02, X44-0214-01, X44-0214-02 | 5 |
| needs-lab | X44-0212-01, X44-0212-02, X44-0213-01 | 3 |
| confirmed-source | X44-0212-05 | 1 |
| duplicate | X44-0211-01 (EXP-U16), X44-0211-02 (C-04), X44-0212-06 (advisory 60, qubes-vmm-xen#230) | 3 |

The variant searches found 4 new locations: V-022-01 (needs-lab), V-022-02 (code-note), and V-022-03 and V-022-04 (refuted).

## For a lab lane

None of these items crosses a security boundary under the Qubes threat model. Each effect is on availability or is terminal hardening, and the priority judge should rate any that a lab confirms.

| Item | What a test should show |
|---|---|
| X44-0212-01 | A qube closes its console event channel and rewrites its own `console/backend-id`. One byte of dom0 input on that qube's console PTY then kills xenconsoled with SIGSEGV (NULL handle in `xenevtchn_notify()`, io.c:1054). The unit has no `Restart=`, so logging and consoles stop for every qube. |
| X44-0212-02 | Done while the qube is rate-limited, the same sequence leaves a poll deadline in the past for good. xenconsoled then makes about 1,000 `poll()` calls per second while that qube exists. |
| X44-0213-01 | During `qvm-shutdown`, a qube floods its own `control/shutdown`. libvirtd's libxl drain loop (`watchfd_callback`) may never empty its queue, so the 60 s timeout doesn't fire, other libvirt operations block and memory grows. This is the same chain as LEAD X44-0229-01 (lane XF44-0229), so one run settles both. |
| V-022-01 | `c2 9b` (UTF-8 CSI) and other control bytes from a qube reach `/var/log/xen/console/guest-*.log` unchanged despite `--replace-escape`. Check whether `cat` of the log in dom0's terminal acts on them. |

X44-0212-05 is confirmed from source. All guest console logs share one "needs timestamp" flag, so one qube's output can drop or insert the timestamp prefix in another qube's log. That is log formatting only, with no security impact, and worth a tracker note at most.

## Cross-cutting observation

xenstored charges an unprivileged domain's writes only while some transaction is open (`tools/xenstored/domain.c:369-393`, `wrl_ntransactions`). The rest of the time, a qube can write the nodes it owns as fast as xenstored serves it, and each write produces one watch event per watcher. That is why X44-0213-01 (and X44-0229-01) can't be dismissed on rate grounds, and why the watch flood in X44-0212-04 isn't bounded by the write limiter. The limiter was built to protect transactions, so this is recorded as a note rather than a lead.

## Upstream-only notes (not Qubes)

- **Per-CPU rwlock barriers (X44-0207-01/02).** The fast-path unlock paths of the per-CPU rwlock have no release barrier before the store that lets readers or the writer in. That is harmless on x86, but on Arm it is the same class as XSA-314, whose fix covered only the plain rwlock.
- **Stub-domain console 2 (X44-0214-01).** Its `output` node isn't created on a normal start. With upstream's unconditional dom0 QEMU for stub-domain consoles, whether QEMU ever reads a node created by the stub domain is a QEMU-side question, not checked here.
- **vdispl `unique-id` (V-022-03).** It has the same NULL-skip pattern. Qubes has no vdispl devices.

## Overlaps and corrections

- **X44-0213-01.** This is the same defect as X44-0229-01, reported from the other side of the call chain. X44-0229-02 (the evtchn drain loop) is related.
- **X44-0208-01.** It is related to, but different from, X44-0122-03 (a double read in `p2m_pod_set_mem_target()`).
- **Correction during the review.** I first judged X44-0213-01 refuted, on the assumption that xenstored rate-limits guest writes. `tools/xenstored/domain.c:379-381` shows the limit applies only while a transaction is open, so the verdict became needs-lab.

## Sample of clean rows

27 of 27 sampled clean rows agree, 3 per lane for the 9 lanes that have clean rows. The rows were drawn with `awk -F'\t' '$7=="clean"' LEDGER.tsv | shuf -n 3 --random-source=<(yes 022)`. XF44-0314 has no clean rows (10 not-built, 8 unreachable). As a substitute I checked its `on_each_cpu` (unreachable) and agree.

## Ledger checks

`ledger_check.py` printed OK for all 10 ledgers. Every lane has `LEDGER.times` with one line per ledger row, and the function names match the ledger.

| Lane | Rows | Distinct times | Largest batch | Span of times (min) | Lane start to STATUS (UTC) |
|---|---:|---:|---:|---:|---|
| XF44-0206 | 55 | 8 | 21 | 6.4 | 03:55:45 to 04:09:12 |
| XF44-0207 | 32 | 4 | 13 | 6.2 | 03:55:49 to 04:08:22 |
| XF44-0208 | 46 | 46 | 1 | 15.5 | 03:55:53 to 04:21:59 |
| XF44-0209 | 37 | 11 | 12 | 12.5 | 03:55:56 to 04:13:37 |
| XF44-0210 | 25 | 25 | 1 | 7.9 | 03:56:00 to 04:13:20 |
| XF44-0314 | 18 | 18 | 1 | 7.6 | 03:56:04 to 04:11:47 |
| XF44-0211 | 12 | 4 | 4 | 6.5 | 03:56:08 to 04:11:19 |
| XF44-0212 | 50 | 10 | 10 | 9.2 | 03:56:11 to 04:19:20 |
| XF44-0213 | 27 | 21 | 7 | 7.1 | 04:01:34 to 04:18:36 |
| XF44-0214 | 25 | 22 | 4 | 13.8 | 04:01:37 to 04:24:53 |

Lane start is `/srv/lanes/<lane>/started.at` on aws2, and STATUS is that file's mtime in the lane dir on the lab host. I counted a ledger as written in one go only if every line falls inside one 2-minute window or it has at most 2 distinct times. No lane meets that. XF44-0207 (25 of 32 lines inside 2 minutes, in 4 batches) and XF44-0206 (21 of 55 lines in one batch) wrote in batches but still across the work.

REDO.tsv has only its header: no ledger failure, no sampled clean row that should have been a lead, and no ledger written in one go.

## Model record

| Step | Model |
|---|---|
| Lead verification (15 leads), duplicate and newer-code checks | anthropic/claude-opus-5-5 |
| Variant searches and their review | anthropic/claude-opus-5-5; ranking by the xenidx embedding model Qwen3-Embedding-0.6B |
| Spot checks of clean rows | anthropic/claude-opus-5-5 |
| Ledger gate and LEDGER.times checks | anthropic/claude-opus-5-5, with ledger_check.py |
| All files in this lane dir | anthropic/claude-opus-5-5 |

The source is this lane's transcript (`out.jsonl`): every assistant entry is `claude-opus-5-5` (163 when I counted near the end), and no refusal-fallback model answered. The finder lanes' transcripts show their turns on `gemini/gemini-4-neon`. The only Claude mentions there are the refusal-fallback chain config, a memory-reflection launch and tool output text, so this review comes from a different model family.

## Hosts and scope

- **aws2** (`qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`): source reads in the r44 and r43 trees, xenidx searches, ledger checks.
- **Lab host aws** (boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`): reviewer lane dirs, dev-qubes `119f9b8f47` diffs, tracker and earlier-lane searches, this lane dir.
- I started no lab, VM or test and wrote no test code. Nothing was posted, pushed or mailed, and no queue item was written (no verified security fix and no reply owed).
- skills loaded: qubes-code-quality `references/repos/xen.md` at 2026-12-21T04:55Z, after the first source reads. This lane wrote no patch, commit message, submitted text, tracker note or proof README, so the writing skills and style-check didn't apply and there is no WARN to answer.

## Files

VERIFY.md (verdict lines first), VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, SUMMARY.md, STATUS, and `variants/` with the raw xenidx output.
