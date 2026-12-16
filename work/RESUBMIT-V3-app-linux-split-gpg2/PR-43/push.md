# Push instructions for the judge: QubesOS/qubes-app-linux-split-gpg2#43

Security grounds, the same as the PR's and the issue's (QubesOS/qubes-issues#11366, `[sec:mid]`). Attacker: a client qube that the qrexec policy allows to call `qubes.Gpg2` on the vault, for example a compromised mail qube; it controls every Assuan command the vault's split-gpg2 server receives. Boundary: the vault user's approval of each operation; split-gpg2 asks before it signs and, separately, before it decrypts. Precondition: an RSA signing key in the vault and `pkdecrypt_autoaccept` set to `yes` or to a time window (with the default setting the vault user is asked to approve a "decryption" that yields a signature). Shown on 15 Dec on Qubes OS 4.3.2 bare metal with the official `split-gpg2-1.1.16` over real qrexec: `SETKEY <signing subkey>` then `PKDECRYPT` returned a valid RSA signature by the signing subkey with no signing prompt; with a package built from this branch's final tree the request gets `ERR 67108989 Wrong key usage`.

## What is pushed

Three commits that replace the PR's only commit, `e1983c03b8c3d1dfc2d233dc1d00a394dade4d02`.

| | |
|---|---|
| Bundle | `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-app-linux-split-gpg2/PR-43/qubes-app-linux-split-gpg2-43.bundle`, ref `refs/heads/fix/enforce-openpgp-key-usage`, sha256 `72df00d9f78fad450749f6da72dc24a96b5b3b7f31223e7eb362829f035d14fa`, prerequisite `c72f19ce425e16f5120322422c52ad1568ffcbb2` |
| Commit 1 (unsigned) | `af0e9d2670c0278ad7bde31cc065fc341c420a02`, tree `3e6bc24dbb132a42408b6a72d9899a7de330c13b`, `tests: check PKDECRYPT with a restricted encryption subkey` |
| Commit 2 (unsigned) | `2c78db3412df2cd6805ec9b46b853f2dc4070934`, tree `349e0464b5ac3f453ca688b10255e6ea59ff16d2`, `Enforce key usage flags for PKSIGN and PKDECRYPT` |
| Commit 3 (unsigned), head | `506a97aa760e49063000ca6aabe552de54c949ae`, tree `cebb9a7ef9a86da0a785fa02c7d4e98b763c670d`, `tests: check key usage for PKSIGN and PKDECRYPT` |
| Tree, as reviewed in the shape round | `cebb9a7ef9a86da0a785fa02c7d4e98b763c670d` (`COUNCIL/RESUBMIT-V3-app-linux-split-gpg2-PR-43-rewrite/round-1/TREE.txt`, Gemini 4 Neon: ship; the same tree as round 3 of the first item) |
| Base | `main` `c72f19ce425e16f5120322422c52ad1568ffcbb2`, unchanged since the PR was opened (`git ls-remote`, 16 Dec) |
| Author and committer | `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailers |
| Diff against `main` | 3 files changed, 93 insertions(+), 1 deletion(-) (the PR head: 2 files changed, 403 insertions(+), 14 deletions(-)) |
| Same commits as patches | `PR-43/patches/0001-*.patch`, `0002-*.patch`, `0003-*.patch` (also in the proof folder) |
| Commit messages | `PR-43/commit-1.as-committed.txt`, `commit-2.as-committed.txt`, `commit-3.as-committed.txt` (what `git log --format=%B` prints) |
| Written by | Claude Opus 5.5, the writer gate's choice while Claude Fable 5.2 access is constrained. Every changed line was written again in this lane's session of 16 Dec 02:33 UTC, whose transcript is all `claude-opus-5-5`, because the transcript of the earlier author (lane RESUBMIT-CODE-app-linux-split-gpg2) can't be recovered; the files came out byte for byte the same (`PR-43/DECISION.md`) |

The fork branch is `faycalbaklouti/qubes-app-linux-split-gpg2`, `fix/enforce-openpgp-key-usage`.

## Steps

1. Re-read the PR and QubesOS/qubes-issues#11366. Expected: open, head still `e1983c03`, no review, no review comment, no comment by a person (only the codecov bot), `main` still at `c72f19ce`. That was the state in the GitHub snapshot of 15 Dec 23:51 UTC and with `git ls-remote` on 16 Dec. If somebody has written since, stop: what they asked for comes first, and it goes back to an implementation lane.
2. In a clone of the fork: `git fetch <bundle> fix/enforce-openpgp-key-usage` and check out `FETCH_HEAD`. Check `git rev-parse 'HEAD^{tree}'` against the tree above, `git log --format='%T %an <%ae> | %cn <%ce>' c72f19ce..HEAD` against the three trees and the identity above, and that `git log --format=%B c72f19ce..HEAD` has no `Co-authored-by` or `Signed-off-by` line.
3. Sign all three commits with C639016166787AC6 without changing a tree: `git rebase --exec 'git commit --amend --no-edit -S' c72f19ce425e16f5120322422c52ad1568ffcbb2`. Check again that the three trees are `3e6bc24d`, `349e0464` and `cebb9a7e` in that order, and that each message equals its `commit-N.as-committed.txt`.
4. `git push --force-with-lease=fix/enforce-openpgp-key-usage:e1983c03b8c3d1dfc2d233dc1d00a394dade4d02 <fork> HEAD:fix/enforce-openpgp-key-usage`. It is a force-push because the three commits replace the PR's single commit, and the PR has no review.
5. Publish `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-app-linux-split-gpg2/proof-for-publish/QubesOS__qubes-app-linux-split-gpg2__43-revision/` as `proofs/QubesOS__qubes-app-linux-split-gpg2__43-revision/`, and put the permalink of its `README.md` where `body.md` says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/92943ad75c003518a35a496ffb53ff4a47a30490/proofs/QubesOS__qubes-app-linux-split-gpg2__43-revision/README.md. The folder was published once already (tracker `ce42dea51`); since then its `patches/` hold the three commits above and the model line of its README names the code's second writing, so publish it again and use the new permalink. (A folder of the same name in the lane RESUBMIT-CODE-app-linux-split-gpg2 is superseded by this one; don't publish it.)
6. Set the title from `PR-43/title.txt` (`Enforce key usage flags for PKSIGN and PKDECRYPT [sec:mid]`: the fix commit's subject plus the tag, which is the issue's and the current PR's) and replace the body with `PR-43/body.md`. One edit.
7. No comment on the PR: nobody asked anything, so no reply is owed.
8. After the push, check `policy/qubesos/code-signing`, the GitLab pipeline and codecov on the new head.

## If something has changed

- `main` has moved and the PR still merges: push as above, without a rebase (CI tests the merge with the target branch).
- A review or a comment by a person has arrived: don't push. Queue their request for an implementation lane.

## Not part of this item

- The issue text of QubesOS/qubes-issues#11366 still describes the PR's old head ("`SETKEY` on the `[S]` subkey returns `ERR 67108989 Wrong key usage <GPG Agent>`"). With this branch, SETKEY answers OK and the PKDECRYPT or PKSIGN after it is refused. That needs its own issue-edit item after this push (SUMMARY.md, follow-ups).
- Revision `13b6c335` of lane RESUBMIT-CODE-app-linux-split-gpg2 has the same tree in one commit; it was never queued and is superseded by this item.

## Records

- Decision, plan, facts, verification: `PR-43/DECISION.md`, `PR-43/PLAN.md`, `PR-43/FACTS.md`, `PR-43/VERIFICATION.md`.
- Council: `COUNCIL/RESUBMIT-V3-app-linux-split-gpg2-PR-43/round-1` (plan), `round-2` (patch), `round-3` (shape, `TREE.txt`), `COUNCIL/RESUBMIT-V3-app-linux-split-gpg2-PR-43-rewrite/round-1` (shape of the code as written again, `TREE.txt`), and `COUNCIL/RESUBMIT-V3-app-linux-split-gpg2-PR-43-body/round-1` (prose), each with `SUMMARY.md` and `RESPONSES.md`.
- Checker output: `PR-43/style-check.txt`.
- Who wrote what: `SUMMARY.md` and the Models section of the proof README.
