# Round 1 (plan): responses

Critic: GPT 6.3 Astra (3 blocking, 10 non-blocking). Author: Claude Opus 5.5.

## Blocking

1. Unpublished observations used as evidence on both pages. Accepted. The advisory states as shown only what the published proof and the upstream source support: run 2 (10 of 10 covered, focused and approved; the workaround rows) and run 1 (all 10 copies approved, the checker measured cover and focus in 8 and crashed in 2). The other desktops, the interface qube and the Whonix `qubes.OpenURL` run go only on the audit notes page, under one plain statement that their records aren't published yet, and without numbers. Every number left on the notes page comes from the published proof, a published tracker page or the upstream source.
2. Publishing a proof whose review is in progress. Accepted, with this mechanism. The proof is the one the lane for the #6768 comment queued at 01:36Z after its council round 6 came back clean with this README (sha256 c12fa025) as its context; that queue item publishes it before the comment. This lane ships a byte-identical copy of the same rebuilt folder, checked file by file against that lane's proof-manifest.sha256, so whichever pipeline runs first publishes the same reviewed bytes. docs_publish.py skips a folder already in the tracker; SUMMARY.md asks the publisher to compare the README hash with c12fa025 in that case. The README is not edited here.
3. "Not security" for the lock screen. Accepted. The notes page states the effect: the desktop's contents show while the screen stays locked, and keyboard and mouse stay with the locker. The tag stays `bug:low` because no way for a qube, or for someone at the locked screen, to restart xfwm4 is known (the four grounds have no attacker who can cause the precondition); the page says exactly that and doesn't claim confidentiality is unaffected.

## Non-blocking

1. Separate files; MEDIUM and folder 02 are tracker classifications. Accepted: the classification row names them as this tracker's classification and predicts nothing about a QSB. Number 91 is checked again right before docs.patch is built.
2. Reuse the proof unchanged; "published-ready". Accepted: the plan now says "staged for publication", and the README isn't copied into a second text.
3. Disputed counts; incomplete measurements. Accepted: per-desktop counts are left out, and run 1 states the 2 trials whose checker crashed.
4. Order: effect, preconditions, then the workaround. Partly accepted. The summary table under the grounds names the workaround in its "Verified fix" row, so it is seen right after the effect. The sections keep the order of advisory 90 (Impact, Am I affected?, Workaround, Verify, Fix state, Technical details, What was not tested), so a reader of both advisories finds the same sections in the same places. Source-only items are marked as code reading.
5. "GUI domain". Accepted: the Qubes glossary calls it an outdated term for "interface qube" (doc.qubes-os.org glossary, read 17 Dec). The pages say "interface qube", with "GUI domain" once for readers who know the old name; `sys-gui-vnc` stays as the Salt state's name.
6. Commit-pinned references beside their claims. Accepted: each permalink sits in the row of the claim it supports, and the notes page separates the installed versions tested from the upstream revisions read.
7. #193, #201 and the comment. Accepted: no mention of an unposted comment. #193: tested with plain windows on a build of it, same stacking. #201: from the source, it keeps popups below windows it recognises as screen lockers, and the prompt isn't one. Each is stated at its level.
8. Role names in prose. Accepted; the test rule is quoted once as the proof prints it.
9. Models from the records. Accepted: the `Models used:` lines name the critics of the final round.
10. Checks. Accepted: render_md.py at desktop and phone widths in light and dark, the link check including the proof's destination, and every style-check warning answered in SUMMARY.md.

## Choice

A, as the critic also chose, with the changes above.
