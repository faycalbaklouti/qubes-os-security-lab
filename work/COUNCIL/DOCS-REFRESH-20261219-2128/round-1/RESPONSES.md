# DOCS-REFRESH-20261219-2128, round 1: responses

Round 1 also served as the plan review, with PLAN.md as its context, as in the previous refreshes. The reader confirmed the plan's choices: the Arch builder fix is merged but hasn't reached users, and the documentation fix is published. `git diff --shortstat` before this round: 7 files changed, 23 insertions(+), 19 deletions(-). After: 7 files changed, 25 insertions(+), 20 deletions(-). The growth is the corrected "Shown by" row of advisory 53 (reader, answer 5) and its one new link definition. Its record link is a reference link (`[record][r11350]`), because the inline form drew a render warning for a 64-character unbreakable run in a table cell.

## Cuts

1. "New Arch Linux template builds omit the pacman master secret key after marmarek merged our fix". Rejected. "after" states only a time, "because" states the cause, and "no longer contain" says the builds changed, which is the news.
2. "No fixed template has been published, so even new installs need the re-key steps in". Taken in part. The README now says "No template built with it is published yet, so even new installs need the re-key steps in". "even new installs" names the case a reader would get wrong. "built with it" stays, because "fixed template" can also read as "unchanging template".
3. "The single-port firewall recipe on doc.qubes-os.org now restricts its policy rules to port 444 in R4.3 and the latest version." Taken as written.
4. Rewrite of "The Arch Linux template key is filed as [#11350] ...". Rejected. The sentence is older text that this update didn't change, and the brief says not to touch what nothing changed for.
5. "No fixed template has been published. The latest Arch Linux template in R4.3 `templates-community-testing` is still `4.3.0-202608190001`." Rejected. Its second sentence has an eight-word subject, which style-check flagged (S2) in my first draft. The current sentence puts the repository in the subject instead. "fixed template" is ambiguous, as in cut 2.
6. Delete "`#11350` is still open." Taken. The status table of the advisory says it in its Upstream row.
7. Drop "a self-check and keyring steps exist" from the folder 02 status line. Rejected. The clause is from the original line, and it tells readers that something can be done now. Other rows of the same index carry the same kind of clause ("_No fix yet; a workaround exists._", "_Fix in this repository; recovery steps exist._").
8. Rewrite of the opening sentence of UPSTREAM-STATUS.md. Rejected: older text that this update didn't change.
9. "The documented `qubes.ConnectTCP` examples allowed every port." Rejected. Every row under "Fixed upstream" names its finding in the present tense ("The coloured border is skipped on override-redirect popups.", "The ISO builder caches template RPMs without a valid Qubes signature."), and the fix state follows in the second line.
10. "doc.qubes-os.org shows the fixed rules for R4.3 and the latest version." Taken as written.
11. "He requested changes to the still-open fix for installed templates that day." Taken as written.
12. "The pull request links the revision's record:". Rejected: older text that this update didn't change.
13. "Status as of 19 December 2026. Both pull requests opened on 14 December and were revised on 15 December." Rejected. The first is a fragment, and the second sentence is older text.
14. "The original pull requests linked". Rejected: older text that this update didn't change.

## Reader

- Answers 1 to 4 restate the update correctly, including that merging the builder fix doesn't protect users of the published templates, and that GitHub shows the documentation pull request as closed. No change.
- Answer 5, "the definition of 'Fixed upstream' with a published documentation fix": taken. The definition names installable releases, and the same section already lists a fix that needs none ("The builder runs from its git tree, so no package release is needed."). The row now ends "doc.qubes-os.org shows the fixed rules for R4.3 and the latest version, so no release is needed."
- Answer 5, "the advisory's 'Not under Qubes' with the README's bare-metal test": taken. This update re-dates the advisory's status table to 19 December, so its rows must be true on that day. The record of #11350 says "The run was on Qubes OS 4.3.2 on physical hardware, on 12 December 2026" (proofs/QubesOS__qubes-issues__11350/README.md). The "Shown by" row now reads "The files of the published template RPM in an Arch Linux container, and both template images booted under plain KVM. On 12 December 2026 also the published R4.3 template on bare-metal Qubes OS 4.3.2 ([record](../../proofs/QubesOS__qubes-issues__11350/README.md))." The README's ranked row already says this.
- Answer 5, "Does the corrected recipe also resolve the third example's rule-ordering problem?": no change in this update. The record of the merged revision answers it: with the changed example 1, "example 3's `+445` rule" was reached and "answered by `mytcp-service-bis`" (proofs/QubesOS__qubes-doc__1787-connecttcp-one-port/README.md). The finding's description on the security-pages index stays as it was, because it describes what was found.
- Answer 6, sentences the reader would skip: no change. The DemiMarie sentence, "All three were open on 17 December 2026.", the check-time sentence and the proof page's commit history are older text that this update didn't change. The check-time sentence is the page's record of when it was checked. The `--gpgdir` quote appears once on each page. The reader saw the pages joined in one patch, and each page has to stand on its own.
- Answer 7: nothing to change.
