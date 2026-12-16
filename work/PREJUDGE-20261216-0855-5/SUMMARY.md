# PREJUDGE-20261216-0855-5: SUMMARY

Judge model: Claude Opus 5.5 (anthropic/claude-opus-5-5), no refusal fallback. Final read of the live PRs at 2026-12-16T09:09Z: PR heads with `git ls-remote`, update times and comment counts with the GitHub search API (the anonymous core API quota was empty until 10:02Z), comments and reviews from GITHUB-SNAPSHOT (taken 08:25Z). The search times match the snapshot. #84's head was read again just before its verdict was written. Nothing was pushed, posted or mailed. No council round was re-run, and no file under claimed/, held/ or done/ was created.

| Item | Decision | Reason | style-check (FAIL / WARN) |
|---|---|---|---|
| RESUBMIT-V3-desktop-linux-common-2-PR-84 | post | The shape-reviewed tree 6a89d029 has 2 commits, fix then test (24+/1-, was 95+/1-). The body is prose round 3's cut text, with only the proof link filled in. No human comment on the PR. | body 0/3 (lead names the `menu-items` feature and the `qvm-appmenus` command, which are what maintainers set and run; two possessives in the example; long disclosure sentence), commits 0/0 and 0/0, shape 0/0 |
| RESUBMIT-V3-desktop-linux-manager-PR-363 | hold | After round 2's cut, the body has a possessive rewording and three Testing-fold sentence joins, none of them restored facts. The code is ready. | body 0/1 (S6 disclosure), commits 0/0 x2, shape 0/1 (test-copy: module's usual fixture arguments) |
| RESUBMIT-V3-desktop-linux-manager-PR-365 | hold | After round 1's cut, the lead was rewritten into new sentences and three Testing sentences were joined. The code is ready. | body 0/1 (S6 disclosure), commits 0/0 x2, shape 0/2 (size: 54 of 67 lines are the existing writer moved; prod-copy flags `with open` lines that predate the change) |
| RESUBMIT-V3-desktop-linux-manager-PR-366 | hold | After round 2's cut, the PROOF_URL fragment was joined into the previous sentence. The code is ready. | body 0/1 (S6 disclosure), commits 0/0 x2, shape 0/1 (old-tests: docstring and make_device signature) |
| RESUBMIT-V3-desktop-linux-manager-PR-368 | hold | After round 1's cut, two Testing sentences were joined. The code is ready. | body 0/1 (S6 disclosure), commits 0/0 x2, shape 0/0 |
| RESUBMIT-V3-desktop-linux-xfce4-PR-39 | hold | Round 3 (the last round) allows the restored clause, but the lane also reordered the lead's words to clear a T1 WARN. That needs an orchestrator line, or the cut's word order back. Code, tree and proof are ready. | body 0/0, commit 0/0, shape 0/1 (same-stmt: fourth call of the repository's own helper) |

## What would unblock the holds

- desktop-linux-manager #363, #365, #366, #368 (lane RESUBMIT-V3-desktop-linux-manager): run the next cut-only prose round on the current body.md (round 3 for #363 and #366, round 2 for #365 and #368). Take its cut text unchanged, except for restored facts. If six sentences in the Testing fold is the issue, six is acceptable. The other option is an orchestrator line in RESUBMIT-V3-desktop-linux-manager/ORCHESTRATOR-DECISIONS.md that names and accepts these post-cut edits. This follows the same reading the core-admin-5 PR-1011 and openqa PR-70 pre-judges held on earlier today. Non-blocking points for the redo: #363's "broken or hostile template" clause leans towards a security reading that marmarek's 9 Dec comment rejects. #368's screenshots and the 368-r2 page link the 13 Dec proof page at c897057c, which a Gemini 4 Carbon lane wrote.
- xfce4 #39 (lane RESUBMIT-V3-desktop-linux-xfce4): the orchestrator accepts the word-order change by name, or the lead goes back to "In dom0 on Qubes OS 4.3, Ctrl+Alt+L opens the logout dialog instead of locking the screen." Non-blocking: "nested Qubes OS 4.3.2" is lab vocabulary, and "a Qubes OS 4.3.2 VM" says the same.
- The 15 Dec hold on Marta's repositories no longer applies. The user's word released it (MARTA-485-READABLE, 16 Dec ~00:3xZ), and qubes-manager #484 to #486 were posted at 08:20Z.

## Checks that passed on every item

The bundle head's tree equals tree_hash. The base is upstream main. Commit author and committer are faycalbaklouti noreply, with no Co-authored-by. Tests sit in their own commit after the fix (#39's repository has no tests). Every lane transcript on aws2 is claude-opus-5-5 only, and the prose_writer drafts were claude-opus-5-5. No Gemini span touched submitted code or text. No new human comment or review, and no PR moved. No duplicate PR (#365 overlaps HW42's #361 in qui-clipboard, which the body names, merge-tree clean). Proof pages at 238befc8 carry every quoted number and a per-step model table that matches the items and attribution.json.

## Models for each step (this lane)

| Step | Model |
|---|---|
| reading records, checks, style-check runs, verdicts, this summary | Claude Opus 5.5 (anthropic/claude-opus-5-5), no fallback |

## style-check output

### PR 39

```
## body
INFO title: 47 characters before the tag
INFO words: 124 visible words; QubesOS/qubes-desktop-linux-xfce4 non-empty merged PRs: median 11, p75 27, p90 67; reference 60 typical, 110 long (information, never a gate)
INFO W3 light_verb: [low] line 5: "have their own copy" -> use the verb the noun names (copy)
result: 0 failures, 0 warnings
rc=0
## commit-msg a5444463d4b4f18dddf129a7c09d4e3eb807e40d
INFO subject: 47 characters; QubesOS/qubes-desktop-linux-xfce4 subjects: median 34, p90 47
INFO S3 agentless_passive: [low] line 8: "was copied" -> name the actor as subject: `qubesd removes the rule`
result: 0 failures, 0 warnings
rc=0
## shape
INFO tree: 838f32e190b479976d8fcb96384f661a4b6e21e7 (record this hash with the shape review; push only this tree)
INFO size: 6 changed non-test code lines (above 30 needs a written reason, C3.1)
INFO test-ratio: 0 test code lines for 3 non-test lines
WARN same-stmt: update-xfce-config:52 `reset_xfcommand_if_default S S` written 3 or more times (C3.7)
INFO review-gap: no review to wait for (pass --last-review or --pr for a revision)
result: 0 failures, 1 warnings
rc=0```

### PR 84

```
## body
INFO title: 59 characters before the tag
WARN lead: the first sentence names code: 'A "/" in `menu-items` can take `qvm-appmenus --update` outside the qub'
INFO words: 110 visible words; QubesOS/qubes-desktop-linux-common non-empty merged PRs: median 11, p75 26, p90 36; reference 60 typical, 100 long (information, never a gate)
WARN W12 possessive: [high] line 1: "For example, `thunar.desktop ../../<other qube>/apps.icons/org.mozi..." -> keep one; turn the rest into `of` phrases or compounds
WARN S6 long_sentence: [high] line 25: "Written with AI assistance: an AI agent found the bug, wrote the pa..." -> split after the main clause; one proposition per sentence
result: 0 failures, 3 warnings
rc=0
## commit-msg 80a749c796313df839f271747d5f8f9e02eca007
INFO subject: 59 characters; QubesOS/qubes-desktop-linux-common subjects: median 42, p90 64
result: 0 failures, 0 warnings
rc=0
## commit-msg a0447901c0a85be9939b15f3e73370e454212d13
INFO subject: 61 characters; QubesOS/qubes-desktop-linux-common subjects: median 42, p90 64
result: 0 failures, 0 warnings
rc=0
## shape
INFO tree: 6a89d02947ed4920131035ea859f453e59931844 (record this hash with the shape review; push only this tree)
INFO size: 3 changed non-test code lines (above 30 needs a written reason, C3.1)
INFO test-ratio: 16 test code lines for 1 non-test lines
INFO review-gap: no review to wait for (pass --last-review or --pr for a revision)
result: 0 failures, 0 warnings
rc=0```

### PR 363

```
## body
INFO title: 40 characters before the tag
INFO words: 138 visible words; QubesOS/qubes-desktop-linux-manager non-empty merged PRs: median 16, p75 32, p90 52; reference 70 typical, 100 long (information, never a gate)
WARN S6 long_sentence: [high] line 44: "Written with AI assistance: AI models found the bug, wrote the patc..." -> split after the main clause; one proposition per sentence
result: 0 failures, 1 warnings
rc=0
## commit-msg 981a1f80382e7950e4f007cb93251083b780a953
INFO subject: 40 characters; QubesOS/qubes-desktop-linux-manager subjects: median 42, p90 55
result: 0 failures, 0 warnings
rc=0
## commit-msg bbe28c24d35fe3e30f52ea3f1146d1eb13ce44bd
INFO subject: 52 characters; QubesOS/qubes-desktop-linux-manager subjects: median 42, p90 55
result: 0 failures, 0 warnings
rc=0
## shape
INFO tree: f97668588633a3800c426f279ca6a8b58eba5f47 (record this hash with the shape review; push only this tree)
INFO size: 2 changed non-test code lines (above 30 needs a written reason, C3.1)
INFO test-ratio: 21 test code lines for 1 non-test lines
WARN test-copy: qui/updater/tests/test_progress_page.py:456-467 written 7 times; use the module's fixture or one helper (C4.3)
INFO review-gap: 163.7 h after the last review by another person (no fixed wait, C6.2)
result: 0 failures, 1 warnings
rc=0```

### PR 365

```
## body
INFO title: 56 characters before the tag
INFO words: 171 visible words; QubesOS/qubes-desktop-linux-manager non-empty merged PRs: median 16, p75 32, p90 52; reference 70 typical, 100 long (information, never a gate)
INFO W7 unclear_anaphora: [low] line 1: "This" -> repeat the noun: `this check`, `the timer`
WARN S6 long_sentence: [high] line 40: "Written with AI assistance: AI models found the bug, wrote the patc..." -> split after the main clause; one proposition per sentence
result: 0 failures, 1 warnings
rc=0
## commit-msg b5aad4bbae2ff8447bc0867d12b42338033e53a1
INFO subject: 56 characters; QubesOS/qubes-desktop-linux-manager subjects: median 42, p90 55
INFO S2 heavy_subject: [low] line 3: "Copying text from Global Config or the updater" -> start with a short subject; move the detail after the verb or into its own sentence
result: 0 failures, 0 warnings
rc=0
## commit-msg 4528f2ad519d35455afc5ac24cf7264573e197fa
INFO subject: 47 characters; QubesOS/qubes-desktop-linux-manager subjects: median 42, p90 55
result: 0 failures, 0 warnings
rc=0
## shape
INFO tree: c99c7c8faf1c623a332c8de0ae0a842b478da6ec (record this hash with the shape review; push only this tree)
WARN size: 67 changed non-test code lines (above 30 needs a written reason, C3.1)
INFO test-ratio: 23 test code lines for 28 non-test lines
WARN prod-copy: qubes_config/widgets/gtk_utils.py:341-349 also at qubes_config/widgets/gtk_utils.py:342, qubes_config/widgets/gtk_utils.py:343 (one place per idea, C3.7)
INFO review-gap: no review to wait for (pass --last-review or --pr for a revision)
result: 0 failures, 2 warnings
rc=0```

### PR 366

```
## body
INFO title: 52 characters before the tag
INFO words: 129 visible words; QubesOS/qubes-desktop-linux-manager non-empty merged PRs: median 16, p75 32, p90 52; reference 70 typical, 100 long (information, never a gate)
WARN S6 long_sentence: [high] line 41: "Written with AI assistance: AI models found the bug, wrote the patc..." -> split after the main clause; one proposition per sentence
result: 0 failures, 1 warnings
rc=0
## commit-msg 8a10e3fa5f2cc25de9b05cac8691f92d06d22c93
INFO subject: 52 characters; QubesOS/qubes-desktop-linux-manager subjects: median 42, p90 55
result: 0 failures, 0 warnings
rc=0
## commit-msg 4caa616fad08c8272d50d80344916ee0a34649ed
INFO subject: 53 characters; QubesOS/qubes-desktop-linux-manager subjects: median 42, p90 55
result: 0 failures, 0 warnings
rc=0
## shape
INFO tree: f3968f9ab14bf6b96a60312f0a74f7bc69cdfdb4 (record this hash with the shape review; push only this tree)
INFO size: 13 changed non-test code lines (above 30 needs a written reason, C3.1)
INFO test-ratio: 18 test code lines for 5 non-test lines
WARN old-tests: 3 lines removed from existing test files; say why in one sentence
INFO review-gap: 106.3 h after the last review by another person (no fixed wait, C6.2)
result: 0 failures, 1 warnings
rc=0```

### PR 368

```
## body
INFO title: 50 characters before the tag
INFO words: 164 visible words; QubesOS/qubes-desktop-linux-manager non-empty merged PRs: median 16, p75 32, p90 52; reference 70 typical, 100 long (information, never a gate)
INFO S2 heavy_subject: [low] line 1: "Pressing on one row and releasing over another moves the highlight but" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S2 heavy_subject: [low] line 3: "Sorting the shared list store in the summary table" -> start with a short subject; move the detail after the verb or into its own sentence
WARN S6 long_sentence: [high] line 33: "Written with AI assistance: a user reported the bug, AI models wrot..." -> split after the main clause; one proposition per sentence
result: 0 failures, 1 warnings
rc=0
## commit-msg f3c5dc1f8bd92bc783d27d3d583007ae4eab91d1
INFO subject: 50 characters; QubesOS/qubes-desktop-linux-manager subjects: median 42, p90 55
result: 0 failures, 0 warnings
rc=0
## commit-msg c9e13724101098d9cfc3316918bee0b013f1e816
INFO subject: 47 characters; QubesOS/qubes-desktop-linux-manager subjects: median 42, p90 55
result: 0 failures, 0 warnings
rc=0
## shape
INFO tree: 7774fe9a31859ad8cb4fdb075fe4d75d7ea302b1 (record this hash with the shape review; push only this tree)
INFO size: 13 changed non-test code lines (above 30 needs a written reason, C3.1)
INFO test-ratio: 25 test code lines for 6 non-test lines
INFO review-gap: no review to wait for (pass --last-review or --pr for a revision)
result: 0 failures, 0 warnings
rc=0```

