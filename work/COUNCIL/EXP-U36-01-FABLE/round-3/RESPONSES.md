# Responses to council round 3 (issue, PR and commit message), EXP-U36-01-FABLE

Author of the texts and of the revised commit message: Claude Opus 5.5. Patch and test: Claude Fable 5.2; the tree is unchanged (38f107f496626a5c92541174a4bcc3f8f54e8b49).

Valid critiques: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon. The slot booked as Claude Fable 5.2 ran on Claude Fable 5.1 and returned an unfinished answer, so council.py counted it as failed and ran Gemini 4 Carbon instead. It is not counted or credited. All three valid critiques keep option A and `[sec:low]`, and none asks for a code change.

Outcomes: fixed (with the change made) or rejected (with the reason and its evidence). `git diff --shortstat fb2b66d8` is the same before and after the round (3 files changed, 39 insertions(+), 6 deletions(-)). Only the texts, the commit message and the unit test logs changed: the unit tests were run again with neutral directory names and gave the same results.

## GPT 6.3 Astra

Blocking
1. The OpenURL/OpenInVM paragraph overstated the scope and misquoted the policy comment. Fixed. The paragraph is gone from the visible issue. The fold intro now states only the evaluation: "In A, `qubes.OpenURL` and `qubes.OpenInVM` to `personal` evaluate to `ask`, and with the `anon-vm` tag `80-whonix.policy` denies both calls (lines 38 and 43)". It links the add-on file at cc2b3689 and quotes nothing.
2. "the same running qube still gets `Request refused`" conflated two runs. Fixed: "With this commit, the call is still refused after the change, and the tags follow the new template at shutdown."
3. Summaries instead of complete output. Fixed where it fits.
   - Complete in the PR: the three live runs, three of the four focused unit test runs, and the black and mypy output of both trees.
   - Cut to their ends, marked `[... N lines ...]`, each with a direct link to its complete log in the proof folder: the fourth unit run (fix reverted, whose two failures are the ones the second run shows in full), the pylint reports and the full-suite runs. The pylint reports contain no messages, and the fold shows their "Messages by category" tables (0 convention, refactor, warning, error) and the 10.00/10 rating.
   - Size: with everything complete, the body would be about 66,700 characters once the links are filled in, over GitHub's 65,536 limit. It is now 61,452, about 62,600 after `finalize.sh` fills the links. `finalize.sh proof` now also fills the folder permalink `TRACKER_PROOF_URL`, which post_apply's placeholder check also catches. A scratch run showed every link pointing at a file that exists in the proof folder.
4. Internal names in the folds.
   - Checkout paths: fixed. The four unit checkouts ran again with neutral directory names (`/work/main`, `/work/main-new-test`, `/work/fix`, `/work/fix-reverted`, `scripts/unit-checkouts.sh`). The results and trees are the same: 42 passed (a3396fc5), 2 failed (220e1800), 42 passed (38f107f4), 2 failed (220e1800). The PR and the proof folder carry the new logs. The old ones stay in the lane folder.
   - Disposable names `disp8755`, `disp53`, `disp2674`: rejected. They are the names Qubes OS gives unnamed disposables ("Unnamed disposables have their names in the format disp1234", `qubes/vm/dispvm.py:166`), not names we chose, and they identify nothing outside the run. Renaming them would make the verbatim trace differ from what `qvm-ls` printed.

