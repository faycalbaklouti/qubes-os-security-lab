# Responses, council RCW2B-1016 round 1 (plan for the revision of QubesOS/qubes-core-admin#1016)

Written by Claude Fable 5.2 on 2026-12-14. Result of the round: blocking, 3 valid critiques (Anthropic, Google
twice), 10 blocking points. GPT 6.3 Astra ran into the time limit and counts as not done. All three chose
option A. The answer is commit 729f95fe (tree d985c600) on `main` 54618967 and the revised PLAN.md.
`git diff --shortstat` against the base: +184 -5 for the PR today, +112 -1 for the commit.

## anthropic/claude-opus-5-5

- BLOCKING, the trade-off left out that `main`, and so A, serves about 31 simultaneous calls: **accepted.**
  PLAN.md says it, with the 31 of 60 from our run of 12 Dec and that only core-admin-linux#253 raises the
  limit. The must-keep-working item is now "24 callers at once all get the time", below that limit, in both
  arms. A 60-caller run with #253 installed belongs to #253's proof and isn't repeated here.
- BLOCKING, our issue #11373 asks for the lock and shows the lock version's traces: **accepted, for the prose
  step.** This lane writes no issue text. FACTS.md lists what the issue has to change: title and Expected
  state the problem and the bounded wait, which part #1016 and #253 each cover, and the lock traces replaced by
  the new run.
- Evidence: **accepted.** PLAN.md cites c421dc2a and 6da06d42, and no longer says that no script has a lock
  file, calls Rusty Bird or Demi Marie Obenour maintainers, or quotes #999.
- Why the PR stays open: **added** to PLAN.md, with "closing it is the judge's and the maintainers' call".
- "qrexec-client's default connection timeout is also 10 s": **accepted**, it is the reason given in the code
  comment and the commit body.
- A real suspend and resume: **not run**, and named as the one untested item. The lab is nested and a remote
  machine that suspends can't be woken from here. The run with 24 simultaneous callers stands in for the burst.
- `test_210_time_sync` before and after: **accepted if the integration tests run in the lab**; the result, or
  the reason it didn't run, goes into the proof.
- Assert the kill and the exit code instead of elapsed time: **done** in both tests. The mock has no spec, so
  `klass` needs no entry.
- The timer must cover the context manager's wait: **superseded.** There is no timer. `qvm-sync-clock` waits
  for `qrexec-client` with the limit before it reads, inside the `with` block, so the read and the wait at the
  block's end are both bounded.
- A message that says what happened: **done**, "ClockVM {} timed out, aborting!" in the file's own form.
- `run_service_for_stdio(timeout=)`: **named** under option C with the reasons it doesn't fit.
- Subject: **accepted as proposed**, "Stop waiting for a clockvm that never answers".
- Header with a copyright line, `load_tests`, `%files`, black, pylint: **done.**
- Whether 4.3 is affected: both scripts are identical on `release4.3`; the cherry-pick is checked before
  FACTS.md says more.
- The title tag after the rewrite: **passed on** to the priority judge through the queue item.
- Wording for the PR text: **passed on** in FACTS.md.
- Passing on the exit code of `qrexec-client`: **not taken** (a change beyond the bug).

## ai-gateway/gemini/gemini-4-neon

- BLOCKING, a clockvm that sends a valid date and then stalls would still get its date accepted, and a timeout
  would be reported as an invalid length: **accepted, fixed in the two waits.** After the time limit the script
  kills `qrexec-client`, prints the timeout message and exits 1 before it reads anything. The test for
  `qvm-sync-clock` uses exactly that answer (a date, then a stall): on `main` it fails because the clock
  would be set.
- BLOCKING, `load_tests` and `%files` for the new module: **done**, in the same commit.
- BLOCKING, the subject: **done**, 45 characters, no prefix.
- Reap the killed child in `qubes.GetDate`: **done** with `p.wait()` after `p.kill()`.
- Test details: exit status 1 and death by SIGKILL are asserted in both tests; the date-then-stall case is the
  `qvm-sync-clock` test. **Not applied:** asserting the stderr text (it would pin wording), and a fallback
  to installed paths, because the neighbouring `rpc_import.py` loads its script from the source tree the same
  way.
- Commit body, the 4.3 note, one force-push: the body has 6 lines; the rest is in push.md and FACTS.md.
- Wording faults in the plan: PLAN.md was written again.

## ai-gateway/gemini/gemini-4-carbon

- BLOCKING, the same point about `qvm-sync-clock`: **accepted**, see above.
- BLOCKING, the subject: **done.**
- BLOCKING, registration, header and what the tests assert: **done**, see above.
- BLOCKING, a new live run and CI for the rewritten tree: **accepted.** Unit arms and the mutation are in
  logs/unit-arms.txt; CI's four commands run on the commit; pylint reports the same 7 messages for the two
  scripts on `main` and on the commit; the live run uses a fresh package and qubes named by role.
- BLOCKING, the PR title and body aren't specified: **accepted as facts.** This lane writes no PR text;
  FACTS.md carries the title (commit subject plus the tag), the symptom, the limit of the fix, #253, the 4.3
  note, verification and models.
- A context manager in `qubes.GetDate`: **not applied.** The existing line stays untouched, the killed child
  is reaped by `p.wait()`, and the script exits right after.
- The two evidence corrections (`admin.vm.Console` has a lock file; what #520 was about): **accepted**, both
  claims are gone from PLAN.md.
- Commit body size and wording: 6 lines, written again.
