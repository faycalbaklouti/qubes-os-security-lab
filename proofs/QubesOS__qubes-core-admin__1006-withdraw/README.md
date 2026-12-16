# QubesOS/qubes-core-admin#1006: why it was withdrawn, and the open cases

QubesOS/qubes-core-admin#1006 tried to stop qmemman from rewriting nearly every memory target on each meminfo update when memory is plentiful (QubesOS/qubes-issues#11121). Every review round of the rework found a new case where the change leaves a target wrong that main's code corrects. We withdrew the PR because the approach needs a design discussion first. This page lists those cases.

Every case below ran on 16 Dec 2026 against qmemman's own modules with Xen and the clock mocked, in the Fedora 41 CI container of qubes-core-admin. None ran on a live Qubes OS system.

## Why the cases keep coming

On main, `is_balance_req_significant()` adds the change in Xen's free memory to the sum of target changes. When memory is plentiful that term is nearly always large, so main balances again on almost every report. That is the cost #1006 set out to remove. The same term is also how main corrects a target left wrong by an earlier balance. Once the change stops counting free memory, each wrong state that main used to repair on the next report needs its own rule. Review kept finding more of them.

## Cases the unshipped branch handles

| Case | What went wrong | Handled by |
|---|---|---|
| A maxmem raised by 64 MiB | counted as 128 MiB against the 150 MiB threshold, so the qube never got the new memory | a changed maxmem balances at once |
| A maxmem changed before the first balance after qmemmand starts | no maximum was recorded yet, so the change was never seen | a qube that was never balanced counts as changed |
| A maxmem lowered by 64 MiB | the qube stayed above its new maximum | the maxmem check works in both directions |
| Memory pressure | the new sum could skip a balance that main makes | main's sum stays in use when memory is short |
| A failed Xen query in the postponed-balance thread | the thread died, and postponed balances stopped | the thread logs the error and goes on |
| A maxmem changed while a balance waits for a donor | the recorded maximum wasn't the one the targets came from | the maximum is copied before the wait |
| A donor that doesn't free memory in time | the timeout path returned before recording the maximum | the timeout target goes through the common path |

## Open cases

A donor that doesn't free memory in time can leave a qube above its unchanged maxmem. On a timeout, the balance hands the waiting qube all free memory above Xen's reserve. Neither the computed target nor the qube's maxmem bounds it. Main does the same, then corrects it on a later report once more memory is free. The branch never corrects it, because the recorded maximum matches and the target change stays under the threshold:

```
# two qubes hold 2000 MiB, use 1900 and 100 MiB, maxmem 3000 and 2000 MiB, 100 MiB free;
# the donor never shrinks, 1100 MiB are free from the fifth wait, 1300 MiB after the first balance
main fb2b66d8
T 1000.0 sleeps 5 target1 3041.476 MiB maxmem1 3000 MiB target writes 2
T 1010.0 sleeps 5 target1 3041.476 MiB maxmem1 3000 MiB target writes 0
T 1020.0 sleeps 5 target1 3000.000 MiB maxmem1 3000 MiB target writes 1
branch 43a97eab
T 1000.0 sleeps 5 target1 3041.476 MiB maxmem1 3000 MiB target writes 2
T 1010.0 sleeps 5 target1 3041.476 MiB maxmem1 3000 MiB target writes 0
T 1020.0 sleeps 5 target1 3041.476 MiB maxmem1 3000 MiB target writes 0
```

Capping the timeout target at the computed target would fix this case, but it changes main's timeout behaviour too, so it is a separate change. Full output: [repro-round3.txt](repro-round3.txt).

The memory reservation on reboot also interacts with this change. On main, `save_mem()` compares Xen's integer domain ID with the string from the qmemman socket and indexes a list as a dictionary, so qmemman refuses every reservation request. Once that is fixed, an unclaimed reservation is released only inside `do_balance()`. With fewer balances, an idle host then needs a scheduled balance to release it.

Nothing in qmemman's existing thresholds gives the 5 s interval or the 300 MiB growth limit. We didn't measure the final branch on a live system.

## Files

- [final.diff](final.diff): the unshipped branch against main fb2b66d8. Its first commit adds tests that pass on main, and the second holds the change. All 16 qmemman tests pass on it. The full suite fails the same 50 storage tests as main, in a container without loop devices.
- [repro-round3.txt](repro-round3.txt) and [repro-round3.py](repro-round3.py): the open timeout case above.

Written with AI assistance: the cases were found by AI review rounds and reproduced by the AI in the CI container with mocked Xen, and nothing was checked by hand.

<!-- models: QubesOS/qubes-core-admin#1006 -->
## Models used for each step of QubesOS/qubes-core-admin#1006

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution record: no lane or session ties the original finding to a model) |
| verification | Claude Opus 5.5 and Gemini 4 Neon before posting (attribution record: L1-e2e-dom0, EXP-U17-ver), Claude Opus 5.5 (this lane, 16 Dec: CI container runs, mutation arms, the reproduction of the open timeout case with mocked Xen; transcripts out.jsonl and attempt-*/out.jsonl on aws2 show only Claude Opus 5.5) |
| code | original PR code by Claude Opus 5.5 (attribution record, DEEP-ATTRIB transcript match); the unshipped rework 8bfe8b2b by Claude Opus 5.5 in this lane; nothing is pushed |
| review | Claude Opus 5.5 before posting (attribution record: JQ8-1006), GPT 6.3 Astra (this lane: plan round 1, patch rounds 1-3, shape rounds 1-2, r2-patch rounds 1-3, all blocking; withdraw reply rounds 1 and 2: cut and reader, clean) |
| text | withdraw comment by Claude Opus 5.5 (prose_writer.py --kind reply, clean context, model=claude-opus-5-5, rewritten after the hold from the corrected fact sheet; Fable unavailable at the writer gate), the disclosure sentence by Claude Opus 5.5 (this lane), cuts by GPT 6.3 Astra (reply rounds 1 and 2); public page of open cases and tracker notes by Claude Opus 5.5 (this lane) |
| kind judgement | [perf:mid] stays on the title; no security claim (Claude Opus 5.5, this lane) |
| decision | withdrawal decided by the orchestrator on 16 Dec 10:43Z (ORCHESTRATOR-DECISIONS.md), after r2-patch round 3 blocked on a new case reproduced in this lane |
<!-- /models: QubesOS/qubes-core-admin#1006 -->
