# XV-R03: summary

I checked all 15 LEAD lines of the three Gemini 4 Neon redo lanes XF43-0010-R, XF44-0217-R and XF44-0249-R against the r43 and r44 code, dev-qubes `119f9b8f47`, the XSA history and earlier lane records. One lead is new and needs a lab test: xenstored's `check_store()` can never delete an orphaned per-transaction node (X44-0249R-06). Twelve repeat leads that earlier verifiers already judged, and I agree with each of those verdicts. Two are refuted. The variant search found one more latent defect (V-R03-01, code-note). All 18 sampled clean rows hold up, all three ledgers pass the gate, and no lane needs a redo. I ran no tests and wrote no test code.

## Verdicts

| Verdict | Count | Leads |
|---|---:|---|
| refuted | 2 | X43-0010R-01, X44-0217R-03 |
| code-note | 0 | |
| needs-lab | 1 | X44-0249R-06 |
| confirmed-source | 0 | |
| duplicate | 12 | X43-0010R-02, X43-0010R-03, X44-0217R-01, X44-0217R-02, X44-0217R-04, X44-0249R-01 to -05, X44-0249R-07, X44-0249R-08 |

The earlier verdicts behind the 12 duplicates break down as follows. Four are needs-lab: V-023-01, X44-0248-01, X44-0249-02 and X44-0253-04. Six are code-note: X44-0016-01, X44-0016-02, X43-0065-03, X44-0249-04 (twice) and X44-0249-06. One is a tracker fix (V-023-03, dbebc8f). One combines a refuted and a code-note verdict (X44-0249-03 and X44-0253-01). My own reading matches every one of them. Variants add V-R03-01 (code-note).

## What matters most

