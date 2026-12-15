# Push instructions for the judge: QubesOS/qubes-gui-daemon#193, revision of 14 Dec 2026

Security grounds. Attacker: a compromised qube, which controls the GUI protocol messages its side sends to `qubes-guid` (map, unmap, configure, window flags). Boundary: the window decorations dom0 draws, the title bar with the qube's name and the colored frame, which tell the user which qube a window belongs to. Precondition: a default installation with xfwm4; no user action. Shown on bare-metal Qubes OS 4.3.2 with packages built from `main`: 5 of 5 minimized tries and 90 of 105 race tries ended with the window in a frame with override-redirect set, and the qube's pixels then covered 99.8% of the title bar; with i3 also 90 of 105. With this change 0 of 5 and 0 of 105 (xfwm4 and i3), and the window keeps its frame and name. The maintainers labelled the issue `security` and `P: major`; the title keeps `[sec:high]`.

## What is pushed

One commit that replaces the PR's only commit, `63761e0a605abae5f6953e249faac4764a43d88d`.

| | |
|---|---|
| Bundle | `PR-193/qubes-gui-daemon-193-rev.bundle`, ref `refs/heads/fix/framed-window-override-redirect`, sha256 `f4d38e6f4df2ffb96563575db0966766e869cfb73b8e237c78768b34e994e08a` |
| Commit (unsigned) | `39ccffe8455b35fe33454af29314c75eae08a7dc` |
| Tree, as reviewed in the shape round | `3988cdb76f59a7fd2f37bc78f1fe9ce98bd23288` |
| Parent | `4d8c2519ec7037d4cf7199404505418d343e401d` (`main` at 21:46 UTC on 14 Dec 2026) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against `main` | 1 file, 40 insertions (the PR head has 2 files, 123 and 7) |
| Same commit as a patch | `PR-193/patches/0001-xside-clear-override-redirect-of-a-window-in-a-WM-fr.patch`; its diff is identical to the one the shape round read (the message differs by one sentence, changed after round 6) |
| Written by | Claude Fable 5.2, lane RESUBMIT-CODE-gui-daemon |

## Steps

1. Re-read the PR. Expected: open, head still `63761e0a`, no review, no comment. If somebody has written since, stop: what they asked for comes first, and it goes to this lane.
2. In a clone of the fork: `git fetch <bundle> fix/framed-window-override-redirect` and check out `FETCH_HEAD`. Compare `git rev-parse 'HEAD^{tree}'` with the tree above and `git log -1 --format='%an <%ae> | %cn <%ce>'` with the identity above.
3. Sign the commit (`git commit --amend --no-edit -S`). Check the tree hash again; it must not change. Check that `git log -1 --format=%B` still equals `PR-193/commit-msg.txt` and has no `Co-authored-by` line.
4. Run `style-check --kind commit-msg` once on a host with spaCy (on the lane host its linguistic detectors were skipped; `PR-193/style-commit-msg.txt`: 0 failures, 0 warnings).
5. `git push --force-with-lease=<branch>:63761e0a605abae5f6953e249faac4764a43d88d <fork> HEAD:<branch>`, with the PR's head branch name. It is a force-push because the PR has one commit and no review. Don't add a second commit.
6. Publish `proof-for-publish/QubesOS__qubes-gui-daemon__193-revision/` as `proofs/QubesOS__qubes-gui-daemon__193-revision/`. Its README links the first commit's record as `../QubesOS__qubes-gui-daemon__193/README.md`, so the folder sits beside it. The screenshots are PNG and go through Git LFS. `style-check --kind issue` on the README: 0 failures, 17 warnings (`PR-193/style-proof-readme.txt`). Put the permalink where FACTS.md says `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1e324470905c25945e0a3b4cb756d81c8207c7ac/proofs/QubesOS__qubes-gui-daemon__193-revision/README.md`.
7. Replace the PR body with the text the prose step writes from `PR-193/FACTS.md`, with the folds from the proof folder's `traces.md`, and the screenshot pair embedded from the published folder. One edit. The title becomes the commit subject plus `[sec:high]`.
8. No comment on the PR: nobody asked anything.

## If something has changed

- `main` has moved and the PR still merges: push as above, without a rebase. If the commit no longer applies, return the item to this lane.
- A review or a comment by a person has arrived: don't push. Queue their request for this lane.
- `release4.3` and `release4.2`: the commit cherry-picks cleanly onto both (`PR-193/SHORTSTAT.txt`). No PR for them unless a maintainer asks.

## Timing

No review and no comment by another person on the PR or the issue, so `not_before` is empty.

## Records

- Decision and plan: `PR-193/DECISION.md`, `PR-193/PLAN.md`.
- Council: `/srv/lanes/council/RESUBMIT-gui-daemon-193/` on aws2, the same files in `COUNCIL/RESUBMIT-gui-daemon-193/` on the lab host. Round 1 (plan); rounds 2 to 5 (patch), each with blocking points answered in the code or the message; round 6 (arbiter) blocking on one point of evidence, closed by the must-keep rerun on the shipped tree; round 7 (shape, tree `3988cdb7`) clean with three `ship` verdicts. Critics: GPT 6.3 Astra and Gemini 4 Neon in every round (the tool counted Gemini 4 Neon's round-4 critique as failed; Gemini 4 Carbon gave a valid one in that round), with Claude Opus 5.5, Claude Fable 5.2 or Gemini 4 Carbon as the third. GPT and Gemini are the reviews from other families than the author.
- Checker output: `PR-193/style-shape.txt` (0 failures, 1 size warning: 40 changed lines, reason in DECISION.md "Size"), `PR-193/style-commit-msg.txt`.
- Tests and live runs: the proof folder.
- Who wrote what: `SUMMARY.md`.
