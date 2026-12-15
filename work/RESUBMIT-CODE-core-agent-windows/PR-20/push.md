# Push instructions for the judge: QubesOS/qubes-core-agent-windows#20, revision of 15 Dec 2026

Security grounds, unchanged from the PR. Attacker: a qube that the qrexec policy allows to call `qubes.OpenURL` in a Windows qube; it controls every byte of the request. Boundary: the Windows qube; the caller is meant to get a web page opened in the Windows qube's browser and instead gets local programs started there, as the logged-on Windows user (an administrator: qubes made by `qvm-create-windows-qube` have UAC off). Precondition: a Windows qube with Qubes Windows Tools and a policy that allows the call or a user who confirms the prompt. Shown on Qubes OS 4.3.2 with stock Qubes Windows Tools 4.3.0: `C:\Windows\System32\calc.exe` plus a NUL byte started Calculator, `C:\Windows\System32\cmd.exe` plus a NUL byte started an administrator command prompt, and `file:///C:/Windows/System32/calc.exe` started Calculator; with this commit all of them are refused and web URLs still open in Edge.

## What is pushed

One commit that replaces the PR's only commit, `5c563688657892d5c1a22113f1dbcbfcf3779dec`.

| | |
|---|---|
| Bundle | `PR-20/qubes-core-agent-windows-20-rev.bundle`, ref `refs/heads/fix/open-url-web-only`, sha256 `628df7552e80663b77507cdf5739336947f172dc4ce73abd20371eb4f3381f65` |
| Commit (unsigned) | `ff064ef2a31b084205bca752202b890c8fb1a9e4` |
| Tree, as reviewed in the shape round | `8e31a0db68ea83db4edcb7db0c7487eb33b067a0` |
| Parent | `02d51a15f681ffc9207e2c02d823126c672c105d` (`main`, unchanged since 21 Oct 2026) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against `main` | 1 file, 33 insertions, 6 deletions (the PR head has 72 and 10) |
| Commit message | `PR-20/commit-msg.txt`, byte for byte |
| Written by | Claude Opus 5.5 (the lane's writer while Claude Fable 5.2 access is constrained, 15 Dec amendment), lane RESUBMIT-CODE-core-agent-windows |

## Steps

1. Re-read the PR. Expected: open, head still `5c563688`, omeg's CHANGES_REQUESTED review of 10 Dec 17:53 UTC with one suggestion (applied), his APPROVED review of 10 Dec 18:49 UTC, and no comment or review by a person since. That was the state in the snapshot of 15 Dec 12:04 UTC. If somebody has written since, stop: what they asked for comes first, and it goes to this lane.
2. In a clone of the fork: `git fetch <bundle> fix/open-url-web-only` and check out `FETCH_HEAD`. Compare `git rev-parse 'HEAD^{tree}'` with the tree above and `git log -1 --format='%an <%ae> | %cn <%ce>'` with the identity above.
3. Sign the commit with the key used for our QubesOS commits (`git commit --amend --no-edit -S`). Check the tree hash again; it must not change. Check that `git log -1 --format=%B` still equals `PR-20/commit-msg.txt` and has no `Co-authored-by` line.
4. `git push --force-with-lease=fix/open-url-web-only:5c563688657892d5c1a22113f1dbcbfcf3779dec <fork> HEAD:fix/open-url-web-only`. It is a force-push because the PR has one commit; the new commit replaces it. Don't add a second commit.
5. Publish `proof-for-publish/QubesOS__qubes-core-agent-windows__20-rewrite/` as `proofs/QubesOS__qubes-core-agent-windows__20-rewrite/`, beside the existing `proofs/QubesOS__qubes-core-agent-windows__20/` (the record of the earlier head, which its README links). Put the permalink of its README where FACTS.md says PROOF_URL.
6. Replace the PR body with the text the prose step writes from `PR-20/FACTS.md`, with the folds from the proof folder's `traces.md`. One edit. The title may follow the new commit subject: `open-url: open only http, https and ftp URLs [sec:mid]`; the judge decides.
7. No reply: nobody asked for a change after omeg's approval (brief). The force-push dismisses or outdates his approval, so he has to review again; the new body says in its "why this design" sentence that the code is smaller with the same refusals.
8. After the push, check `policy/qubesos/code-signing` and the GitLab pipeline on the new head.

## If something has changed

- `main` has moved and the commit still applies: push as above, without a rebase. If it no longer applies, return the item to this lane.
- A review or a comment by a person has arrived: don't push. Queue their request for this lane.

## Records

- Decision and plan: `PR-20/DECISION.md`, `PR-20/PLAN.md`.
- Council: `COUNCIL/RESUBMIT-CODE-core-agent-windows-20/` on the lab host (and `/srv/lanes/council/` on aws2). Round 1 (plan) blocking, answered; round 2 (patch) incomplete, both Gemini critics failed, GPT's three blocking points answered; round 3 (patch) see SUMMARY.md of this lane; round 4 (shape, tree `8e31a0db`) clean with three `ship` verdicts (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon). Answers: `round-1/RESPONSES.md` to `round-4/RESPONSES.md` in the council folders.
- Checker on the final branch and message: `PR-20/style-shape.txt` (0 failures, 1 size warning, its sentence in `NOTES.md`), commit message 0 failures, 0 warnings.
- Live runs: the proof folder; build log `build/run-build.log` there.
