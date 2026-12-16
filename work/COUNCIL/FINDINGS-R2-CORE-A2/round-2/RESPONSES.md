# Round 2 responses (author: Claude Fable 5.1; critic: GPT 6.3 Astra, cut and reader)

Result of the round: clean (0 open reader points; 40 cuts applied by the tool, 1 not found). The revised pages are the round-3 artifact.

## Cuts (41)

Accepted as given (28): the Verified fix wording ("reviewed, not tested"), "groups services into four files by scope and write access", "`sys-audio` isn't in `admin-global-ro`, so its statistics request was refused", "The test returned `0` and 42 volume names", the workaround's precedence sentence and "This workaround was not tested", "Only the two source files were reviewed", the two Results-table verdict cells ("closed as intended behaviour on 15 December and excluded from this tracker's findings"; "confirmed live before and after the fix and after restoring the stock package"), delete "The second is open as ... #1032" (the table links it), "Downgraded to `sec:low`", "The marker file never appeared in the destination qube. The proof shows accepted calls, not copied data.", "Firewall qube coverage gaps: audit page", "In each of `sys-audio` and `sys-gui`", "The response starts with `0`, the qubesd success code", "`Request refused`", "Policy maps the system-wide `default_dispvm` change to `@adminvm`", "First five parsed statistics lines:", "The advisory's workaround, based on policy rules", "at the time of the 13 December 2026 run", "`vault`, a non-disposable qube assigned to dom0, served as control", the `gui-app-1` reboot sentence, "The run confirms three accepted calls, not a private volume transfer", "The missing marker wasn't investigated ...", the shorter Xen title (which also answers round 1's question about "behaves the same"), delete "A one-line change ... removes the code" (The change section shows it), "dom0 created the domains with `xl create` ...", "Only XSA-296 differed: ...", "Both builds had the same remaining skips and errors:", "The patched build on bare metal, which would require ...", "Runs 11 and 12 are omitted ...".

Accepted with a change (10):

- Delete "If you run a GUI domain ... use the workaround below." and shorten "Both review passes rated this a bug ...": the reader skimmed the shortened sentence as well, so the whole second paragraph went, and the kind decision with its reason moved into the Classification row, which also answers the reader's first question (below).
- "here the observer is a GUI domain the user trusts with its qubes' windows": taken, with "the windows of its qubes" to avoid the double possessive (W12).
- "omits qubes the policy denies access to": the filter is per service, so "omits every qube the policy denies that service on".
- The tray widget sentence: the cut dropped the consequence (the widget loses its figures), so: "The GUI domain's Qubes Domains tray widget then loses its CPU and memory figures, which come from `admin.vm.Stats`".
- The notes page intro: the cut dropped who the metadata leaks to; "a metadata leak to a limited GUI domain" kept, the rest as cut. The status of the two upstream items is in the Results table, as the critic says.
- The maintainer's answer sentence (the cut the tool could not find, because of the quotation marks): applied by hand in the cut's form.
- "It read no qube data and changed nothing" (stats proof lead): round 1's reader objected to "read no data" because metadata is data, so the proof lead now says, like the advisory, "It read nothing from the volumes of those qubes and changed nothing".
- "A disposable made from a dom0 template": "a dom0 template" could be read as dom0's template; "a disposable template assigned to dom0" kept the meaning in one more word.
- "Qubes never uses xenoprof, the old profiler included in Xen 4.19.6": upstream Xen includes it as an option, and the point is that the Qubes build enables it, so "the old profiler that its Xen 4.19.6 build includes".
- "the 35 Xen Test Framework runs and HVM service qubes matched the stock results": the reader's third question asks the opening to distinguish equivalent from identical results, so the lead now says "gave results equivalent to the stock ones: 31 successes instead of 30, because one test got the vCPU count it needs only in the patched run, and the same skips and errors otherwise".

Rejected (3): none of the cuts was rejected outright; the three sentences the reader quoted that hold a required fact are kept in merged form (below).

## Reader, answer 5 (questions before merging)

1. "Security grounds" on a `bug:low` page: every page in the advisories folder opens with the four grounds, so that a reader can judge the kind from the page alone (the user's rule of 14 December); the Classification row now says so and gives the reason for the kind. On whether the documentation promises confidentiality of that metadata: it doesn't, and the Impact section now says so, naming where the intent is instead (the two existing filters and the upstream commit that filtered the statistics "to support multiple sys-gui with different privileges").
2. `sec:low` on the closed restore finding: that is the tag the item carried upstream; the column is now headed "Tag, as filed or as rated here" and the cell says "`sec:low` as filed".
3. The Xen opening: fixed as above (equivalent, not identical, with the one difference and its reason in the lead).
4. Links: every relative link passes the render check (0 errors on all five pages); the GitHub permalinks were checked against the raw files. The workaround's untested state is now stated in the Workaround section, in "What was not tested", in the proof's "Not tested" list and on the notes page ("an untested workaround").

## Reader, answer 6 (skimmed sentences)

Deleted: "Both reviews rated this a bug ..." as a standalone sentence (moved into the Classification row), "The pull requests link both proofs: ..." (the Results table links both), "No claim on this page depends on timing or memory." on the notes page (not a proof page; the KSM state stays in "What was audited").

Kept: "See the proof folder ... and the audit notes ..." carries the proof link, which the council rules say never to cut, and every advisory in the folder has it. "No claim here depends on timing or memory." on the Xen proof is the reason the KSM-on runs count, which the workspace rule asks every proof to state. The two sentences on role names and shortened paths were merged into one per proof page, because a reader of verbatim logs must know what was changed in them. "Written with AI assistance." is the disclosure line.

## Reader, answer 7

Not applicable to tracker pages (no fold). The Xen proof's "Where it ran" table and the Stock and Patched columns of its results table show which run was on stock packages, the patched build and bare metal.

## Diff size

Before the round: 51 files, 5587 insertions; after: 51 files, 5585 insertions (the five pages only; no file added or removed).
