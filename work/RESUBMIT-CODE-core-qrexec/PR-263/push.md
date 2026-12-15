# Push instructions for the judge: QubesOS/qubes-core-qrexec#263, revision of 14 Dec 2026

Security grounds, unchanged from the PR. Attacker: a compromised qube, which controls only its own qrexec calls and the target it names. Boundary: dom0's decision about which RemoteVM a call reaches, made by the user in the dom0 prompt of an `ask` rule or by `target=` of an `allow` rule; the call reaches the RemoteVM the caller named instead, when that one is behind the same relay qube. Precondition: RemoteVMs are set up (opt-in, a default install has none), one relay qube serves two or more of them, and the other system's policy accepts the caller for the qube it named. Shown on Qubes OS 4.3.2: with official `qubes-core-qrexec` 4.3.15-1 a file copy landed in the qube the caller named after another RemoteVM was typed in the dom0 prompt; with this change it lands in the chosen one; with the official packages back, the old result returns. Nothing beyond that is claimed.

## What is pushed

One commit that replaces the PR's only commit, `b545286fe3f64a9dad974052978e140a6c5be442`.

| | |
|---|---|
| Bundle | `PR-263/qubes-core-qrexec-263-rev.bundle`, ref `refs/heads/fix/remotevm-transport-target`, sha256 `cb9913159dab8ab24cb5e66da486fb73d87477bd39bea7ae855bc722c360e2e5` |
| Commit (unsigned) | `f2ac6b7e6b684bb69321b3926cabf9fd2ab585b1` |
| Tree, as reviewed in the shape round | `ce404c673990757b8aa7b1de00735face6451a8a` |
| Parent | `af105736920a03d5ad1baa4c0406c67578404d20` (`main` at 19:22 UTC on 14 Dec 2026) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against `main` | 2 files, 44 insertions, 1 deletion (the PR head has 79 and 1) |
| Same commit as a patch | `PR-263/patches/remotevm-transport-target-main.patch`, byte for byte the file the shape round read (sha256 `2b1f69fcd47c65c6392d0c7e164334c304f735e79899a3104a8dbdf3b8b037fa`) |
| Written by | Claude Fable 5.2, lane RESUBMIT-CODE-core-qrexec |

## Steps

1. Re-read the PR. Expected: open, head still `b545286f`, no review, no review comment and no comment by a person. At 19:22 UTC on 14 Dec there was none, only the Codecov bot's comment. If somebody has written since, stop: what they asked for comes first, and it goes to this lane.
2. In a clone of the fork: `git fetch <bundle> fix/remotevm-transport-target` and check out `FETCH_HEAD`. Compare `git rev-parse 'HEAD^{tree}'` with the tree above and `git log -1 --format='%an <%ae> | %cn <%ce>'` with the identity above.
3. Sign the commit with C639016166787AC6 (`git commit --amend --no-edit -S`). Check the tree hash again; it must not change. Check that `git log -1 --format=%B` still equals `PR-263/commit-msg.txt` and has no `Co-authored-by` line.
4. `git push --force-with-lease=fix/remotevm-transport-target:b545286fe3f64a9dad974052978e140a6c5be442 <fork> HEAD:fix/remotevm-transport-target`. It is a force-push because the PR has one commit and no review. Don't add a second commit.
5. Publish `proof-for-publish/QubesOS__qubes-core-qrexec__263/` as `proofs/QubesOS__qubes-core-qrexec__263/`. The page links the first commit's record as `../QubesOS__qubes-core-qrexec__remotevm-transport-target/README.md`, which is already in the tracker, so the folder has to sit beside it. `style-check --kind issue` on its README gave 0 failures and 0 warnings (`PR-263/style-proof-readme.txt`). Put the permalink where FACTS.md says `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md`.
6. Replace the PR body with the text the prose step writes from `PR-263/FACTS.md`, with the folds from the proof folder's `traces.md`. One edit. The title stays `policy: pass the resolved target to the RemoteVM transport [sec:mid]`.
7. No comment on the PR: nobody asked anything.
8. After the push, check `policy/qubesos/code-signing` and the GitLab pipeline on the new head.

## If something has changed

- `main` has moved and the PR still merges: push as above, without a rebase. If the commit no longer applies, return the item to this lane; don't resolve a conflict in a judge session.
- A review or a comment by a person has arrived: don't push. Queue their request for this lane.
- `release4.3`: no PR unless a maintainer asks for one. The same change for 4.3 is in the proof folder (`patches/remotevm-transport-target-r43.patch`, tree `ab847309952d88a39eb6d42d3e610d0811ba7547` on `v4.3.15`, which is the head of `release4.3`, `205db68a`). The live runs used it.
- The body edit `TIGHTEN-POSTS-20261214-r11-QubesOS-qubes-core-qrexec-263` is held by the orchestrator and must not be applied; the new body replaces what it would have shortened.

## Records

- Decision and plan: `PR-263/DECISION.md`, `PR-263/PLAN.md`.
- Council: `/srv/lanes/council/RESUBMIT-CODE-core-qrexec-263/` on aws2, the same files in `COUNCIL/RESUBMIT-CODE-core-qrexec-263/` on the lab host. Round 1 (plan) blocking and answered, round 2 (patch) one blocking point, fixed in the commit message, round 3 (patch) clean, round 4 (shape, tree `ce404c67`) clean with three `ship` verdicts. Critics in every round: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5. Answers: `PR-263/round-1-RESPONSES.md` to `round-4-RESPONSES.md`.
- Checker output on the final branch and message: `PR-263/style-shape.txt` (0 failures, 2 `test-copy` warnings, each with its sentence in `NOTES.md`), `PR-263/style-commit-msg.txt` (0 failures, 0 warnings).
- Tests and live runs: the proof folder; the list with file names is in `PR-263/FACTS.md`.
- Who wrote what: `SUMMARY.md`, model record.
