# Responses, council RCW2B-1015 round 1 (plan for the revision of QubesOS/qubes-core-admin#1015)

Written by Claude Fable 5.2 on 2026-12-14. Result of the round: blocking, 3 valid critiques (OpenAI, Google
twice), 8 blocking points. Claude Opus 5.5 returned only its opening line and counts as not done. All three
critics chose option A. The answer is commit b297df34 (tree 9b9eb96b) on `main` 54618967 and the revised
PLAN.md. `git diff --shortstat` against the base: +88 for the PR today, +31 for the commit.

## openai/gpt-6.3-astra

- BLOCKING, the exception seen when a preloaded disposable that is still starting is discarded can't be left out
  as "the same path as on main", because the firewall event is a new way into that path: **accepted as a
  check, no code.** The live run gets a case for it: on the patched package the firewall of the disposable
  template changes while a preloaded disposable is still starting and while a request waits for it; on the
  stock package the same is done with a property change, which is the stock way into
  `refresh_outdated_preload()`. If the firewall event fails where the property event doesn't, the handler goes
  and the commit becomes option C. The result goes into the proof and FACTS.md.
- Keep the comparison in `is_preload_outdated()`, reuse `Firewall.__eq__`, place it after the volume loop:
  **done.** The commit cherry-picks onto `release4.3` d092db8b and onto v4.3.53 without a conflict
  (logs/release43-cherry-pick.txt).
- Return at once, like the feature check: **not applied.** With `return differed` CI's pylint reports
  `R0911: Too many return statements (7/6)` for this function (logs/lint, first commit 5a5d3914). Without it
  the function goes on to the property comparison, which doesn't return early either, and a firewall-only
  difference still gives `{"firewall": ["rules"]}` (the test asserts that). A suppression comment would be
  worse than three lines that follow the function's last block.
- One guarded handler, the existing refresh helper, and "a fresh preload is ready before the next request"
  overpromises: **accepted.** FACTS.md says the handler removes outdated preloaded disposables at once and
  schedules the refill after 30 seconds.
- Reject B and keep the tags as a tracker note: **agreed.**
- "`Firewall.__eq__` is exact" and "the safe direction" hide the trade-off: **accepted**, both sentences are
  gone from PLAN.md. FACTS.md says what is compared (the ordered rule list, comments included) and that after a
  qubesd restart a preloaded disposable of a disposable template with custom rules is replaced once, because
  the copied rules aren't saved (our open #1000).
- Tests: mismatch and restored equality in `test_024`, the event on a disposable template and on an ordinary
  qube, three arms: **done** (logs/unit-arms.txt, with two mutations).
- Problem statement and subject: **accepted.** The subject has no prefix and no noun stack: "Discard preloaded
  disposables with outdated firewall", after Ben Grande's f03fe7bc "Discard preloaded disposables with
  outdated props". Bare `QubesOS/qubes-issues#11372`, no `Fixes`.

## ai-gateway/gemini/gemini-4-neon

- BLOCKING, the check next to the `ephemeral-storage` check conflicts on `release4.3` and loads the firewall
  before the volume checks: **accepted**, see above.
- BLOCKING, the equality isn't exact for expiring rules: **accepted, out of scope, recorded as a limit.**
  Checked in the unit environment (logs/expiry-scratch.txt): when a rule expires on the disposable template
  while a preloaded disposable waits, both rule lists still hold the expired rule and compare equal, so the
  preloaded disposable isn't replaced, while its net qube still has the rule's entry from its start. The same
  holds for every disposable started before the expiry, preloaded or not: a copied firewall has no expiry
  timer. That is in `qubes/firewall.py` and is the subject of our open #999. Nothing in the commit message
  claims expired rules are handled.
- BLOCKING, subject prefix, "template" for "disposable template", and c7ad6884 as precedent: **accepted.** No
  prefix; the commit body says "disposable template" each time; PLAN.md cites f03fe7bc and 4bb6e66a only.
- BLOCKING, the plan doesn't settle the PR text, the tag and the commit body: **accepted.** The commit body is
  in commit-msg.txt (7 lines, the mechanical check has no warning). This lane doesn't write the PR text. Its
  FACTS.md carries what the text needs: the title (the commit subject plus `[sec:mid]`, the tag the
  cross-family kind check confirmed for this PR), the four security grounds, that Qubes OS 4.3 is affected and
  the commit cherry-picks cleanly, the verification with its proof link, the limits, the models.
- BLOCKING, the handler test must also cover the guard, and the plan must list CI and the verification steps:
  **accepted.** `test_014_dvm_preload_firewall_changed` checks both cases on the fixture's own qube, and the
  second mutation in logs/unit-arms.txt shows the guard is tested. PLAN.md lists the verification.
- Discarding against updating a waiting disposable's firewall in place: **added to the trade-offs.**
- History: one commit on current `main` replaces cf724bf8, no fix-up or merge commit, signed by the judge,
  pushed once: **in push.md.**
- Integration test in `qubes/tests/integ/dispvm.py`: **not added.** Integration tests run only on a test
  machine; the live run on the installed package covers the scenario, and a maintainer who wants one can ask.
- Wording points for the PR text, and one clause on why the tags are left out: **passed on in FACTS.md.**

## ai-gateway/gemini/gemini-4-carbon

- BLOCKING, the title tag and the security grounds: **accepted**, see above.
- BLOCKING, the live result of 12 Dec ran the old +88 patch, so the new commit needs its own run: **accepted.**
  A fresh `qubes-core-dom0` package (v4.3.53 plus this commit) runs in three arms, stock, patched and stock
  again, with qubes named by role and the five must-keep-working checks of DECISION.md. Unit arms, CI against
  `main` and the cherry-pick check are done. **Not applied:** a "neutral" package release tag. `pr1015` is the
  public PR number, not a lab or lane name, and it tells the reader which build is installed.
- The five code decisions: kept, except the early return (see the pylint answer above).
- Structure of the PR text and the faults of the current body: **passed on in FACTS.md.** The paragraph about
  the exception is replaced by the result of the new live case.
- A PR title that states the symptom: **not applied.** The description skill sets the PR title to the commit
  subject plus the tag (D2.1).
- Reuse `self.appvm` for both cases of the handler test: **done.**
- c7ad6884 isn't maintainer precedent: **accepted**, see above.
- Wording of the commit body: it was written again from scratch.
