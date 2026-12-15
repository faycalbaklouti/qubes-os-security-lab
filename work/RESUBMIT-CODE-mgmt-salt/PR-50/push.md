# Push instructions for the judge: QubesOS/qubes-mgmt-salt#50, revision of 14 Dec 2026

Security grounds. Attacker: whoever prepared a backup that the user restores with `qvm-backup-restore --paranoid-mode`, the restore mode for backups the user doesn't trust; they control the names and private volumes of the qubes in it. Boundary: a qube from that backup named `disp-mgmt-<target>` gets a root shell in another existing qube, the target, which wasn't in the backup, and a copy of the target's rendered Salt pillar, because qubesctl uses any qube with that name as its management DispVM. Precondition: the user restores such a backup in paranoid mode (opt-in) and later runs qubesctl for that target while the restored qube exists. Shown on Qubes OS 4.3.2 on real hardware: with the shipped qubes-mgmt-salt-admin-tools 4.2.4-1 and with `main`, the restored qube wrote a file as root in the target and received its pillar; with this change qubesctl refused the taken name (exit status 1), and neither happened; with the change reverted, the same as `main`. Tag `[sec:mid]`, the same as QubesOS/qubes-issues#11412; no maintainer `security` label.

## What is pushed

One commit that replaces the PR's only commit, `81774bc788505c8347a6a9b626f45010e80535fe`.

| | |
|---|---|
| Bundle | `PR-50/final/qubes-mgmt-salt-50-revision.bundle`, ref `refs/heads/fix/unique-disp-mgmt-qube`, prerequisite `f3619c8a669cc76961f551fae64ed618b0d6e4bb`, sha256 `83ba6be4e6e21b676dc9abe332b045f0f1b7470a883478604017d309dc365ef2` |
| Commit (unsigned) | `17909d5f6ab3ba0e35cbdd516836e245521a3a1c` |
| Tree, as reviewed in the shape rounds (6 and 9) | `2875bb75a1282568a1adaedbe63baedab71cf04f` |
| Parent | `f3619c8a669cc76961f551fae64ed618b0d6e4bb` (`main`, unchanged at 11:19 UTC on 15 Dec 2026) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against `main` | 1 file, 15 insertions, 12 deletions (the PR head: 1 file, 16 and 12); `PR-50/final/SHORTSTAT.txt` |
| Same commit as a patch | `PR-50/final/0001-Always-create-a-new-management-DispVM.patch`, byte for byte the artifact of council rounds 8 and 9 |
| Commit message | `PR-50/commit-msg.txt` (equal to `git log -1 --format=%B 17909d5f`) |
| Written by | code: Claude Fable 5.2; commit message: Claude Fable 5.2, edited by Claude Opus 5.5 (refusal fallback, 14 Dec 22:44-22:59 UTC) |
| PR head branch | `faycalbaklouti/qubes-mgmt-salt`, branch `fix/unique-disp-mgmt-qube` |

## Steps

1. Re-read the PR and QubesOS/qubes-issues#11412. Expected: PR open, head still `81774bc7`, no review, no review comment, no issue comment; the issue without a comment. If somebody has written since, stop: what they asked for comes first, and it goes back to this lane.
2. In a clone of the fork: `git fetch <bundle> fix/unique-disp-mgmt-qube` and check out `FETCH_HEAD`. Compare `git rev-parse 'HEAD^{tree}'` with the tree above and `git log -1 --format='%an <%ae> | %cn <%ce>'` with the identity above. `git rev-list --count f3619c8a..HEAD` must be 1.
3. Sign the commit (`git commit --amend --no-edit -S`, key C639016166787AC6). Check the tree hash again; it must still be `2875bb75a1282568a1adaedbe63baedab71cf04f`. Check that the message still equals `PR-50/commit-msg.txt` byte for byte (`git cat-file commit HEAD | sed '1,/^$/d' | cmp - PR-50/commit-msg.txt`; the signature's continuation lines start with a space, so this works on the signed commit too) and has no `Co-authored-by` line.
4. Run the checker on the signed commit: `style-check --kind commit-msg --repo QubesOS/qubes-mgmt-salt` and `style-check --kind shape --git <clone> --base f3619c8a`. On the lane host both gave 0 failures and 0 warnings (`PR-50/style-commit-msg.txt`, `PR-50/style-shape.txt`).
5. `git push --force-with-lease=fix/unique-disp-mgmt-qube:81774bc788505c8347a6a9b626f45010e80535fe <fork> HEAD:fix/unique-disp-mgmt-qube`. It is a force-push because the PR has one commit and no review. Don't add a second commit.
6. Publish `proof-for-publish/QubesOS__qubes-mgmt-salt__50/` as `proofs/QubesOS__qubes-mgmt-salt__50/` (a new folder; the record of the first commit stays at `proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/`). It has no binary files. `style-check --kind issue` on its README: 0 failures, 1 warning (`PR-50/style-proof-readme.txt`; the warning is the `Models used:` line, one sentence by its required form). Put the README's permalink where FACTS.md says `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5b975265dd8b6c08228866fd1c49bdb42ac7dc2e/proofs/QubesOS__qubes-mgmt-salt__50/README.md`.
7. Replace the PR body with the text the prose step writes from `PR-50/FACTS.md`, with the folds from `PR-50/traces.md`. One edit. The title stays "Always create a new management DispVM [sec:mid]" (the commit subject plus the tag). The new body has no `Related to QubesOS/qubes-issues#10243` line: this commit no longer touches that bug.
8. No comment on the PR: nobody asked anything. The held body edits TIGHTEN-POSTS r04 (this PR) and r28 (#11412) stay held; the prose step replaces the first, and the second is the issue's own item.

## If something has changed

- `main` has moved and the PR still merges: push as above, without a rebase. If the commit no longer applies, return the item to this lane.
- A review or a comment by a person has arrived: don't push. Queue their request for this lane.
- Release branches: `release4.3` and `release4.2` are ancestors of `main` (they point at the 4.2.4 and 4.2.3 version commits), so no backport PR is needed.

## Timing

No review and no comment by another person on the PR or the issue, so `not_before` is empty.

## Records

- Decision and plan: `PR-50/DECISION.md`, `PR-50/PLAN.md`; the live finding that added the guard: `PR-50/LIVE-FINDING.md`; tests: `PR-50/TESTS.md`.
- Council: `/srv/lanes/council/RESUBMIT-CODE-mgmt-salt-50/` on aws2, the same files in `COUNCIL/RESUBMIT-CODE-mgmt-salt-50/` on the lab host. Round 1 (plan, blocking point answered); rounds 2 and 3 (patch, clean); round 4 (patch, two blocking points on the guard, answered after the live finding); round 5 (patch, clean); round 6 (shape on tree `2875bb75`, three `ship`); round 7 (patch, the final commit message, clean); round 8 (shape, interrupted after one critique, `ship` from GPT 6.3 Astra; counts as not done); round 9 (shape on the final commit, the rerun of round 8). Each round's answers are in its `RESPONSES.md`.
- Who wrote what and the model line: `PR-50/FACTS.md`, "Trailer lines", and `SUMMARY.md`.
