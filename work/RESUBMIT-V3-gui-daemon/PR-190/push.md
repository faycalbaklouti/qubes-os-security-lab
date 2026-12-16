# Push notes for the judge: QubesOS/qubes-gui-daemon#190, revision of 16 Dec 2026

Kind `[bug:mid]`, no security claim: the qube whose windows disappear is the one the user pastes into. Non-security, so the pipeline's one-open-PR-per-repository pacing applies.

## What is pushed

One commit that replaces the PR's only commit, `f14872854767c358e0fd8c4f3e67f612cc1d06ae` (code author not recorded, original text by Gemini 4 Carbon, with a `Co-authored-by: sisyphus-dev-ai` trailer).

| | |
|---|---|
| Bundle | `PR-190/qubes-gui-daemon-190.bundle`, ref `refs/heads/fix/double-buffer-image-max`, sha256 `89dc8cc28c2023146d31ecd2381e4f88cf5158d2f9cad0e11ca046ed26c1cc4e`; it needs `4d8c2519ec70` |
| Commit (unsigned) | `a1ecf0e930d0ae06eee8105b68b2ac81d3feb522` |
| Tree, as reviewed in the shape round | `c1befca76decfd4527265f5349873d4be543a8ee` |
| Parent | `4d8c2519ec7037d4cf7199404505418d343e401d` (`main`, unchanged on 16 Dec 03:10 UTC); the PR's head sits on the older merge base `9d1dc9648e7f` |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff | against `main` 1 file, 2 insertions, 1 deletion; the PR head against its merge base has 33 insertions and 19 deletions |
| PR branch and base | `fix/double-buffer-image-max` on the fork, base `main` |
| Title | unchanged: `gui-common: raise BUFFER_SIZE_MAX to fit clipboard images [bug:mid]` (the commit subject plus the tag) |
| Body | `PR-190/body.md` |

## Steps

1. Re-read the PR. Expected: open, head `f1487285`, no review, no comment (snapshot of 16 Dec 03:03 UTC). If anybody has written since, stop: their request comes first and goes back to a lane.
2. Fetch the bundle into a clone of the fork (`git fetch <bundle> fix/double-buffer-image-max`), check out `FETCH_HEAD`, and compare `git rev-parse 'HEAD^{tree}'` with the tree above and the author and committer with the identity above.
3. Sign (`git commit --amend --no-edit -S`); the tree must not change. `git log -1 --format=%B` must equal `PR-190/commit-msg.final.txt` and carry no `Co-authored-by` line.
4. `git push --force-with-lease=fix/double-buffer-image-max:f14872854767c358e0fd8c4f3e67f612cc1d06ae <fork> HEAD:fix/double-buffer-image-max`. A force-push, because the PR has one commit that is replaced and no review. The new commit sits on current `main`.
5. Publish `proof-for-publish/QubesOS__qubes-gui-daemon__190-revision/` as `proofs/QubesOS__qubes-gui-daemon__190-revision/` (PNG files through Git LFS). Its README links the first record as `../QubesOS__qubes-gui-daemon__190/README.md`. Put the permalink of its README.md where body.md says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cfd854bb1447787d461f78774bdacd71a050586c/proofs/QubesOS__qubes-gui-daemon__190-revision/README.md, and the raw permalinks of `shots/190-main-2560x1600.png` and `shots/190-rev190-2560x1600.png` where body.md says SHOT_MAIN_URL and SHOT_REV_URL.
6. Replace the body with `PR-190/body.md`. No comment: nobody asked anything.

## Checks done in this lane

- `style-check --kind commit-msg`: 0 failures, 1 warning: the prefix `gui-common:` isn't in the checker's list of recent prefixes. Kept: it names the changed directory, and 8ab0f63 in this repository's history uses it (`PR-190/style-commit-msg.txt`).
- `style-check --kind shape --git <checkout> --base 4d8c2519`: 0 failures, 0 warnings; 3 changed non-test lines; tree `c1befca7` (`PR-190/style-shape.txt`).
- `style-check --kind pr-body` on body.md: 0 failures, 0 warnings (`PR-190/style-body.txt`).
- `style-check --kind issue` on the proof README: 0 failures, 31 warnings, all about dense method sentences on the proof page (`PR-190/style-proof-readme.txt`).
- Build with `-Werror` (0 warnings), black and the microphone tests (9 of 9) on `main` and on the commit (`work/logs/ci-checks.txt`, `work/logs/lint-tests.txt` in this lane).
- End to end, 16 Dec, run `t190v3e.sh` on Qubes OS 4.3.2 with dom0 RPMs built from `main`, this tree and `main` again; every case ran on the installed binary (`same` in the log). The official 4.3.20 packages went back at the end (header hashes OK, `rpm -V` clean) and the test qubes were removed.

## Councils

- Code: COUNCIL/RESUBMIT-V3-gui-daemon-PR-190 round 1 (plan, GPT 6.3 Astra, 3 blocking points on accuracy, fixed in the text, CHOICE C), round 2 (patch, GPT 6.3 Astra, 2 blocking points: the 64 MiB and stop-reading cases and a screenshot pair, answered by the 16 Dec run) and round 3 (shape on tree `c1befca7`, GPT 6.3 Astra, ship, 0 blocking points; TREE and RESPONSES.md in the round folder).
- Text: COUNCIL/RESUBMIT-V3-gui-daemon-PR-190-body rounds 1 to 3 (cut-only and reader, GPT 6.3 Astra, clean). Round 2 couldn't shorten the testing fold, so the writer wrote the text again from the fact sheet, and round 3 cut that draft. body.md is round 3's cut text minus one sentence the reader skimmed; RESPONSES.md says which.

## If something has changed

- `main` has moved and the commit still applies: push as above without a rebase. If it no longer applies, return the item to this lane.
- `release4.3` has no image clipboard, so no backport is needed.
