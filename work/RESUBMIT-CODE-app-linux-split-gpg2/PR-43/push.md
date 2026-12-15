# Push instructions for the judge: QubesOS/qubes-app-linux-split-gpg2#43, revision of 15 Dec 2026

Security grounds, the same as the PR's and the issue's (QubesOS/qubes-issues#11366, `[sec:mid]`). Attacker: a client qube that the qrexec policy allows to call `qubes.Gpg2` on the vault, for example a compromised mail qube. It controls every Assuan command the vault's split-gpg2 server receives. Boundary: the vault user's approval per operation type; split-gpg2 asks before it signs and, separately, before it decrypts. Precondition: an RSA signing key in the vault and `pkdecrypt_autoaccept` set to `yes` or a time window (with the defaults the vault user is asked to approve a "decryption" that yields a signature). Shown on 15 Dec on Qubes OS 4.3.2 with the official `split-gpg2-1.1.16` over real qrexec: `SETKEY <signing subkey>` then `PKDECRYPT` returned a valid signature of an unapproved message, and the vault logged only "command PKDECRYPT automatically allowed". With this revision the same requests get `ERR 67108989 Wrong key usage`.

## What is pushed

One commit that replaces the PR's only commit, `e1983c03b8c3d1dfc2d233dc1d00a394dade4d02`.

| | |
|---|---|
| Bundle | `PR-43/qubes-app-linux-split-gpg2-43-rev.bundle`, ref `refs/heads/fix/enforce-openpgp-key-usage`, sha256 BUNDLE_SHA256 |
| Commit (unsigned) | HEAD_COMMIT |
| Tree, as reviewed in the shape round | TREE_HASH |
| Parent | `c72f19ce425e16f5120322422c52ad1568ffcbb2` (`main`, unchanged since the PR was opened; checked with `git ls-remote` on 15 Dec) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against `main` | DIFF_SHORTSTAT (the PR head has 2 files changed, 403 insertions, 14 deletions) |
| Same commit as a patch | `PR-43/0001-Enforce-key-usage-flags-for-PKSIGN-and-PKDECRYPT.patch` (sha256 PATCH_SHA256) |
| Written by | Claude Opus 5.5 (the writer gate's choice while Claude Fable 5.2 access is constrained), lane RESUBMIT-CODE-app-linux-split-gpg2 |

The fork branch is `faycalbaklouti/qubes-app-linux-split-gpg2`, `fix/enforce-openpgp-key-usage`.

## Steps

1. Re-read the PR and QubesOS/qubes-issues#11366. Expected: open, head still `e1983c03`, no review, no review comment, no comment by a person (only the codecov bot), `main` still at `c72f19ce`. That was the state in the GitHub snapshot of 15 Dec 13:08 UTC and with `git ls-remote` on 15 Dec. If somebody has written since, stop: what they asked for comes first, and it goes to this lane.
2. In a clone of the fork: `git fetch <bundle> fix/enforce-openpgp-key-usage` and check out `FETCH_HEAD`. Compare `git rev-parse 'HEAD^{tree}'` with the tree above and `git log -1 --format='%an <%ae> | %cn <%ce>'` with the identity above.
3. Sign the commit with C639016166787AC6 (`git commit --amend --no-edit -S`). Check the tree hash again; it must not change. Check that `git log -1 --format=%B` equals `PR-43/commit-msg.as-committed.txt` (that is `PR-43/commit-msg.txt` plus the final newline `git log` prints) and has no `Co-authored-by` line.
4. `git push --force-with-lease=fix/enforce-openpgp-key-usage:e1983c03b8c3d1dfc2d233dc1d00a394dade4d02 <fork> HEAD:fix/enforce-openpgp-key-usage`. It is a force-push because the PR has one commit and no review. Don't add a second commit.
5. Publish `proof-for-publish/QubesOS__qubes-app-linux-split-gpg2__43-revision/` as `proofs/QubesOS__qubes-app-linux-split-gpg2__43-revision/`. `style-check --kind issue` on its README: see `PR-43/style-proof-readme.txt`. Put the permalink where FACTS.md says PROOF_URL.
6. Set the title to the commit subject plus the tag: `Enforce key usage flags for PKSIGN and PKDECRYPT [sec:mid]` (the tag is the issue's and the current PR's; the priority is the judge's). Replace the body with the text the prose step writes from `PR-43/FACTS.md`, with the folds from the proof folder. One edit.
7. No comment on the PR: nobody asked anything, so no reply is owed.
8. After the push, check `policy/qubesos/code-signing`, the GitLab pipeline and codecov on the new head.

## If something has changed

- `main` has moved and the PR still merges: push as above, without a rebase.
- A review or a comment by a person has arrived: don't push. Queue their request for this lane.

## Notes for the texts

- The issue text on QubesOS/qubes-issues#11366 describes the old head ("With the PR (`58cda62`), `SETKEY` on the `[S]` subkey returns `ERR 67108989 Wrong key usage <GPG Agent>`"). With the revision SETKEY answers OK and the PKDECRYPT or PKSIGN after it is refused. That needs an issue-edit by the prose lane (`tracker-notes/qubes-issues-11366-text-after-revision.md`); don't post a comment for it.
- The PR body now on GitHub describes the old head (SETKEY and SIGKEY refused, stub keys, RESET clearing two flags). The new text describes the branch as it is now, without a revision history.

## Records

- Decision and plan: `PR-43/DECISION.md`, `PR-43/PLAN.md`.
- Council: `/srv/lanes/council/RESUBMIT-CODE-app-linux-split-gpg2-43/` on aws2, the same files in `COUNCIL/RESUBMIT-CODE-app-linux-split-gpg2-43/` on the lab host. COUNCIL_ROUNDS
- Checker output on the final branch and message: `PR-43/style-shape.txt`, `PR-43/style-commit-msg.txt`.
- Tests and end-to-end runs: the proof folder and `NOTES.md`.
- Who wrote what: `SUMMARY.md` and the Models section of `PR-43/FACTS.md`.
