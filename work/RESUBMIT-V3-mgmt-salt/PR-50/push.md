# Push instructions for the judge: QubesOS/qubes-mgmt-salt#50 (RESUBMIT-V3, 16 Dec 2026)

Security grounds. Attacker: whoever prepared a backup that the user restores with `qvm-backup-restore --paranoid-mode`, the restore mode for backups the user doesn't trust; they control the names and private volumes of the qubes in it. Boundary: a restored qube named `disp-mgmt-<target>` gets a root shell in another existing qube, the target, which wasn't in the backup, and a copy of the target's rendered Salt pillar, because qubesctl uses any qube with that name as its management DispVM. Precondition: the user restores such a backup in paranoid mode (opt-in) and later runs qubesctl for that target while the restored qube exists. Shown on Qubes OS 4.3.2 on real hardware: with the shipped qubes-mgmt-salt-admin-tools 4.2.4-1 and with `main`, the restored qube wrote a file as root in the target and received its pillar; with this commit qubesctl refused ("VM disp-mgmt-work already exists") and neither happened; with the commit reverted, the same as `main`. The tag stays `[sec:mid]`, the same as QubesOS/qubes-issues#11412.

## What is pushed

One commit that replaces the PR's only commit, `81774bc788505c8347a6a9b626f45010e80535fe`.

| | |
|---|---|
| Bundle | `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-mgmt-salt/PR-50/final/qubes-mgmt-salt-50.bundle`, ref `refs/heads/fix/unique-disp-mgmt-qube`, prerequisite `f3619c8a669cc76961f551fae64ed618b0d6e4bb`, sha256 `83ba6be4e6e21b676dc9abe332b045f0f1b7470a883478604017d309dc365ef2` |
| Commit (unsigned) | `17909d5f6ab3ba0e35cbdd516836e245521a3a1c` |
| Tree, as shape-reviewed | `2875bb75a1282568a1adaedbe63baedab71cf04f` (council `RESUBMIT-V3-mgmt-salt-PR-50-shape`, round 2: `ship`, clean; `round-2/TREE.txt`) |
| Parent | `f3619c8a669cc76961f551fae64ed618b0d6e4bb` (`main`, unchanged at 01:54 UTC on 16 Dec) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against `main` | 1 file, 15 insertions, 12 deletions (PR head: 16 and 12); `PR-50/final/SHORTSTAT.txt` |
| Commit message | `PR-50/commit-msg.txt` (equal to the commit's message byte for byte) |
| Commits | one fix commit; the repository has no unit tests, so there is no test commit |

## Steps

1. Re-read the PR and QubesOS/qubes-issues#11412. Expected: PR open, head still `81774bc7`, no review, no review comment, no issue comment; the issue without a comment. If a person has written since, stop and send the item back to this lane.
2. In a clone of the fork: `git fetch <bundle> fix/unique-disp-mgmt-qube` and check out `FETCH_HEAD`. Check `git rev-parse 'HEAD^{tree}'` against the tree above, `git log -1 --format='%an <%ae> | %cn <%ce>'` against the identity above, and `git rev-list --count f3619c8a..HEAD` is 1.
3. Sign (`git commit --amend --no-edit -S`, key C639016166787AC6). The tree must still be `2875bb75a1282568a1adaedbe63baedab71cf04f`, and `git cat-file commit HEAD | sed '1,/^$/d' | cmp - PR-50/commit-msg.txt` must succeed (the signature's continuation lines start with a space, so this works on the signed commit).
4. Run `style-check --kind commit-msg --repo QubesOS/qubes-mgmt-salt` on the message and `style-check --kind shape --git <clone> --base f3619c8a` on the branch. Here both gave 0 failures and 0 warnings (`PR-50/style-commit-msg.txt`, `PR-50/style-shape.txt`).
5. `git push --force-with-lease=fix/unique-disp-mgmt-qube:81774bc788505c8347a6a9b626f45010e80535fe <fork> HEAD:fix/unique-disp-mgmt-qube`. A force-push, because the PR has one commit and no review.
6. Publish `proof-for-publish/QubesOS__qubes-mgmt-salt__50/` of this lane as `proofs/QubesOS__qubes-mgmt-salt__50/` in the tracker. It is the folder published at `5b975265` with only `README.md` changed (a paragraph on why the name stays, and the model line with this lane's steps); `publish_proof.py` replaces the folder, and every other file is a copy of the published one. Put the new README permalink where `PR-50/body.md` says `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/65b05f3f5ff05a2cb1341284392867d2925fc463/proofs/QubesOS__qubes-mgmt-salt__50/README.md`.
7. Replace the PR body with `PR-50/body.md`, in one edit. The title stays "Always create a new management DispVM [sec:mid]". No comment on the PR: nobody asked for anything.

## If something has changed

- `main` has moved and the PR still merges: push as above, without a rebase. If the commit no longer applies, return the item to this lane.
- A review or a comment by a person has arrived: don't push; send it back to this lane.
