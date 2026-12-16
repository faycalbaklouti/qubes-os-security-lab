# PR-1041 decision: keep the code and the commit, replace the body (pr-keep)

PR: https://github.com/QubesOS/qubes-core-admin/pull/1041, "Set active_template before template changes [bug:low]", head `fix/active-template-pre-set` 452403495fdd, base `main`. Its parent is fb2b66d8, which is still `main` on 16 Dec 04:4x UTC, so no rebase. Tree 38f107f496626a5c92541174a4bcc3f8f54e8b49. `git diff --shortstat fb2b66d8 452403495fdd`: 3 files changed, 39 insertions(+), 6 deletions(-). This is the same before and after, because nothing in the code changes.

## State of the thread (snapshot taken 2026-12-16T04:07:35Z)

- ben-grande, review 6355605085 (15 Dec 17:02Z): the effect is "mostly usability". He is "in favor for a fix in that direction, but I don't like the state of the current PR". Inline 4933002020 on appvm.py:218 says "I'd rather avoid writing on `pre-set`".
- We replied (REV-1041-BEN, 23:06Z and 23:17Z). We agreed, proposed that the Whonix and Kicksecure extensions defer their own tag update, and asked "Should I close this PR and leave the fix to the extensions?"
- ArrayBolt3 (Whonix, 23:22Z): the extension approach "sounds like an acceptable solution to me". He sees no meaningful security impact.
- The user (faycalbaklouti, 23:39Z, comment 7753553696): "it's marked bug:low ... feel free to close too ... it still included security grounds part however, so that an inconsistency I'm gonna look at."
- Nobody has answered the close question yet. The title already carries `[bug:low]`.

## Decision

Keep the code and the single commit. Replace only the body: drop the security-grounds paragraph (D4.9, the user's own rule written about this PR) and bring the body to the 15 Dec layout (short what and why, bold Testing and verification spoiler, decisive lines only, one-sentence disclosure).

Reasons:

1. The code isn't what we would write today. The maintainer objected to the write in `pre-set`, and we agreed in public. None of the core-admin alternatives REV-1041-BEN considered avoids that write, so we proposed deferring the tag update in the two extensions instead (REV-1041-BEN/SUMMARY.md, "Why not a revision"). The shape round of this lane (GPT 6.3 Astra, verdict shrink) reached the same answer: remove both production hunks and the test additions, which means no core-admin change. A core-admin rewrite would contradict our own reply. Extension PRs are outside this lane's list, and they are non-security work, which the 14 Dec stop covers. That decision belongs to the orchestrator and the user, as REV-1041-BEN already noted.
2. Closing the PR isn't ours to do now. We asked the maintainer, and the user left closing to the maintainers ("feel free to close too").
3. No commit split now. The 15 Dec standard wants tests in their own commit. But a force-push to a PR whose design is waiting on the maintainer's answer would put the disputed code back in front of the reviewer, with his inline point unanswered in code. C6.3 says to implement the maintainer's design or withdraw, and a split does neither. If ben wants the PR kept, the code changes anyway, and the split is done in that revision. The tree is unchanged, so no new end-to-end run is needed for the body.
4. The body edit is what the user asked for on the PR, and D4.9 makes it a rule: a kind change edits the body too. D3.8 ("never rewrite text a human has quoted") still holds for everything else. The paragraphs ben quoted stay word for word, and only the obsolete security claim changes: the "Security grounds:" sentence becomes the policy-effect sentence of the #11418 edit, and the "no Tor bypass, IP address leak or code execution" sentence goes. The quoted verification paragraph moves unchanged into the Testing and verification spoiler (plan round 1, point 1).
5. The proof page it links gets the same correction (proof-for-publish copy), so the body doesn't link a page that argues `sec`.

Outstanding against the 15 Dec standard: C4.7 (tests in their own commit). Split the tests on any substantive revision.

## Who wrote the code that stays

Claude Fable 5.2 wrote the patch and tests in lane EXP-U36-01-FABLE (its NOTES.md lines 65-68). The transcripts are /srv/lanes/EXP-U36-01-FABLE/attempt-*/out.jsonl on aws2. The commit message was revised by Claude Opus 5.5 on the same tree. No Gemini or GPT model wrote code. The last shape round on this tree was COUNCIL/EXP-U36-01-FABLE round 5 (clean, ship). This lane runs a new shape round on the same tree.

## Follow-ups (not in this PR)

- The proof README lead (tracker 9f1cb76a) still says "So a compromised qube can call qrexec services that dom0 refused before the change." That framing matches the old `[sec:low]` tag. The new body links the README only for evidence, so its first paragraph should get the same one-sentence change as issue #11418 (REV-1041-BEN-issue-11418). This goes to the orchestrator and the docs lane.
- The extension fix in qubes-core-admin-addon-whonix and qubes-core-admin-addon-kicksecure, if ben agrees (REV-1041-BEN/evidence/scratch has prototypes). It is non-security, so it is the orchestrator's and the user's call.
