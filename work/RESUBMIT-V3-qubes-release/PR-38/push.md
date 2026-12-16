# Push instructions for the judge: QubesOS/qubes-qubes-release#38, revision of 16 Dec 2026

Security grounds, the same as the PR's and QubesOS/qubes-issues#11404's. Attacker: a compromised UpdateVM, which can't sign anything but chooses which files dom0 receives as updates. Boundary: UpdateVM to dom0; on R4.3, dom0 accepts an update package signed by any key in its RPM database, and dnf installs from the local update repository against the same keys. Precondition: a default install from the R4.3.2 ISO with nothing opted in, which trusts the devel host key `1cbe626c` and the R4.3 community templates key `b8d0b898`; the UpdateVM can only send packages Qubes OS already signed with them. Shown on Qubes OS 4.3.2 (16 Dec): dom0 accepted a devel build of `qubes-rpm-oxide` sent by the UpdateVM and offered it as an upgrade (not installed); with this change, dom0 refused the same build once the cleanup ran.

## What is pushed

One commit that replaces the PR's only commit, `b15804d8c85a8284884bb9496abf098b635af454`.

| | |
|---|---|
| Bundle | `PR-38/qubes-qubes-release-38.bundle`, ref `refs/heads/fix/remove-extra-rpm-keys`, sha256 `045257694e8625888b84c937aef2731d7c461d54d892bd202beeb7abc4573655`, requires `f5da609b469d22952eab4931efb99d4bd8ed01a2` |
| Commit (unsigned) | `82e72a9d52d1a1c5ffa53a408cdb663ffe5e2a0e` |
| Tree, as reviewed in the shape round | `f125f30369e0e294111d8100699cbc6c733e71b2` |
| Parent | `f5da609b469d22952eab4931efb99d4bd8ed01a2` (`main` at 02:57 UTC on 16 Dec 2026; also the parent of the PR head) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against `main` | 1 file, 13 insertions, 3 deletions (the PR head: 1 file, 14 insertions, 6 deletions) |
| Same commit as a patch | `PR-38/0001-Remove-unused-signing-keys-from-rpmdb.patch`, the file the shape round read |
| Written by | Claude Opus 5.5 (writer gate pick while Fable 5.2 access is constrained), lane RESUBMIT-V3-qubes-release |

## Steps

1. Re-read the PR. Expected: open, head still `b15804d`, no review, no review comment, no comment, `main` still at `f5da609`. That was the state in the GitHub snapshot of 03:03 UTC on 16 Dec and on `git ls-remote` at 03:33 UTC, where the fork branch `faycalbaklouti/qubes-qubes-release` `fix/remove-extra-rpm-keys` was also at `b15804d`. If somebody has written since, stop: what they asked for comes first, and it goes back to this lane.
2. In a clone of the fork `faycalbaklouti/qubes-qubes-release`: `git fetch <bundle> fix/remove-extra-rpm-keys` and check out `FETCH_HEAD`. Compare `git rev-parse 'HEAD^{tree}'` with the tree above and `git log -1 --format='%an <%ae> | %cn <%ce>'` with the identity above.
3. Sign the commit with C639016166787AC6 (`git commit --amend --no-edit -S`). Check the tree hash again; it must not change. Check that `git log -1 --format=%B` equals `PR-38/commit-message.txt` (plus the final newline `git log` prints) and has no `Co-authored-by` or other trailer.
4. `git push --force-with-lease=fix/remove-extra-rpm-keys:b15804d8c85a8284884bb9496abf098b635af454 <fork> HEAD:fix/remove-extra-rpm-keys`. It is a force-push because the PR has one commit and no review. Don't add a second commit.
5. Publish `proof-for-publish/QubesOS__qubes-qubes-release__38/` as `proofs/QubesOS__qubes-qubes-release__38/` and put its permalink where the body says `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/45b0c37a4fa867beea4a9e355f904904aec20da3/proofs/QubesOS__qubes-qubes-release__38/README.md`. Its README links the 12 December record `proofs/QubesOS__qubes-release-anaconda__extra-rpm-keys/README.md` by commit permalink. `style-check --kind issue` on the README: 0 failures and 1 warning (`PR-38/style-proof-readme.txt`), the model line as one long sentence, which is its required form.
6. Set the title from `PR-38/title.txt`: the commit subject plus the tag, `Remove unused signing keys from rpmdb [sec:mid]`. Replace the body with `PR-38/body.md`. One edit.
7. No comment on the PR: nobody asked anything.
8. After the push, check `policy/qubesos/code-signing` and the GitLab pipeline on the new head.

## If something has changed

- `main` has moved and the commit still applies: push as above, without a rebase. If it no longer applies, return the item to this lane; don't resolve a conflict in a judge session.
- A review or a comment by a person has arrived: don't push. Queue their request for this lane.
- `release4.3`: no PR unless a maintainer asks. The commit cherry-picks there with the same diff (tested as `0a1ceca`, tree `5d4c4374`, which is the build of the live run).
- QubesOS/qubes-anaconda#42 (the installer half) has its own item; either can go first, they touch different repositories.

## Notes for the texts

- The commit ends with the bare reference `QubesOS/qubes-issues#11404`, and the body with `Related to QubesOS/qubes-issues#11404`: the issue needs this PR and QubesOS/qubes-anaconda#42.
- The pending body edit of QubesOS/qubes-issues#11404 (item `RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11404`) states the same grounds and names this PR as the fix for existing installs.
- The tag stays `[sec:mid]`, the same as the issue, which maintainers labelled `security`.

## Records

- Decision and plan: `PR-38/DECISION.md`, `PR-38/PLAN.md`.
- Council: round 1 (plan) and round 2 (patch) in `COUNCIL/RESUBMIT-V3-qubes-release-PR-38/`, both clean, critic GPT 6.3 Astra; shape round in `COUNCIL/RESUBMIT-V3-qubes-release-PR-38-shape/round-1/`, clean, `ship`, with `TREE.txt` for tree `f125f303`; prose round in `COUNCIL/RESUBMIT-V3-qubes-release-PR-38-prose/round-1/`. Every round has its `RESPONSES.md`.
- Checker output: `PR-38/style-shape.txt` and `PR-38/style-commit-msg.txt` (0 failures, 0 warnings each), `PR-38/style-body.txt` (0 failures, 0 warnings).
- Live run: `PR-38/live-e2e-20261216.log` (the published copy in the proof folder uses neutral work-folder names).
