# Round 3 responses (author: Claude Fable 5.1; critic: GPT 6.3 Astra, cut and reader)

Result of the round: clean (0 open reader points), the third clean round in a row. Three rounds is the limit, so the round-3 artifact is the final text, with one correction (below). The 20 cuts of this round were not applied: every one of them is optional polish on a text the reader already found clean, and applying them would leave no round to confirm the result.

## Cuts (20): not applied

Noted for a later edit of the pages, if one happens: the shorter proof-link line, "Qubes builds Xen 4.19.6 with xenoprof but never uses it", "The issue and fix were already open, so the missing marker wasn't investigated", and the small rewordings. Two cuts would remove facts and are rejected on the merits as well: deleting "On 4.3, neither remaining call filters results. On `main`, the volume list is still unfiltered." would remove the branch difference, which the Fix state and the Technical details depend on; deleting "The grounds above are stated as on every page in this folder." would remove the answer to the reader's own question about "Security grounds" on a `bug:low` page.

## Reader, answer 5

- "Security grounds" on a `bug:low` page: answered on the page since round 2 (Classification row: the grounds are stated as on every page in the folder, and why both reviews rated it a bug; Impact: the documentation doesn't say what a read-only GUI domain may learn, and where the intent that a scoped caller sees only its scope is found). The reader's note that "the distinction between read-only access and access limited to particular qubes matters" is the distinction the page draws in its first paragraph (global read-only, scope limited to the assigned qubes).
- The workaround's predicted effects versus observed results: the Workaround section says "This workaround was not tested" before it names the effects, and the "What was not tested" list repeats it.
- Linked evidence: every relative link passes the render check; the permalinks were checked against the raw files (lane SUMMARY).
- "that the audit summary doesn't describe the two Xen test runs as identical when their counts differ": a real imprecision on the notes page, corrected after the round. The Results-table cell "a build without it passed the same tests on a virtual system" now reads "gave equivalent results on a virtual system", and the Xen paragraph's "gave the same results as before" now reads "gave equivalent results (one test more succeeded, because it got its vCPU count only in the patched run)". This is the only change after round 3; `final-vs-round-3.diff` in this folder shows it (8 lines, one table cell and one sentence of `docs/audits/dom0-core-and-xen-notes-2026-12-13.md`). The Xen proof page already said this since round 2.

## Reader, answer 6

The eight skimmed sentences are the version lines, the environment and KSM statements and the cleanup lines of the proof pages, which the workspace rules require (versions and commits for every claim, the KSM state where a test ran, the removal of every test domain). None was removed.

## Reader, answer 7

Not applicable (tracker pages, no fold). The two proof pages the reader would open are linked from the advisory and the notes page.

## Diff size

Unchanged: 51 files, 5585 insertions, before and after the correction.
