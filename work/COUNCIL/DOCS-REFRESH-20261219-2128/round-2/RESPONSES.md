# DOCS-REFRESH-20261219-2128, round 2: responses

`git diff --shortstat` before this round: 7 files changed, 25 insertions(+), 20 deletions(-). After: 7 files changed, 25 insertions(+), 20 deletions(-). Both changes of this round stay inside existing lines.

## Cuts

None of the ten cuts corrects a fact, so none is taken.

1. "New Arch Linux template builds now omit the pacman master secret key because". Rejected: "no longer contain" and "now omit" say the same, and round 1 kept the wording for its cause.
2. "He requested changes to #712, the fix for installed templates:". Rejected: the sentence is clear as it is, and naming the subject first ("On the fix for installed templates, ...") ties it to the previous sentence about templates.
3. "The published R4.3 template on bare-metal Qubes OS 4.3.2 ([12 December 2026][r11350])." Rejected: it drops "also", which says this run comes on top of the container and KVM runs in the same cell, and a date as link text doesn't say what the link opens.
4. "#83 merged on 19 December 2026". Rejected: "was merged" is the plain passive the tracker uses for pull requests elsewhere.
5. "so new builds omit the key". Rejected: "new template builds" is what the fix changes, in the same words as WORKAROUNDS.md and the upstream-status row.
6. and 8. "That day ...". Rejected: "The same day" is the tracker's usual form ("we answered the same day").
7. "so new templates omit the key". Rejected: "new templates" reads as newly published templates, and none is published yet. That distinction is the point of the sentence.
9. "into `main` and `r4.3`". Rejected: with `qubes.ConnectTCP` in the same row, three identifiers drew style-check's identifier-density warning (W11) in my first draft. "the R4.3 branch" names it in words.
10. "no template with the fix is out yet". Rejected: "published" is the precise word, and the other pages use it.

## Reader

- Answers 1 to 4 restate the update correctly. No change.
- Answer 5, "Does the repository establish that no fixed template was *built*, or only that none was *published*? The README makes both claims, and the proof describes a successful test build.": taken. The README's ranked row said "no template built with it yet", which our own record of #83 contradicts: it built templates with the fix. The row now reads "(merged on 19 Dec 2026, not yet in a published template)". The other pages already say "No template built with it is published yet" or "no fixed template published yet", which is what the template listing shows: the newest R4.3 package in `templates-community-testing` is `qubes-template-archlinux-4.3.0-202608190001`.
- Answer 5, "Do the latest template listings, the two Arch PRs and both published firewall pages support the reported status?": yes, with the check times in NOTES.md (yum.qubes-os.org listings, the GitHub API for #83 and #1787, the snapshot for #712, both doc.qubes-os.org pages).
- Answer 5, "Does the new proof link resolve to the 12 December bare-metal test?": yes. `[r11350]` points to `../../proofs/QubesOS__qubes-issues__11350/README.md`, render `--check` finds no broken link, and that record says "The run was on Qubes OS 4.3.2 on physical hardware, on 12 December 2026".
- Answer 5, "Should the firewall finding use past tense under 'Fixed upstream' and tell readers that previously copied rules still need correcting?": the second half is taken. The documentation fix doesn't change policy files that users already wrote from the old recipe. The README's paragraph now adds: "Policy rules copied from the old recipe still allow every port, so replace their `*` with the port you meant to open, written like `+444`." The record of the merged revision shows the effect: "With `+444` dom0 refused ports 8443 and 22 with `denied by policy ...`" (proofs/QubesOS__qubes-doc__1787-connecttcp-one-port/README.md). The tense stays present, as in every row of that section (round 1, cut 9).
- Answer 5, "Should the definition of 'Fixed upstream' explicitly include published documentation?": no change. The section already has a fix without a release (the builderv2 row), and the row says why none is needed ("so no release is needed"). Changing the page's state definitions is outside this refresh.
- Answer 6: the same older sentences as in round 1; no change, for the reasons given there.
- Answer 7: the listing and page checks are in NOTES.md, with their times; this lane's pages link the records they rely on.
