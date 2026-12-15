# Round 2 (patch) responses

Author: anthropic/claude-opus-5-5 (writer gate: Fable 5.2 access constrained). Critics: openai/gpt-6.3-astra (3 blocking), gemini/gemini-4-neon (0), gemini/gemini-4-carbon (0).

Diff judged in this round: commit e39b6680, tree 0b9e2fae, `git diff --shortstat 81a852b HEAD` = 2 files changed, 44 insertions(+), 29 deletions(-).
Diff after this round: commit 007cbeb6, tree 05078d1a, 2 files changed, 52 insertions(+), 34 deletions(-). The growth is the lifetime fix below (GPT B1); `git diff -w` on `qubes_proxy.py` is 15 insertions and 19 deletions, the other 30 changed lines are re-indented unchanged code.

## openai/gpt-6.3-astra

- B1, a failed policy setup leaves a running disposable on every attempt: accepted, fixed in the owner (outcome b). `run()` owns the DispVM's lifetime. On main, an error in `_add_rpc_policies()` left `disp-mgmt-<target>` running and every later run reused it without killing it; with the round-2 tree each failed run would leave one more running DispVM. Now the temp dir and the policy setup are inside the `try`, the temp dir first so that the cleanup's `rmtree` can't fail on a missing directory and hide the real error, and `kill()` sits in a nested `finally`, so an error in policy removal or temp-dir cleanup can't skip it. Policy removal stays before `kill()`: for a management qube, `qubes-ansible-manage-policies` looks the DispVM up (`check_tag()`), and qubesd removes an auto-cleanup DispVM once it stops. No new condition or branch was added. Reproduction on the built packages: the lab run makes the policy helper fail and compares main, the round-2 build and the final build (proof folder, "policy setup fails").
- B2, the test registers a qube it didn't create: accepted, fixed. The test now asserts `run_module({"state": "present", "name": name})["created"]` before `mark_vm_created()`, as `test_module_qube.py` does.
- B3, evidence incomplete: accepted. The end-to-end run (paranoid-mode restore, packages shipped 1.4.3, main, the fix and the fix reverted), the new test in three arms, the proxy test suite on main and on the branch, black as CI runs it, and the failure cases run on the final tree before the text round; the PR text is written from those logs.
- NB1, keep the structure, explain the size warning: agreed. C3.1 reason (lane note and PR fold): 64 changed non-test lines, 30 of them indentation only. Removing the lookup's `if` de-indents the unchanged creation block, and the nested `finally` re-indents the unchanged cleanup; non-test code shrinks by 4 lines. No smaller change removes the reuse path.
- NB2, "The random suffix keeps the name unique." overclaims: accepted. The comment now says qubesd refuses a name that is taken and the random suffix makes that unlikely.
- NB3, keep both banner assertions, check the existing qube separately: agreed. The end-to-end run records the restored qube's state after each arm.
- NB4 to NB8, commit message wording: accepted in substance. Sentence 1 now has the strategy as subject in a main clause ("used an existing qube ... without checking what it was", which also covers a running one); paranoid mode is named; the name rule gives the 12 characters and the 31-character limit; the collision sentence names qubesd as the actor; the last paragraph no longer claims exclusive use or cleanup on every error, only "kill it at the end of every run, also when adding the qrexec rules fails". The policy-name consequence goes into the PR text (D2.3), not the commit.
- NB9, subject, single commit and bare issue line: agreed, unchanged.
- CHOICE A with protected lifetime and (i) for failed starts if the tests confirm qubesd removes them: followed; the qubesd 4.3.55 check is in the lab plan.

## gemini/gemini-4-neon

- NB1 (S1, T1) sentence 1 fronted conditional: fixed, main clause first.
- NB2 (W7, T2) pronoun switching: fixed, sentence 2 names the strategy.
- NB3 naming precision and S6: fixed ("the first 12 characters of the target name and 8 random hex digits (31 characters at most)"); the naming detail and the reason are separate sentences.
- NB4 include stdout in the return-code assertion message: rejected. The 13 other return-code assertions in `tests/qubes/test_proxy.py` all report `result.stderr` (C2.1: copy the nearest idiom), and the two assertions that follow print `result.stdout`.
- NB5 C3.1 sentence: done (see GPT NB1).
- CHOICE A with (i): followed.

## gemini/gemini-4-carbon

- Commit body opening (S1, W1, W7, "implies start() always runs"): fixed; "used" covers a qube that was already running.
- Security precondition without paranoid mode (D4.1, S3, T7): fixed.
- Paragraph 2 precision and agentless passive: fixed (12 characters named, qubesd as the subject).
- Shape-check size warning: answered (see GPT NB1).
- CHOICE A with (i), single commit, bare issue line: followed.
