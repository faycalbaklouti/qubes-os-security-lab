# QubesOS/qubes-core-admin#999: decision

Decision: **keep the code, split the commit into three** (kind `pr-revision`: the commits change, the tree doesn't). Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3) on 16 Dec 2026.

## The PR today

"firewall: schedule rule expiry on load and clone [sec:mid]", head 31f22512 on main 54618967, one commit, +111 -14 in four files (`qubes/firewall.py` +21 -12, `qubes/vm/mix/net.py` +11, and their two test modules). It fixes QubesOS/qubes-issues#11319: a temporary firewall rule stays in force in the net qube after it expires when qubesd restarts before the expiry, or when a disposable inherits it from its disposable template, because only `Firewall.save()` arms the expiry timer.

Thread: marmarek's review of 11 Dec (changes requested: three passes over the rules and code copied from `save()`; then "It's okay to simply always load firewall on domain load"). Both points were answered on 11 Dec. On 15 Dec the PR was rewritten from +589 -26 to the present +111 -14, and our reply asked him whether he still wants `_expire_rules()` to remove the expired rules and return the next expiry instead of the single scheduling helper (https://github.com/QubesOS/qubes-core-admin/pull/999#issuecomment-7736512086). He hasn't answered (GitHub snapshot of 16 Dec 03:03 UTC). The only other comment by a person is his "PipelineRetry" of 11 Dec.

## Why the code stays

- It is what I would write. `Firewall` owns the rules, `save()` already drops expired ones and fires `firewall-changed`, and one helper, `_schedule_expire_rules()`, computes the next expiry and arms the timer for `load()`, `clone()` and `save()`. The timer callback only calls `save()` and skips a qube removed in the meantime. `domain-load` loads every firewall, as marmarek asked, and logs a warning for a file it can't load.
- The design question is his to answer. Rewriting it to his literal sketch before he answers would answer our own question for him, and it would need a new live run.
- Three shape rounds of 14 Dec on this tree (COUNCIL/REV-999-SHAPE) and the shape round of this lane (COUNCIL/RESUBMIT-V3-core-admin-3-PR-999-shape, round 1, GPT 6.3 Astra: ship, tree 66e8a93b) found nothing to remove.
- The code was written by Claude models: Claude Fable 5.2 in lane REV-999-DEDUP, attempts 2 and 3, from a draft by Claude Opus 5.5 in attempt 1 (transcripts on aws2, /srv/lanes/REV-999-DEDUP/attempt-1/out.jsonl, attempt-2/out.jsonl and out.jsonl). The Gemini 4 Neon fallback of 14 Dec 16:15 UTC onward in that lane wrote only internal files and packaged logs with existing scripts; it edited none of the four files (checked in its tool calls).

## What changes: the commits

The 15 Dec rule puts tests in their own commits and wants every commit to pass on its own. A plain "fix, then tests" order doesn't work here: main's `test_006_auto_expire_rules` fails on the fix alone, because it gives its rule a 1970 timestamp (`loop.time() + 5`) that `save()` now drops from `self.rules`, and because its timer never ran (offline mode). So:

| Commit | What | Passes on |
|---|---|---|
| d888a220 `tests: run the expiry timer in test_006_auto_expire_rules` | `TestVM` is in its app's domains; `test_006` gets a real timestamp, leaves offline mode, runs its timer and checks the rules saved after the expiry. Written in this lane. | main and the fix |
| eb0875cb `firewall: schedule rule expiry on load and clone` | the two production files of 31f22512, unchanged, with its message minus the two sentences on `test_006` | needs commit 1 |
| 1d1fa49d `tests: firewall rule expiry after load and clone` | the four new tests of 31f22512, and `test_006` checks the firewall's own rule list again, as on 31f22512 | needs the fix |

The plan round (COUNCIL/RESUBMIT-V3-core-admin-3-PR-999-plan, round 1, GPT 6.3 Astra) asked to keep the in-memory check of `test_006`, which fails without the fix; it is back in the last commit. The final tree is the tree of 31f22512, byte for byte: 66e8a93b8dc23cb6823d4fa5112b6f765243a8ed. `git diff --shortstat` against the base: 4 files changed, 111 insertions(+), 14 deletions(-), before and after.

## Checks

- CI's commands per commit in the Fedora 41 test container (`ci/` of the proof folder): every commit has main's 50 failing test IDs (storage tests the container can't run) and nothing else; pylint, mypy and black are clean.
- Unit arms (`qubes/tests/firewall.py`, `qubes/tests/vm/mix/net.py`): with main's code and the final tests 5 failed, 65 passed; on the final tree 70 passed; with the fix commit reverted 5 failed again (the same five). Commit 1's tests pass with main's code (66 passed).
- style-check: commit messages 0 failures (one WARN, `prefix`, answered in NOTES.md); shape 0 failures (WARN `size` and `old-tests`, answered in NOTES.md).
- No new live run: the production files are the ones the live runs of 14 Dec tested as the backport to 4.3.53 (backport-equivalence.txt in the published proof).

## No reply

Nobody asked for this change, and the open question in the thread is ours. The force-push that only re-splits the commits goes out without a comment.

## Text

The body is written again by prose_writer.py from FACTS.md (this folder), then a cut-only prose round. The title stays: `firewall: schedule rule expiry on load and clone [sec:mid]`.
