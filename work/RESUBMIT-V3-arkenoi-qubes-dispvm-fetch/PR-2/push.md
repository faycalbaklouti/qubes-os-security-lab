# Push instructions for arkenoi/qubes-dispvm-fetch#2

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-arkenoi-qubes-dispvm-fetch, the PR's code author for this revision). For the judge; the lane has no credentials and pushed nothing.

## What goes out

Two commits that replace the PR's single commit `76afb78` (written by Gemini 4 Neon, so written again here): the fix with one README line, then three test cases in the repository's own suite with the README "Tests" update. Same behaviour and the same rejection message as `76afb78`; the type check of `76afb78` is gone because the name check alone keeps every other entry out (DECISION.md).

| | |
|---|---|
| PR | https://github.com/arkenoi/qubes-dispvm-fetch/pull/2 |
| Head branch | `fix/single-file-tar-extraction` in `faycalbaklouti/qubes-dispvm-fetch` (the name stays; GitHub ties the PR to it) |
| Head on GitHub now | `76afb7860b98b67553ed4c795ea07cd170785c23` (`git ls-remote` of the fork and `refs/pull/2/head`, 16 Dec ~04:15 UTC) |
| Bundle | `qubes-dispvm-fetch-2.bundle`, sha256 `9361c594e7cb366a9c3dd5e7e6eacc5f6483d946eccb05a4c4a5d0debefdf4fd`, complete history |
| Ref in the bundle | `refs/heads/rv3df/2` = `c870e24454455651495e4b41437e54af2a7157a9` (unsigned) |
| Commits | `9637d26d125e7b94802a2fdf4b66245ed68e3ebd` "Accept only the requested file in --file mode", `c870e24454455651495e4b41437e54af2a7157a9` "Test --file downloads with an extra or renamed file" |
| Parent | `1cb87db8c9d99a9aa984a6075c7d78198fe61e3a` (upstream `main`, unchanged since the PR was opened) |
| Tree the shape review judged | `d2ac77f30d51b2c9611f2bc7cc6e4fbf95863fed` (COUNCIL/RESUBMIT-V3-arkenoi-qubes-dispvm-fetch-PR-2-shape/round-1, verdict ship) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers |
| New title | `Accept only the requested file in --file mode [sec:low]` (title.txt) |
| Diff against `main` | old head: `1 file changed, 6 insertions(+), 2 deletions(-)`; this revision: `4 files changed, 23 insertions(+), 7 deletions(-)` (code 7+3, README 7+3, tests 9+1) |

## Steps

1. Read the PR and issue #1 again (body, comments, reviews, head). If anyone has commented or reviewed since 16 Dec 03:03 UTC, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-dispvm-fetch`:

   ```
   git bundle verify qubes-dispvm-fetch-2.bundle
   git fetch qubes-dispvm-fetch-2.bundle refs/heads/rv3df/2
   git checkout -B fix/single-file-tar-extraction FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print d2ac77f30d51b2c9611f2bc7cc6e4fbf95863fed
   git log --format='%an <%ae>%n%cn <%ce>%n%B' 1cb87db8c9d99a9aa984a6075c7d78198fe61e3a..HEAD
   ```

3. Sign both commits without changing them (key C639016166787AC6; the PR's earlier commit was signed the same way):

   ```
   git rebase --exec 'git commit --amend --no-edit -S' 1cb87db8c9d99a9aa984a6075c7d78198fe61e3a
   git rev-parse HEAD^{tree}        # must still print d2ac77f30d51b2c9611f2bc7cc6e4fbf95863fed
   ```

4. Push once:

   ```
   git push --force-with-lease=fix/single-file-tar-extraction:76afb7860b98b67553ed4c795ea07cd170785c23 origin HEAD:fix/single-file-tar-extraction
   ```

5. Publish `proof-for-publish/arkenoi__qubes-dispvm-fetch__2-r2/` from the lane dir and put the permalink of its README where `body.md` says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/bc1cc28e08ba063e37e7fabe2da09b4925911db7/proofs/arkenoi__qubes-dispvm-fetch__2-r2/README.md.
6. Set the title from title.txt and replace the PR body with `body.md` (written again from FACTS.md, not edited on top of the old body). No reply is owed: nobody has commented on the PR or the issue.
7. The queued issue rework `RESUBMIT-V3-ISSUES-other-2-qubes-dispvm-fetch-1` links the first proof page and quotes head `76afb78`; its lines stay true for that head, and the rejection message is unchanged. Consider pointing it at the new proof page when both are applied (PR-2/TRACKER-NOTES.md, note 3).

## Checks already done on this branch

- `style-check --kind commit-msg --repo arkenoi/qubes-dispvm-fetch` on both messages: 0 failures, 2 warnings each (`S11 dash_semicolon` on the literal options `--file` and `--sha256`).
- `style-check --kind shape`: 0 failures, 1 warning (`old-tests`: one fixture line in `tests/evil.py` now writes the shared `ok/readme.txt` entry for every case except the three download cases, so the 25 existing cases get the same archive) (`style-shape.txt`).
- `tests/run-tests.sh` as an unprivileged user: final branch 28/28; fix commit alone 25/25; test commit on `main` and final branch with the fix reverted 26/28 (the two new rejection cases fail).
- Council: plan (round 1), patch (rounds 2 and 3, clean) and shape (separate item, round 1, ship), each by GPT 6.3 Astra; every point answered in the rounds' RESPONSES.md.
- End to end on bare-metal Qubes OS 4.3.2 with real disposables: stock and reverted wrote `planted-extra.txt` into dom0 after "SHA-256 verified in dom0"; the branch rejected the transfer and wrote nothing; clean `--sha256`, `--git` and auto-detected fetches worked (proof folder).
