BLOCKING: none

NON-BLOCKING:
- Both links after the fold still contain the `TRACKER_SHA` placeholder. Posted as is, both return 404. | Before the PATCH, the judge publishes `proof-for-publish/QubesOS__qubes-issues__11331__stock-4.3.15/`, replaces both tokens with the tracker commit and opens both links while logged out. This was settled in round 3, so the text itself doesn't change.
- The model line names GPT 6.3 Astra and Gemini 4 Neon as reviewers, and round 4's SUMMARY.md shows both failed in this round. The line is still correct, because both gave valid reviews in round 3. | No text change. Don't add any reviewer to the model line or the proof README for round 4 except Claude Opus 5.5, whose review completed.

Other checks:
- **What changed:** I diffed `round-4/inputs/body.md` against `round-3/inputs/body.md`. Only the two changes the author names differ: step 2 now names `sys-firewall`, and the harness sentence was rewritten with its anchor moved from `#L36` to `#L205-L206`. In the README only the review list changed, gaining ", Claude Fable 5.2 and Claude Opus 5.5". The fold in the body is byte-identical to `fold-4.3.15.txt`.
- **Lines 205-206 of the harness log:** I checked them with `git show` at tracker commit d99ad3fbd31c8735d513987f80ec8c77890721b6. Line 205 is `--- [r43 pre] Build & run Wave 2 qrexec ASan/UBSan test ---`. Line 206 is `.../t11331a-r43-pkih/pre/daemon/qrexec-daemon.c:611:13: runtime error: index 256 out of bounds for type 'struct _policy_pending[256]'`. That is the UBSan report of the read past the table, from the unpatched R4.3 build, so the lines show what the sentence says. Line 36 is the same error from the `main` build. The sentence doesn't claim a version, so nothing in it overreaches.
- **Facts:** "Only a UBSan build ... reported the read past the table" fits the evidence. The stock live run in the fold showed only the wrong ident (`SOCKET15`). PR #256 says the read past the array "was not reached live" and is covered only by its test and the harness.
- **Quoted text:** No comment on #11331 quotes body text. HW42 asked for one problem per issue, ryrona2 asked for clearer texts, and our two comments quote nothing.
- **Style:** `style-check --kind issue` ran with exit 0, 0 failures and 2 warnings. One is the title prefix, which the brief fixes. The other is S6 on the fixed-form `Models used:` line. The tool also flagged S2 (INFO, low) on "Only a UBSan build in [a test harness]...". That wording was settled in round 3 and adds no new problem, so I'm not raising it again.

CHOICE: Option A as amended in rounds 1 to 3. It is a short issue that points to the fix, keeps one problem per issue, gives steps a maintainer can paste and shows one observed line. That follows ben-grande's request for "less PRs, but more quality" and his note that an issue is better explained by its PR, HW42's "Please open separate issues for separate problems." on this issue, and ryrona2's request on this issue for texts that are easier to follow.

VERDICT: ready
