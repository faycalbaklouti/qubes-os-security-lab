# Push instructions for the judge: QubesOS/qubes-doc#1788, revision of 14 Dec 2026

Security grounds, unchanged from the PR: anyone who can change the stored backup file (the drive, server or qube that holds it), without the passphrase, gets changed data into the `private.img` or `qubes.xml` that the manual emergency restore extracts. The boundary is the integrity of the backup. Precondition: the owner restores by hand with this page, which is rare. Shown on backups made by Qubes OS 4.3.2: single flipped bits ended up in the extracted files in 53 of 56 runs with the page's commands and in none with the change.

## What is pushed

One commit that replaces the PR's only commit `5a2771e98b55146be282f0da6d1f7cfddbf63c28`.

| | |
|---|---|
| Bundle | `PR-1788/qubes-doc-1788.bundle`, ref `refs/heads/doc-emergency-restore-verify` |
| Commit (unsigned) | `8fd757e103c1065026e206fa4858e3090180e784` |
| Tree, as reviewed in the shape round | `3f3e1257c7e07ff2a71bfd1fc1ed93860aee9a83` |
| Parent | `43dfee9c459220c6460312505deecd9e7cc1e681` (qubes-doc main on 14 Dec 2026) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against main | 1 file, 6 insertions, 2 deletions (the PR head has 16 and 1) |
| Written by | Claude Fable 5.2, lane RESUBMIT-CODE-doc |

## Steps

1. Re-read the PR: state open, head still `5a2771e9`, no review, review comment or comment by anyone but us. At 17:16 UTC on 14 Dec there was none. If somebody has written since, stop: the 24-hour rule then counts from their text, and what they asked for comes first.
2. In a clone of the fork (`faycalbaklouti/qubes-doc`): `git fetch <bundle> doc-emergency-restore-verify` and check out `FETCH_HEAD`. Check `git rev-parse 'HEAD^{tree}'` against the tree above and `git log -1 --format='%an <%ae> | %cn <%ce>'` against the identity above.
3. Sign the commit with C639016166787AC6 (`git commit --amend --no-edit -S`), then check the tree hash again: it must not change.
4. `git push --force-with-lease=doc-emergency-restore-verify:5a2771e98b55146be282f0da6d1f7cfddbf63c28 <fork> HEAD:doc-emergency-restore-verify`. Force-push because the PR has a single commit and no review; no second commit.
5. Publish `proof-for-publish/QubesOS__qubes-doc__1788-extract-only-verified-parts/` and put its permalink where FACTS.md says `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f54a159d1a4490aec9cfdd25e8f1f281e6188816/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/README.md`. The folder that the body links now (`proofs/QubesOS__qubes-doc__emergency-restore-verify-first/`) tested the earlier head; leave it in the tracker and don't link it from the new body.
6. Replace the PR body with the text the prose step writes from `PR-1788/FACTS.md`, and set the title to the commit subject plus ` [sec:low]` ("Emergency restore v4: extract only verified parts [sec:low]") unless the prose step decides otherwise. One edit. The title on the PR now says "verify every part before extracting it", which the new commit doesn't do.
7. No comment on the PR: nobody asked anything.
8. Check that the Read the Docs status on the new head passes.

## If something has changed

- main has moved and the PR still merges: push as above, no rebase.
- QubesOS/qubes-doc#1780 (theme change by maiska, open on 14 Dec 17:00 UTC) re-indents this page. If it was merged first and the commit no longer applies, return the item to this lane; don't resolve the conflict in a judge session.

## Records

- Decision and plan: `PR-1788/DECISION.md`, `PR-1788/PLAN.md`.
- Council: `/srv/lanes/council/RESUBMIT-doc-1788/` on aws2, copy in `COUNCIL/RESUBMIT-doc-1788/` on the lab host; the rounds and their results are listed in the lane's SUMMARY.md.
- Mechanical checks on the commit: `PR-1788/style-shape.txt` (tree `3f3e1257`, 0 failures, 0 warnings) and `PR-1788/style-commit-msg.txt` (0 failures, 0 warnings).
- Tests: `proof-for-publish/QubesOS__qubes-doc__1788-extract-only-verified-parts/`.
- An unconfirmed lead about steps 1 and 7 of the same page is in the lane's `TRACKER-NOTES.md`, item 1. It is not part of this PR and nothing about it goes into the PR text.
