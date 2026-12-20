# DOCS-REFRESH-20261220-1536, round 1: responses

Author: Claude Opus 5.5 (`anthropic/claude-opus-5-5`). Critic: GPT 6.3 Astra (cut and reader). Result of the round: clean, 0 open reader points. `git diff --shortstat`: round 1 input 5 files, 23 insertions, 11 deletions; after these answers also 5 files, 23 insertions, 11 deletions: the same lines, and the README entry's first paragraph is one sentence shorter.

## Cuts

1. "marmarek requested changes to our RemoteVM routing fix, [...] (`sec:mid`)." Accepted. A change request is a review, so "reviewed ... and" said nothing more.
2. "On the changed line, he asked:" Accepted, on the upstream-status page and in advisory 20 alike, so the two pages keep the same words. The fix changes one line, so "the changed line" names it. In the README the sentence is gone (reader point 6.1).
3. "Kicksecure independently fixed the sdwdate bug in `master` ([advisory 34][a2-34]). No release includes it yet." Rejected. Advisory 34 and the frontiers index call it "the sdwdate finding" and say "No sdwdate release has the fix yet", and the README entry keeps those words, so the pages agree. In the cut, "it" has no noun to point to: the fix exists only in the verb.
4. "the open PR behind [advisory 67][a2-67-low]" Rejected. The "Recent changes" entries write "pull request" in prose ("the open pull request qubes-gui-agent-linux#282", "GitHub shows the pull request as closed"). "PR" appears in table cells.
5. "The RemoteVM fix [qubes-core-qrexec#263][pr263] is open." Accepted. It's the same table cell this refresh edits, and the result keeps both facts: what the pull request fixes and that it's open. Advisory 20 now reads "The RemoteVM fix [qubes-core-qrexec#263][pr263] is open. marmarek requested changes on 20 December 2026."
6. "On 20 December 2026 marmarek requested changes." Accepted. The paragraph before names the pull request.
7. "Confirmed security findings still awaiting upstream fixes appear first, by descending priority, with each project's response." Rejected. This refresh doesn't touch that opening sentence. The rewrite is harder to read ("by descending priority", a possessive), and "appear first" says less than "lists".
8. "marmarek requested changes on 20 December 2026." Accepted (WORKAROUNDS 25.4), the same reason as cut 6: the paragraph is about the pull request.

## Reader

- Answer 2, "The effects of the sdwdate and paranoid restore bugs are not stated in the new entries": no change. Each entry links its advisory, and two README rows describe the same findings already: the section 2 Whonix row covers sdwdate's header-only streaming, and the 15 December row covers 67-LOW. For the reworked #1013 the audit has the author's words only, no test, so the entry says only what Zrubi wrote.
- Answer 5, the advisory numbers: fixed. Folder 02 has two reports numbered 67 (67-LOW and 67-MEDIUM-OPTIN), so the README entry now says "advisory 67-LOW", as the README's tables do. Number 34 is unique. The other checks the reader names hold: sdwdate `master` is `631d765a8027` and the newest tag is still `29.7-1` (`git ls-remote`, 15:47 UTC); advisory 34 says "No release has the fix yet"; the counts add up to 104 (NOTES.md).
- Answer 6.1, skip the quote in the README: accepted. The front page now says only that marmarek requested changes, and the quote stays on the two pages that track the fix.
- Answer 6.2, skip "It fixes the RemoteVM item.": done through cut 5.
- Answer 6.3, the quote repeated in the advisory and on the status page: kept in both. Each page is read on its own. The status page records what each maintainer said (the #712 row quotes marmarek the same way), and advisory 20's fix section is where a reader of that advisory looks for the fix's state.
- Answer 6.4, skip the list of GitHub check times: kept. The sentence is the page's record of when GitHub was checked, and every refresh adds its time. Shortening it to the last check would change the page's older text, which this refresh doesn't rewrite. It's listed as a follow-up in SUMMARY.md.
- Answer 7: no change needed; the pages have no testing fold.
