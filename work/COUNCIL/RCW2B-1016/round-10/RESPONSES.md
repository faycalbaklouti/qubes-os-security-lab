# RCW2B-1016 round 10 (shape): answers

Written by Claude Opus 5.5 on 15 Dec 2026, attempt 8 of the lane (writer-gate session; Claude Fable 5.2 and
5.1 aren't answering).

## Result

`RESULT: clean` (3 valid critiques, 0 blocking points) on tree 8e99ab47c6b7a3ba9fb8089619dd075f93744a87,
commit 074da490 on `main` 54618967. GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon all gave the verdict
`ship`. The code's authors are Claude Fable 5.2 and Claude Opus 5.5, both Anthropic; all three critics are from
other families (OpenAI, Google).

Nothing changed after this round. `git diff --shortstat 54618967` is 5 files, +118 -1 before and after it.
This tree is the one that ships, and any later edit needs a new shape round.

## GPT 6.3 Astra (non-blocking points; none asks for a change)

- Smallest fix, state ownership, existing helpers, deletions: they agree with DECISION.md, which records the
  duplication count (the constant and the wait/kill block: 0 places on base, 2 on head, one per script; the
  two scripts are separate programs that share no module). No change.
- Behaviour beyond the hang: both scripts now end a call that runs past 20 s, slow answers included, and
  `qvm-sync-clock` refuses a date followed by enough data to fill the pipe (case 7b); `qubes.GetDate` can
  still pass on a date before it exits 1 (case 7a). Accepted as facts. FACTS.md item 7 (Limits) had case 7a
  and 7b; it now also says that an answer slower than 20 s fails.
- Verification: agreed. In the bursts the number of calls served with the commit stays within the range of
  the stock runs (FACTS.md item 6 gives each number), not every caller served, and FACTS.md now says it that
  way. The two extra passes in the full suite (1073 on `main`, 1075 on the
  commit) are the two new tests.
- Commit message: ships as written. No change.

## Gemini 4 Neon, Gemini 4 Carbon

`NON-BLOCKING: none`. Their lists of behaviour changes match GPT's and FACTS.md. No change.
