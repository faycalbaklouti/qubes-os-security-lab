# Push notes for the judge: QubesOS/qubes-gui-daemon#198, revision of 16 Dec 2026

Security grounds. Attacker: a compromised qube that has the microphone attached; it controls how fast it reads the recorded audio from its vchan. Boundary: the user's decision in dom0 to take the microphone away (`qvm-device mic detach` or the devices widget); the qube still gets audio recorded after it. Precondition: the user attached the microphone to that qube (a per-qube choice, off by default). Shown on bare-metal Qubes OS 4.3.2 with dom0 packages built from `main`: a qube reading 37 kB/s got the 5 s played after the detach (881,852 bytes) and the detach took effect after 64 s; a qube that read nothing got the 3 s recorded between a detach and a new attach (529,052 bytes). With this commit both got 0 bytes and the detach took effect within 30 ms.

## What is pushed

One commit that replaces the PR's only commit, `be749abed84779afb1b1f3f619898ee04b4b6116` (Gemini 4 Carbon's code of 11 Dec).

| | |
|---|---|
| Bundle | `PR-198/qubes-gui-daemon-198.bundle`, ref `refs/heads/fix/pacat-mic-detach`, sha256 `9ff586de3165a41f0f9638fa364f7d3791979ffcd77757535cbb3398fdca1bdc`; it needs `4d8c2519ec70` |
| Commit (unsigned) | `a6e4c06bc8b6729fb67995ae375f6339980ff54b` |
| Tree, as reviewed in the shape round | `8d6de2cc280870e02e35d5451f28c1c491e15bbf` |
| Parent | `4d8c2519ec7037d4cf7199404505418d343e401d` (`main`, unchanged on 16 Dec 00:50 UTC) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against `main` | 2 files, 41 insertions, 33 deletions; with `-w` 18 and 10 (the PR head has 178 and 38) |
| PR branch and base | `fix/pacat-mic-detach` on the fork, base `main` |
| Title | `PR-198/pr-title.txt`: `pulse: wait for record vchan space in the main loop [sec:mid]` (the commit subject plus the tag of the 15 Dec re-judge) |
| Body | `PR-198/body.md` |

## Steps

1. Re-read the PR. Expected: open, head `be749abe`, no review, one comment by Demi Marie Obenour (14 Dec 16:46 UTC) that asks for nothing. If anybody has written since, stop: their request comes first and goes back to a lane.
2. Fetch the bundle into a clone of the fork (`git fetch <bundle> fix/pacat-mic-detach`), check out `FETCH_HEAD`, and compare `git rev-parse 'HEAD^{tree}'` with the tree above and the author and committer with the identity above.
3. Sign (`git commit --amend --no-edit -S`); the tree must not change. `git log -1 --format=%B` must equal `PR-198/commit-msg.final.txt` and carry no `Co-authored-by` line.
4. `git push --force-with-lease=fix/pacat-mic-detach:be749abed84779afb1b1f3f619898ee04b4b6116 <fork> HEAD:fix/pacat-mic-detach`. A force-push, because the PR has one commit that is replaced and no review.
5. Publish `proof-for-publish/QubesOS__qubes-gui-daemon__198-revision/` over `proofs/QubesOS__qubes-gui-daemon__198-revision/`. Against the published copy (tracker `a1ef3c18`) it adds `logs/build/` (named in the README but left out then), `logs/ci-checks-2026-12-16.txt`, one sentence that Qubes OS 4.3 is affected (with the link to the PR's first record, which shows it on the official 4.3.20 packages), and the per-step `Models used:` line; nothing else changes. Put the permalink of its README.md where body.md says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4b5e2d2c3b9da8642dcf2c1923f594a9c1d7a086/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md.
6. Replace the title with `PR-198/pr-title.txt` and the body with `PR-198/body.md` in one edit. No comment: nobody asked anything.

## Checks done in this lane

- `style-check --kind commit-msg`: 0 failures, 0 warnings (`PR-198/style-commit-msg.txt`).
- `style-check --kind shape --git <checkout> --base origin/main`: 0 failures, 1 warning (74 changed lines; 28 without whitespace, the rest is `send_rec_data()` indented under the new loop) (`PR-198/style-shape.txt`).
- `style-check --kind pr-body` on body.md: 0 failures, 1 warning (one semicolon the cut round left) (`PR-198/style-body.txt`).
- `style-check --kind issue` on the proof README: 0 failures, 15 warnings, 12 of them in the 14 Dec text (`PR-198/style-proof-readme.txt`).
- Build with `-Werror`, black and the microphone tests on `main` and on the commit, 16 Dec (`logs/ci-checks-2026-12-16.txt` in the proof folder).

## Councils

- Code: COUNCIL/RESUBMIT-gui-daemon-198 rounds 1 to 5 (14 Dec: plan, patch, shape on this tree, clean) and COUNCIL/RESUBMIT-V3-gui-daemon-PR-198 round 1 (16 Dec: shape on tree `8d6de2cc`, GPT 6.3 Astra, ship, 0 blocking points; TREE and RESPONSES.md in the round folder).
- Text: COUNCIL/RESUBMIT-V3-gui-daemon-PR-198-body round 1 (cut-only and reader, GPT 6.3 Astra, clean). body.md is the round's cut text with the two security grounds a cut removed put back and one reader-skimmed sentence deleted; RESPONSES.md lists each change.

## If something has changed

- `main` has moved and the commit still applies: push as above without a rebase. If it no longer applies, return the item to this lane.
- `release4.3`: the commit cherry-picks cleanly onto `0542143`; no PR for it unless a maintainer asks.
- Our PR #200 changes the same file; the revision builds with #200 applied on top (`logs/ci-checks.txt` in the proof folder).
