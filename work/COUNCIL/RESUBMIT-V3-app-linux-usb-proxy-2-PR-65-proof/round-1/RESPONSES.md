# RESPONSES, plan round 1 (critic GPT 6.3 Astra)

Writer: Claude Opus 5.5 (anthropic/claude-opus-5-5), lane RESUBMIT-V3-app-linux-usb-proxy-2, 17 Dec 2026.

## BLOCKING

1. Tree check can't see the message defect. Accepted. The three patches were exported with `git format-patch -o bp 9d4e53d..a7c7646` into an empty directory. The files that go into `branch-patches/` are copied from that export and compared with `cmp` after the copy. Against the old published patches, `diff` shows only the three `From <sha>` lines and the commit-1 message (the N3 clause is gone, and "on a port that is already in the cache" is there). Applying them with `git am` on 9d4e53d gives trees 86a6ae6f, f23d6ed8 and 642897d8, which match the commit table.
2. The models table isn't in the source README. Accepted as far as the lane can do it. The pipeline writes that table after the lane's STATUS, so the lane can't produce the published bytes. Instead, `README.preview.md` is the new README with the table the pipeline will write, built from the new `models` field in the published format. That full preview goes to prose round 2. The review row now records N3-REVIEW, N3-REVIEW-2 and N3-REVIEW-3, and this proof-page council. The item notes ask the judge to check that the republished page matches the preview.
3. Links and publication not verified. Partly accepted. The lane checks that `body.md`, `push.md` and the three replies differ from their current text only in the proof link, which becomes `PROOF_URL` (diffs kept in PR-65/proof-fix/). Publishing and putting in the permalink happen after STATUS (proof_step.py), so the lane can't check the published permalink. The item notes ask the judge to check it, with the three patch files and the linked logs.

## NON-BLOCKING

1. Opening sentence starts with the document. Not taken. The hold is about four stale facts, and the opening is correct and was already judged. Rewriting it widens the change past the hold.
2. Commit-table row. Taken: "For a port already in the cache, the QubesDB watch defers attachment changes until the call ends. It then compares the attachments again." The success condition and the refusal of a second call on the same port stay.
3. Gap wording. Taken: "One gap is left. If the QubesDB watch first sees an uncached port during an attach, it can report the attachment. The caller then reports it again." It says the same as the events reply that passed N3-REVIEW-3.
4. "every attach is reported twice" generalizes. Taken as a cut to the observed count: "Without the hold, the frontend got 10 attach events for 5 attaches." (row G of the table). I didn't add "the port was already cached", because the page shows no line that proves it.
5. Disclosure. Taken: "Claude Opus 5.5 adapted Ben Grande's `fbe494a`, wrote the remaining changes and this page, and ran the tests. Nothing was checked by hand." The reviewers are in the generated table.
6. Keep the existing runs. Agreed. No live run is repeated, because the tree is unchanged.
7. Render check. Done: `render_md.py --tiles all` on the preview with the new branch-patches (desktop and phone, light and dark, in proofix/render/shots on aws2). The edited row and paragraphs render cleanly, and the phone tables scroll sideways as before. `style-check --kind issue` on the new README gives 0 failures and 0 warnings.
