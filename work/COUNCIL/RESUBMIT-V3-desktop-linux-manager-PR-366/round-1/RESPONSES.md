# Round 1 (plan) responses, RESUBMIT-V3-desktop-linux-manager-PR-366 (author Claude Opus 5.5)

## BLOCKING
1. Trace folds and trailers missing from the plan. Accepted. Body: bold Testing and verification fold, then one plain fold per run with the decisive lines (official: empty row and "Failed to set text ... from markup", markup rendered; patched: names as text), then `Fixes QubesOS/qubes-issues#11384` and the one-sentence AI disclosure; models per step go onto the proof page from the item's models field.
2. Tree equality assumed. Checked, not assumed: the branch's `git rev-parse HEAD^{tree}` is f3968f9ab14bf6b96a60312f0a74f7bc69cdfdb4, identical to the tree of the shape-reviewed revision 2067215f (RCODE-dlm-366 round 6) whose v4.3.26 backport the 366-r2 live run installed (rpms.txt there). The commit split doesn't change the tree, so the live run covers what ships. The shape round on this tree follows (round 3).
3. Test should separate valid tags and a bare "&" and check formatting survives. Rejected, with reason: the assertions already do both. The name holds tags and a bare "&" together; with main's code GTK fails to parse it and the label is empty, so the test fails on main (arm 1 recorded). A fix that escaped only "&" would leave the tags parsed, and get_text() would then lack them, so the test would fail too. Formatting that must survive is checked through get_text(): the row must read "<name> NEW" (the NEW marker is widget markup; if the label were set as plain text, the span tags would show in get_text()), and the detach row must read "Detach from work with <companion>" without the widget's <b> tags, which would show if the label lost its markup. Splitting into more tests would duplicate setup (C4.3, guide: tests sized to the fix). Three arms recorded: fail on main's code, pass, fail with the fix reverted.

## NON-BLOCKING
1. Keep the four substitutions. Accepted, unchanged.
2. Reuse make_device, default description kept, assert with get_text(). Already so.
3. Fix and test in separate commits, reason before Fixes. Already so; the fix body says why (tags restyle, bare & empties the label).
4. Wording "a markup name restyles the menu". Accepted for the fact sheet: "The devices widget reads device names as markup: tags in a name change how the menu looks, and a bare & leaves the label empty."
5. "official vs change vs official again". Accepted: the fact sheet says "the released package, the patched package and the released package again", with the parent line marked unit-tested only and no physical device used.
6. [bug:low]. Kept; the issue QubesOS/qubes-issues#11384 is ours and carries the same kind; no change to device assignment or a trust indicator was shown, so no security claim.
7. Reply. Checked the thread (snapshot 06:16Z): no open question after our 12 Dec comment; no reply.

Diff: unchanged by this round (shortstat vs main 2 files +34 -7).