1. X44-0249R-01, which is X44-0248-01 (needs-lab, already on XV-026's lab list). Any qube can make dom0's xenstored abort by growing one of its own nodes past its memory quota. `do_set_perms()` resets errno to 0 just before the failing `write_node()`, returns 0 without a reply, and `assert(conn->in == NULL)` fires. I traced the chain again on Claude. The wave's own builds of xenstored for both trees import `__assert_fail`, so the assert is compiled in.
2. X44-0249R-04 and X44-0249R-05, which are X44-0249-02 and X44-0253-04 (needs-lab). One qube, or two cooperating ones, makes xenstored run a full store check on every XS_RM sent inside a transaction.
3. X44-0249R-06 (new, needs-lab, low impact). Since 549c4238b9 (2023-07-24), `clean_store_()` passes the key cut at its first `/` to `db_delete()`. So `check_store()` never removes an orphaned transaction copy. With the X44-0249R-05 sequence, two cooperating qubes can leave up to one memory quota in dom0's xenstored per lifetime, for as long as it runs. The fix needs care, because of V-R03-01.
4. X44-0217R-01, which is V-023-01 (needs-lab). In every driver domain, xl devd's removal of a client's device exits at once because of Qubes patch 605.

## Corrections to earlier lane records

- XV-026, X44-0253-04 (a Gemini-only verdict). The first `check_store()` does not delete the transaction copy, because `clean_store_()` cuts transaction keys to `<gen>`, which `check_transactions()` marks reachable (core.c:2420-2424, transaction.c:594-597). The repeated `corrupt()` loop still happens, because each later XS_RM fails again in `delnode_sub()` on the missing owner. The verdict stands.
- XV-002, X44-0018-01. HVM and PVH guests can call domctl; it's in the hvm32 and hvm64 columns at hypercall-defs.c:278 in both trees, not -ENOSYS as its text says. The effect and the code-note verdict don't change.
- A note, not a redo, because the row is outside the sample: XF44-0249-R's `hash_from_key_fn` row calls unkeyed hash collisions "bounded by per-domain node/transaction/memory quotas". That understates V-026-02 and X44-0254-01 once `check_store()` can be triggered on every request (X44-0249-02).

## Sample and ledger checks

ledger_check.py passes on every ledger: `OK X43-0010 rows=47`, `OK X44-0217 rows=44`, `OK X44-0249 rows=48`.

| Lane | Rows | Write batches (rows at most 2 s apart) | Most rows in one second | LEDGER.times span | Session (first to last assistant message) |
|---|---:|---:|---:|---|---|
| XF43-0010-R | 47 | 8 (rows stamped 1 s apart) | 1 | 08:26:42-08:38:47 (12.1 min) | 08:22:32-08:47:35 (25.1 min) |
| XF44-0217-R | 44 | 10 | 8 | 08:27:45-08:38:11 (10.4 min) | 08:22:37-08:46:38 (24.0 min) |
| XF44-0249-R | 48 | 9 | 9 | 08:34:23-08:48:12 (13.8 min) | 08:22:40-09:01:11 (38.5 min) |

None of the three files is missing, and none has all its times within a few minutes, so by the brief's test none was written in one go. None was written one row per function either. XF43-0010-R stamped five functions in five seconds, which only a script can do. So I sampled the extra 3 clean rows per lane anyway, 6 per lane in all, and marked them "extra sample" with the batch pattern in SPOTCHECK.tsv.

All 18 sampled rows agree with my reading, so REDO.tsv has only its header. The commands, run in each lane's copy of LEDGER.tsv:

- First sample: `awk -F'\t' '$7=="clean"' LEDGER.tsv | shuf -n 3 --random-source=<(yes R03)`
- Extra sample: the same over the clean rows without the first three, `... | awk -F'\t' '$1!~/^(f1|f2|f3)$/' | shuf -n 3 --random-source=<(yes R03)`

## Model record

| Step | Model (from my transcript) |
|---|---|
| Reading the reviewer lanes, tracing each lead in r43, r44 and dev-qubes, the XSA and earlier-report checks | anthropic/claude-opus-5-5 |
| Variant searches (xenidx.py similar and query runs, plus two scans by hand) and reading their hits | anthropic/claude-opus-5-5 |
| Clean-row samples, ledger gate, LEDGER.times check, model check of the reviewer transcripts | anthropic/claude-opus-5-5 |
| Writing VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv and this summary | anthropic/claude-opus-5-5 |

/srv/lanes/XV-R03/out.jsonl on aws2 held 179 assistant messages when this file was written, all `anthropic/claude-opus-5-5`, with no error turns and no refusal fallback. The reviewer lanes ran entirely on `ai-gateway/gemini/gemini-4-neon`: XF43-0010-R 168 messages, XF44-0217-R 147, XF44-0249-R 204. So this review is from another model family.

The earlier verdicts I cite came from Claude Opus 5.5 in XV-002, XV-023, XV-024, XV-028 and XV-033, and in XV-026's second pass for X44-0248-01 to X44-0252-05. XV-026's X44-0253-01 and X44-0253-04 were Gemini-only. For those two, my reading here is the first one by Claude.

## Hosts

- aws2 `qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636: the trees, xenidx.py, the ledger checks, and these notes.
- aws lab host, boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88: the reviewer lane dirs, dev-qubes (`git show`, `git log -L`), the earlier lane records and the tracker, read only, and `nm -D` on the wave's own xenstored builds. No lab was booted and no capacity was taken.

skills loaded: qubes-code-quality repository guide references/repos/xen.md 2026-12-21T09:45Z. I read it after the code review had started, not before the first read as the lane rules ask. This lane writes no patch, commit message, submitted text, tracker note or proof README, so the SKILL.md files of qubes-code-quality, qubes-description-quality and clear-human-communication weren't needed, and no style-check run applies.

## Files

- VERIFY.md: the 15 verdict lines first, then the reasoning per lead with file:line.
- VARIANTS.md: V-R03-01 and the record of all searches.
- variants/: the 39 raw xenidx outputs.
- SPOTCHECK.tsv: 18 rows.
- REDO.tsv: header only.
- STATUS.

Nothing was queued, posted or mailed, and there is no proof folder.
