# RCW2B-1016 round 9 (shape): answers

Written by Claude Opus 5.5 on 15 Dec 2026, attempt 8 of the lane (writer-gate session; Claude Fable 5.2 and
5.1 aren't answering).

## State of this round: incomplete

The council process started at 10:50 UTC on tree 8e99ab47c6b7a3ba9fb8089619dd075f93744a87 (commit 074da490)
and ended with the lane session at 11:06:00 UTC, before it wrote SUMMARY.md or copied the round to the lab
host. What came back:

| critic | answer | blocking points | verdict |
|---|---|---|---|
| openai/gpt-6.3-astra | complete, 10:51 UTC | 0 | ship |
| ai-gateway/gemini/gemini-4-neon | complete, 11:00 UTC | 0 | ship |
| anthropic/claude-opus-5-5 | empty file, 10:54 UTC | - | - |
| ai-gateway/gemini/gemini-4-carbon | started 11:00:35 UTC as the spare, not finished | - | - |

A round without the tool's result doesn't count, so round 10 reviews the same tree again in a full run. The
tree and the commit message haven't changed since this round started. The leftover work folder of the
unfinished Carbon critic was removed; council.py removes it after every critic.

## GPT 6.3 Astra

- Smallest fix, state ownership, existing helpers, deletions: no point to answer; no change.
- Behaviour beyond the hang. The 20 s limit also ends slow answers. Waiting before `read(36)` means that an
  answer longer than the pipe buffer runs into the limit instead of setting the clock from its first 36 bytes.
  The bursts don't show that every caller gets the time. Accepted as facts, no code change. FACTS.md has the
  second under "Limits" (case 7b of live-21 to live-23: stock set dom0's clock 120 and 119 s ahead, the
  commit exited 1 after 20.1 s and left it unchanged), and DECISION.md has it under "Changes beyond the
  reported hang". The first follows from the limit itself (FACTS.md item 4: both scripts give up after 20
  seconds; item 5: the answer is one `date` call). The bursts are described as "as many served with the
  commit as on stock", not as all served (DECISION.md, item 2 after the live runs). A normal `qubes.GetDate` answer is one date line, so only a clockvm that misbehaves sends more.
  Not using its answer is the same outcome as for a clockvm that stalls.
- Verification: "I did not verify a completed final-tree suite." That run had finished at 10:57 UTC.
  `logs/ci-final.txt` has the full suite on 074da490 (14 failed, 1075 passed, 36 errors) and on `main`
  54618967 (14 failed, 1073 passed, 36 errors). The same 50 test ids fail in both, and the diff of the two id
  lists is empty. `logs/unit-arms-final.txt` and `logs/lint-final.txt` are on the same tree. All three go to
  round 10 as context.
- Commit message: ships as written; no change.

## Gemini 4 Neon

No blocking or non-blocking point. Its list of behaviour changes (answer 5: date then the call stays open,
date then more than a pipe buffer, an answer slower than 20 s) matches GPT's points and FACTS.md. No change.
