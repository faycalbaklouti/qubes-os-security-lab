# Push instructions for the judge: QubesOS/qubes-qubes-release#38, revision of 15 Dec 2026

Security grounds, the same as the PR's. Attacker: a compromised UpdateVM (`sys-firewall` by default), which the Qubes threat model treats as untrusted; it controls which signed package files it hands to dom0 during a dom0 update and can't sign anything. Boundary: from the UpdateVM into the package set of dom0, whose check of received updates accepts any key in its RPM database. Precondition: an install from an R4.3 ISO, which puts the R4.3 community templates key into that database, and since R4.3.2 also the devel host key; and a compromised UpdateVM during a dom0 update. Shown on 15 Dec in a nested Qubes OS 4.3.2 dom0: with stock qubes-release 4.3-6 dom0 accepted a devel build that the UpdateVM sent; after the revision's own 5-minute timer ran, dom0 refused it and still accepted the R4.3 build and a Fedora 41 package.

## What is pushed

One commit that replaces the PR's only commit, `b15804d8c85a8284884bb9496abf098b635af454`.

| | |
|---|---|
| Bundle | `PR-38/qubes-qubes-release-38-rev.bundle`, ref `refs/heads/fix/remove-extra-rpm-keys`, full history, sha256 `883f190995952207a839327fece441ce48bca36d7a06f392b6dc92d449398446` |
| Commit (unsigned) | `e00a3b0c8e892ed4aee1b18be960d4ed9300bd62` |
| Tree, as reviewed in the shape round | `e31c9ca1f3ac2f6f323b33a405bd5efabaa6f0f8` |
| Parent | `f5da609b469d22952eab4931efb99d4bd8ed01a2` (`main`, read at 11:35 and 14:56 UTC on 15 Dec 2026) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against `main` | `1 file changed, 14 insertions(+), 3 deletions(-)`; the PR head has `14 insertions(+), 6 deletions(-)` |
| Same commit as a patch | `PR-38/0001-Remove-devel-and-community-templates-keys-from-rpmdb.patch` |
| Written by | Claude Opus 5.5, lane RESUBMIT-CODE-qubes-release (writer gate pick while Fable 5.2 access is constrained) |

The fork branch is `faycalbaklouti/qubes-qubes-release`, `fix/remove-extra-rpm-keys`, at `b15804d` when read at 14:58 UTC on 15 Dec.

## Steps

1. Re-read the PR. Expected: open, head still `b15804d`, no review, no review comment, no comment, `main` still at `f5da609`. If somebody has written since, stop: what they asked for comes first, and it goes to this lane.
2. In a clone of the fork: `git fetch <bundle> fix/remove-extra-rpm-keys` and check out `FETCH_HEAD`. Compare `git rev-parse 'HEAD^{tree}'` with the tree above and `git log -1 --format='%an <%ae> | %cn <%ce>'` with the identity above.
3. Sign the commit (`git commit --amend --no-edit -S`). Check the tree hash again; it must not change. Check that `git log -1 --format=%B` still equals `PR-38/commit-message.txt` and has no `Co-authored-by` line.
4. `git push --force-with-lease=fix/remove-extra-rpm-keys:b15804d8c85a8284884bb9496abf098b635af454 <fork> HEAD:fix/remove-extra-rpm-keys`. It is a force-push because the PR has one commit and no review. Don't add a second commit.
5. Publish `proof-for-publish/QubesOS__qubes-qubes-release__38/` as `proofs/QubesOS__qubes-qubes-release__38/`. `style-check --kind issue` on its README: 0 failures, 0 warnings. Put the README permalink where FACTS.md says `PROOF_URL`.
6. Set the title to the commit subject plus the tag: `Remove devel and community templates keys from rpmdb [sec:<priority>]`. Replace the body with the text the prose step writes from `PR-38/FACTS.md`, with folds from the proof folder (`live-e2e.log`, `scriptlet-arms.log`, `build/compare-builds.log`). One edit.
7. No comment on the PR: nobody asked anything.
8. After the push, check `policy/qubesos/code-signing` and the GitLab pipeline on the new head.

## If something has changed

- `main` has moved and the PR still merges: push as above, without a rebase.
- A review or a comment by a person has arrived: don't push. Queue their request for this lane.
- The revision of QubesOS/qubes-anaconda#42 is in another repository; either can go first.
- `release4.3`: no PR unless a maintainer asks for one. The commit cherry-picks onto it unchanged (the live run used that build).

## Notes for the texts

- The PR body now on GitHub describes the earlier head: a `%install` filter, `%{dist_version}` key names, an import loop. None of that is in the revision; the new text describes the revision only.
- The kind stays `sec`; the priority is the judge's.

## Records

- Decision and plan: `PR-38/DECISION.md`, `PR-38/PLAN.md`.
- Council: `/srv/lanes/council/RESUBMIT-CODE-qubes-release-pr38/` on aws2, the same files in `COUNCIL/RESUBMIT-CODE-qubes-release-pr38/` on the lab host. Rounds and results: `SUMMARY.md` of this lane.
- Checker output: `PR-38/style-commit-msg.txt`, `PR-38/style-shape.txt`, each 0 failures and 0 warnings.
- Tests and live run: the proof folder.
