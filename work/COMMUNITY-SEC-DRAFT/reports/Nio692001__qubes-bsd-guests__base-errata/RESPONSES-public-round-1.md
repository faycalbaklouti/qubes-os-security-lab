# Responses to council round 1 of COMMUNITY-SEC-DRAFT-bsd-public

Round 1 result: blocking (3 valid critiques; GPT 6.3 Astra 2 blocking points, Gemini 4 Neon and Gemini 4 Carbon none, both "ready after the non-blocking changes", both choosing option 1). The text changes are in `CHANGES-public-round-1-to-2.diff`. Author of the revision: Claude Opus 5.5.

## GPT 6.3 Astra (blocks submission)

Blocking 1, public submission conflicts with SECURITY.md ("Don't open a public issue"; GitHub suggests asking for a private contact). Rejected. The channel is not this text's decision: the account owner decided on 15 Dec at about 14:25 UTC, "post in public issue tracker in their's", after being asked when this report goes out, with the private form known to be off. A council round reviews the text for that channel and can't reopen the owner's decision. The owner's standing rule also publishes all security research with no embargo. The dissent is recorded in SUMMARY.md for the orchestrator, with GitHub's advice to ask for a private contact. Round 2 states in its question that the channel is fixed.

Blocking 2, "so I'm filing this as a public issue" implies an exception the maintainer never granted (T7). Accepted: the "so" made the public filing read as if it followed from the maintainer's policy. The decision now has its own sentence and its own reason: "SECURITY.md asks for private reports, but private vulnerability reporting is off for this repository. I decided to report this in public, since the missing fixes are OpenBSD's published errata." The reason is mine, and the sentence doesn't say the policy stops applying. The suggested replacement (a contact request without the finding) belongs to the channel the owner didn't choose.

Non-blocking:
- Title and `[sec:mid]`: kept, as the point says.
- Opening and security grounds: kept.
- Release names, combine them with the package versions: declined. The combined sentence would carry three identifiers (W11, a [high] warning in the checker), and the text says "drop 1" and "drop 2" throughout, so one sentence ties those names to the release tags once. The year is added (Neon).
- Severity sentence, delete it: changed to the bare sentence "I'd rate the severity as moderate." (Carbon's alternative); the repeated reasons are gone. It stays because the brief for this public version asks for the advisory form's severity field in words, and the title tag `[sec:mid]` is our labelling convention, which this repository doesn't use (its `.github/labels.yml` has no such label).
- Move the errata enumeration to the proof page: declined. The paragraph passed round 9 unchanged, and the count of security errata is what the README row "8.0, errata up to 035" is checked against.
- Reword "dom0 sets that service only to turn it off": declined, wording only on a sentence round 9 reviewed unchanged; the linked lines 1306-1309 show exactly that condition.
- "On drop 2 I only listed the patches that `syspatch -c` offers": declined. In its paragraph the sentence contrasts the updater run of drop 1, and the table right after it shows the drop 2 `syspatch -l` result too.
- Interim guidance, mention the failed update right after boot: declined. That failure was seen on drop 1 only, the proof page records it, and the sentence is a suggestion for the maintainer's own guide.
- Evidence placement and disclosure: kept, as the point says.
- Repository precedent: noted. The plan's evidence for the body shape is this repository's own SECURITY.md, Bug form and template config.

## Gemini 4 Neon (no blocking point)

- Severity sentence redundant: changed as above, to the bare sentence without the reasons.
- Channel sentence, three clauses with "but" and "so", and late placement: accepted. It is two sentences now, in their own paragraph right after the Affected paragraph; the proof-page pointer stays at the end ("The test logs, scripts and file comparisons are on this page, which holds no exploit:").
- Title length, 77 characters before the tag: declined. Neon allows leaving it "if the two-clause title is judged clearer": arbiter round 5 of the earlier item chose it, and the shorter versions drop the article or turn the second fact into a fragment (", update check off"). The 70-character figure in ISSUES.md comes from qubes-issues titles; this repository has no issues to compare.
- Yearless release dates: accepted, "of 14 December 2026" and "of 15 December 2026".
- S6 warning on the Models used line: its one sentence is in the lane notes (the disclosure rule requires the line in one piece).
- Choice, option 1: the plan's choice.

## Gemini 4 Carbon (no blocking point)

- Severity sentence: changed as above, its own alternative (keep the stance, drop the repeated clause).
- Channel sentence (S6): accepted, split into two sentences, with all four facts kept: SECURITY.md's request, private reporting off, OpenBSD's published errata, and no exploit on the proof page.
- Title length and the joined second clause: declined, as for Neon.
- Possessives "the template's updater", "the template's update check", "the template's own updater" (W12): declined. W12's own example allows a possessive on a qube ("the qube's netvm is fine"), a template is a qube, and the sentences passed round 9 unchanged.
- Drop 2 kernel scope: accepted. After the README-row sentence the text now says "I didn't check the drop 2 Xen kernel for those errata.", as the proof page does ("The drop 2 kernel wasn't checked for this.").
- "The proof page linked below lists the lines of code." (T6): declined. It tells the reader where the dom0 code behind the inference before it is listed; linking those code ranges in the visible text would add identifiers (W11) for an inference the text marks as not checked on screen.
- `qubes-sysinit.sh` line range: accepted. Lines 30-39 are added: `case $vm_type` maps the qube types to the default lists of lines 9-12, and disposables get none. The claim names app qubes, templates and net qubes only, so it stays as written.
- Fold introductions with many commands (S6, W11): declined. They list the exact commands a maintainer reruns, W11 sends identifiers to the folds, which is where these are, and the sentences passed round 9 unchanged.
- Choice, option 1: the plan's choice.
