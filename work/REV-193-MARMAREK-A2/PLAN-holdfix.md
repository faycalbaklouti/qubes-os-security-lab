# REV-193-MARMAREK-A2 plan: answer the pre-judge hold on the #193 revision


The pre-judge held REV-193-MARMAREK-A2-revision (automatic round 1) for two points. The code, the title and the reply are not in question.

1. COUNCIL/REV-193-MARMAREK-A2-code/round-1 and COUNCIL/REV-193-MARMAREK-A2-body-r3/round-1 have no RESPONSES.md, so the three edits the body makes to the cut text are unrecorded.
2. The body links the proof page and both screenshots at `blob/main` and `raw/main`, not at the published tracker commit 8abb59f5.

Options for point 2:
A. Replace `main` with `8abb59f5913f2e27279d0884cf280db6c7ec0003` in the three URLs (one proof link in the testing fold, two screenshot links in the log fold). Nothing else changes. At that commit the README is byte-identical to proof-for-publish/QubesOS__qubes-gui-daemon__193-r3/README.md (sha256 6bae2227), and the README and both PNGs answer 200 at those URLs.
B. Use a `TRACKER_SHA` token for the executor to fill. Ruled out: the proof is already published, so a token adds a step that can fail, and the judge asked for 8abb59f5.
C. Write the body again. Ruled out: the judge asked to change nothing else, and no fact in the body changed.
Preference: A. A commit permalink can't drift when the tracker's main moves on, and the item's `proof` field already points to 8abb59f5.

For point 1: write both RESPONSES.md files from the round records (the critic's and reader's files, the cut text, and `diff` of the cut text against body.md). They answer every point and record the edits made when each round ran. No new code or prose round, because neither round's result changes.

Then: one cut-only prose round isn't run on a three-URL change, because no wording changes. The style-check pr-body run on the new body must still show 0 FAIL. Update the queue item in place (planned_sha256 of body.md, notes), copy both RESPONSES.md files to aws COUNCIL, and add the files to SUMMARY.md and NOTES.md before writing STATUS done.
