# Round 3 responses (DOCS-PROOFS-04-A2), author Claude Opus 5.5

Critic: GPT 6.3 Astra, cut pass (61 cuts, all matched the text) and reader test (lead restated, 0 open points,
RESULT clean). As in round 2, each cut was taken exactly as written or rejected, and no new wording was added.
This was the last round the brief allows.

Rejected (8):

| # | Cut | Reason |
|---|---|---|
| 1 | "manually set IP" to "manual IP" (1011) | "manually set IP" is the project's term (QubesOS/qubes-issues#11365) |
| 4 | "from its disposable template" to "from its template" (1015) | A disposable has a disposable template and a template; the page is about the disposable template |
| 14 | Delete "The results below document what ran and what it showed." (#1033, withdrawn) | It marks the results as a record of the run, right after the paragraph that says the report's premise has no basis in the manual page |
| 16 | "is the tested commit `2aed63d5` plus two things" to "differs from `2aed63d5` in two places" | The original says the posted commit contains the tested one unchanged, which is what makes the test valid for it |
| 39 | "The stock package and the reverted build let the HVM keep sending ..." to "Stock and reverted builds kept sending ..." | The cut makes the builds the subject that sends packets; the HVM sends them |
| 40 | "`check_netvm_change()` holds the checks ... and it changes nothing" to "... checks whether netvm can change now without modifying any state" | "without modifying any state" can be read as part of the condition; that the check changes nothing is the point of the v2 design |
| 57 | "The one thing it checked that `TC_10` does not is ..." to "Only the guard ... lacks `TC_10` coverage" | The cut turns a comparison of one test with `TC_10` into a claim about all of the `TC_10` coverage, which the page doesn't show |
| 59 | "used the same `zfs.py` as this commit" to "used the same `zfs.py`" | Without "as this commit" the reader can't tell what it is the same as |

Cuts 40 and 57 were first applied because my reject list was numbered one place off. Both were then put back to
the text this round reviewed, so the patch has the round-3 input wording there.

Accepted as written (53): #2, 3, 5-13, 15, 17-38, 41-56, 58, 60, 61. Cuts 26 and 27 are row labels that appear in
both tables of the expire-on-resume page; both copies were changed. The phrase of cuts 5, 23 and 34 ("running as
a KVM guest" to "under KVM") was also replaced at its two other places on the features-request-limit page.

Two edits after this round put back wording of the base page and add none:

- 997, regression row: an earlier round's rewording had dropped the command name. The label is again "`qvm-connect-tcp` with its own `+2222` rule", as on the base page.
- 997, explicit rule: the base lead's form `qubes.ConnectUDP +53 <client> <server> allow` replaces the form with the lab qube names (the base table used both). The names stay in the raw logs, and the page's log note maps them to client and server. This keeps lab qube names out of the visible text and clears the page's two style-check FAILs.

After all edits: 26/26 verbatim checks OK, render check 0 errors on all 26, style-check 178 FAILs (all in
verbatim output, commands, file names or the byte-for-byte models tables) and 6 WARNs. Every inbound link into the
26 pages from the tracker resolves: `#conditions-and-limits` (999) and `#trade-off-and-interactions`
(protect-backup-restore-tags) are kept, and the line anchors `#L55` and `#L192` are pinned to an old commit or
sit only in internal council notes.