Non-blocking
5. Openings put the condition first. Fixed in both texts: "The Whonix and Kicksecure extensions update the tags of a running qube as soon as an administrator changes its template, although the qube runs the old system until it shuts down."
6. The reverse change as further examples. Fixed: those examples are gone from the visible issue. One sentence points to them ("The trace below also shows the reverse change and the Kicksecure tag"), and the fold intro names sections A, B and C.
7. Expected behavior didn't bridge shutdown and next boot. Fixed: "The qube keeps its `anon-vm` tag while it runs. Its tags follow the new template when it shuts down, and it boots the new template on its next start." The #870 quote follows.
8. One limit sentence joining two qualifications. Fixed: it ends after "code execution". The shutdown qualification is in Expected behavior in the issue and has its own sentence in the PR grounds ("The new policy would apply anyway from the next start, when the qube runs the new template.").
9. The focused test result was left implicit. Fixed: "The two updated unit tests fail on `main` and pass with this commit, and lint passes."
10. "The 50 failing tests" mixed failures and errors. Fixed: "Both runs end with the same 14 failures and 36 errors, all in storage pool tests. They need the btrfs, ext4 or XFS `mkfs` tools or loop devices, which the container doesn't have." The complete logs are linked. They show 37 `FileNotFoundError`s for the three `mkfs` tools, and `create-snapshot` failing without loop devices for the file pool tests.
11. The commit's last sentence had a heavy subject and an ambiguous "it". Fixed: "Changing back to the template in use still resets active_template." I wrote "resets" because the code deletes the value, which fires `property-reset:active_template`.
12. Structure. Kept. The S6 warning on the model line is answered in the lane summary: it is the required one-line disclosure.
13. Code and test. No change, as recommended.

## Gemini 4 Neon

Blocking
1. Wrong tag direction and the dangling "these tags". Fixed everywhere. The extensions "update the tags", and the tags "follow the new template" when the qube shuts down. In the reproducer, that means the Whonix tags are removed. No text says "these tags" or "gets the new tags" any more.
2. Misquote and overbroad scope. Fixed as in GPT 1.

Non-blocking
3. "still get the new template" in the commit message. Fixed: "Extension handlers of that event run earlier, while active_template still has its default value, the new template." The second paragraph is fixed as in GPT 11.
4. "give it the tags" and "applies the new tags". Fixed with direction-neutral wording. The issue title is now "A running qube's tags follow its new template before it shuts down [sec:low]", and the issue, PR and commit say "update the tags".
5. Fronted `When` clause. Fixed as in GPT 5.
6. Heavy subject and agency in the paragraph on the reverse change. That paragraph is gone (GPT 6).
7. "make qrexec calls" (W3). Fixed: "call qrexec services".
8. "The new test assertions fail on `main`" was too broad, and "a change back" had no referent. Fixed: "The two updated unit tests fail on `main`". Each of them contains the new handler assertion, and the refusal-branch assertion isn't claimed. The other sentence is now "Also, the Whonix extension no longer adds `gui-events-max-delay` to a running qube that is changed to a Whonix-Workstation template and back."

## Gemini 4 Carbon

Blocking
1. Policy claim and misquote. Fixed as in GPT 1.
2. Dangling demonstrative and wrong direction. Fixed as in Neon 1.

Non-blocking
3. "unnamed disposables" isn't a glossary term. Rejected for this PR. The file the PR changes uses exactly this term for these qubes ("Unnamed disposables enables the property auto_cleanup by default", `qubes/vm/dispvm.py:156-166`, Ben Grande, "Improve disposables docstrings"). The PR has to tell them apart from named disposables, which now behave differently. The glossary row in doc-style.md comes from qubes-doc#1674 and governs documentation pages.
4. Fronted `When` clause. Fixed as in GPT 5.
5. Heavy subjects and the colon in the "After" fold intro and the commit. Fixed: "In G3, `qvm-shutdown` retried once, because the named disposable took 81 s to shut down. Its template didn't change. A repeat of section G with this commit shut it down in 12 s and 8 s ([log](...))." The commit is fixed as in GPT 11.
6. Stale claims on the proof page, and the model line. Fixed.
   - The proof README is rewritten where it was stale: the title, the first two paragraphs (no "permissions of its new template", shutdown instead of restart), the evaluated-policy sentence (stock `ask`, patched `deny` from lines 38 and 43), the reproduce paragraph, the shutdown row, the unit section (new logs, all four complete), and the cause of the container failures. The style checker gives 0 failures, and every relative link resolves.
   - The model lines of the issue, the PR and the README now list Gemini 4 Carbon under review. The critics of the shape round get added after that round.

## Next

Round 4 (prose) judges these texts and the commit message. Round 5 (shape) judges the unchanged tree 38f107f4, with the patch author Claude Fable 5.2 as author, so its critics are GPT and Gemini plus an Anthropic model other than Fable.
