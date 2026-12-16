# Push instructions: QubesOS/qubes-core-agent-windows#20, revision of 16 Dec 2026

Security grounds (as in the body's first paragraph): a compromised qube that the qrexec policy allows to call `qubes.OpenURL` in a Windows qube controls every byte of the request and can make the Windows qube start local programs instead of opening a web page, as the logged-on Windows user (an administrator in qubes made by `qvm-create-windows-qube`). Precondition: a Windows qube with Qubes Windows Tools and a policy that allows the call or a user who confirms the prompt (the default policy asks; the prompt doesn't show the URL). Shown on Qubes OS 4.3.2 with stock Qubes Windows Tools 4.3.0: `calc.exe` plus a NUL byte started Calculator and `cmd.exe` plus a NUL byte started an administrator command prompt; with this commit both are refused (exit 87).

## What is pushed

One commit that replaces the PR's only commit `5c563688657892d5c1a22113f1dbcbfcf3779dec` (written by Gemini 4 Carbon, with a tool co-author trailer).

| | |
|---|---|
| Bundle | `PR-20/qubes-core-agent-windows-20.bundle`, ref `refs/heads/fix/open-url-web-only`, sha256 `527e552dd177a29582a3d990e39474dc12b015bab78e99be3ec8b76ab0184d4b`; needs `02d51a15` |
| Commit (unsigned) | `ab69bc769e4fd38d1db6dc7af5ef3ff95c791422` (code written again in lane RESUBMIT-V3-core-agent-windows on 16 Dec 06:23 UTC by Claude Opus 5.5, from `main` with the edit tool; same tree as the reviewed and tested commits `ff064ef2` and `feeff706`, same message as `feeff706`) |
| Tree, as reviewed in the shape round | `8e31a0db68ea83db4edcb7db0c7487eb33b067a0` |
| Parent | `02d51a15f681ffc9207e2c02d823126c672c105d` (`main`, unchanged since 21 Oct 2026) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against `main` | 1 file, 33 insertions, 6 deletions (the PR head has 72 and 10) |
| Commit message | `PR-20/commit-msg.txt` (no trailer) |
| Title | `PR-20/pr-title.txt`: `open-url: open only http, https and ftp URLs [sec:mid]` (the new commit subject plus the tag set on 14 Dec) |
| Body | `PR-20/body.md` (write the proof permalink where it says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/13f990f7e995180d201cd90452e46255da708eeb/proofs/QubesOS__qubes-core-agent-windows__20-rewrite/README.md) |

## Steps

1. Re-read the PR. Expected: open, head `5c563688`, omeg's CHANGES_REQUESTED review of 10 Dec 17:53 UTC (one suggestion, applied) and his APPROVED review of 10 Dec 18:49 UTC, nothing by a person since (true in the snapshot of 15 Dec 23:51 UTC). If somebody wrote since, stop and return the item to this lane.
2. In a clone of the fork: `git fetch <bundle> fix/open-url-web-only`, check out `FETCH_HEAD`, and compare `git rev-parse 'HEAD^{tree}'` with the tree above and `git log -1 --format='%an <%ae> | %cn <%ce>'` with the identity above.
3. Sign (`git commit --amend --no-edit -S`). The tree must stay `8e31a0db...`, and `git log -1 --format=%B` must equal `PR-20/commit-msg.txt` with no `Co-authored-by` line.
4. `git push --force-with-lease=fix/open-url-web-only:5c563688657892d5c1a22113f1dbcbfcf3779dec <fork> HEAD:fix/open-url-web-only`. A force-push, because the PR has one commit and the new one replaces it.
5. Publish `proof-for-publish/QubesOS__qubes-core-agent-windows__20-rewrite/` from this lane's dir as `proofs/QubesOS__qubes-core-agent-windows__20-rewrite/` (beside the existing `proofs/QubesOS__qubes-core-agent-windows__20/`, which its README links). Put the permalink of its README.md where `body.md` says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/13f990f7e995180d201cd90452e46255da708eeb/proofs/QubesOS__qubes-core-agent-windows__20-rewrite/README.md. The folder was published once at `b383348d`; publish it again, because its README changed on 16 Dec (the pushed commit is now `ab69bc76`, and a per-step model table replaced the one-line model list), so the body must link the new permalink.
6. Replace the PR body with `body.md` (one edit) and the title with `pr-title.txt` if you agree with it.
7. No reply: nobody asked for a change after omeg's approval. The force-push outdates his approval; the body says what differs from the version he approved. Voiding that approval is the orchestrator's decision (resubmit_apply.py refuses to do it on its own); see the item's notes.
8. After the push, check `policy/qubesos/code-signing` and the GitLab pipeline on the new head.

## Records

- Decision: `PR-20/DECISION.md`. Facts: `PR-20/FACTS.md`.
- Shape round on this tree: `COUNCIL/RESUBMIT-V3-core-agent-windows-PR-20/round-1/` (GPT 6.3 Astra, `ship`, RESULT clean; RESPONSES.md, TREE). Earlier council of the same tree: `COUNCIL/RESUBMIT-CODE-core-agent-windows-20/` rounds 1 to 4 (round 4 shape: three `ship`); its round-3 points are answered in `PR-20/DECISION.md`.
- Body: written by prose_writer.py (claude-opus-5-5, fourth draft of 16 Dec 03:05 UTC, from `FACTS.md` whose testing part holds five facts, because the third draft's testing fold had seven sentences), cut round `COUNCIL/RESUBMIT-V3-core-agent-windows-PR-20-body/round-2/` (GPT 6.3 Astra, 7 cuts, reader restated the lead, RESULT clean); `body.md` is that cut text minus the two sentences about the approved version's size that the reader would skip. Round 1 of the same item judged the third draft.
- Checks: `style-check --kind pr-body` 0 failures, 1 warning (W11, the three scheme prefixes in one sentence: they are the exact allow-list the code checks, and the sentence is the round's text); `--kind commit-msg` 0 failures, 0 warnings; `--kind shape` 0 failures, 1 size warning (`PR-20/style-shape.txt`; reason in DECISION.md); proof README `--kind issue` 0 failures, 1 warning (the one-line model list).
