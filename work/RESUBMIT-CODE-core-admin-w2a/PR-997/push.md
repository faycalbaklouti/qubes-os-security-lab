# Push plan: QubesOS/qubes-core-admin#997, fork branch `fix/security-hardening`

One commit replaces the PR's only commit (6a5c0d0a, 7 added lines) with a smaller one (4 added lines). It is
unsigned; author and committer are `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. The
PR title stays as it is.

| | commit | tree |
|---|---|---|
| parent: upstream `main` | `a9419362d5b9acfb72f855c8037f8d7323180505` | `34616caaf50120896f5007a10897cebe09fd6af0` |
| `Deny qubes.ConnectUDP by default like qubes.ConnectTCP` | `e3e4525e63e356080076935cefb91430841bc36e` | `0a3e698ab6af4112d8b9b214e3daf44ae83248a9` |

The tree `0a3e698a` is the tree of the shape round (council RESUBMIT-w2a-PR997, round 4, `TREE.txt`).

Files in this directory:

| file | sha256 |
|---|---|
| `qubes-core-admin-997-revision.bundle` (ref `refs/heads/w2a-997`, needs `a9419362`) | `bb08b076ce133df807510b9fe02126d87aed2084ae0a377391556bf3c43066aa` |
| `0001-Deny-qubes.ConnectUDP-by-default-like-qubes.ConnectT.patch` | `3d2b96c646647b874920b941c7b5ca96ba3f88b7aa3cd13df532081cde424bfa` |
| `commit-msg.txt` | the commit message, as checked with `style-check --kind commit-msg` |

`git am` of the patch onto `a9419362` gives the same tree as the bundle (checked).

Steps:

1. Read QubesOS/qubes-core-agent-linux#703 again. It must be open or merged, and still use the service name
   `qubes.ConnectUDP` with a `+PORT` argument. If it was closed without merge, or renamed either, hold this item
   and say so. Read #997 again as well: a comment or review by a person since 15 Dec 10:45 UTC (the last read,
   PR-997/gh-recheck-1215T1045/), or a head other than `6a5c0d0a9a247e40810b5b4cd419fe9123070edd`, stops the
   push until it is read.
2. `git fetch <bundle> w2a-997:judge-997`, then check `git rev-parse judge-997` = `e3e4525e...`,
   `git rev-parse judge-997^{tree}` = `0a3e698a...` and `git rev-parse judge-997~1` = `a9419362...`.
3. Don't rebase: push the commit on `a9419362` as it is, so the pushed tree is the tree of the shape round.
   Upstream `main` has moved since (read on 15 Dec at 10:50 UTC: one commit, fb2b66d8, which changes one line
   in `qubes/tests/integ/misc.py`), and the PR merges with it without a conflict. `style-check --kind shape`
   diffs against the merge base, so it sees only this commit. If
   `git log a9419362..origin/main -- qubes-rpc-policy/90-default.policy` is not empty at push time, hold the
   item; the lane rebases, tests again and runs a new shape round.
4. Sign the commit without changing its tree (`git commit --amend --no-edit -n -S`), then check
   `git rev-parse HEAD^{tree}` against the table.
5. `git push --force-with-lease=fix/security-hardening:6a5c0d0a9a247e40810b5b4cd419fe9123070edd <fork remote> HEAD:fix/security-hardening`
6. Publish `proof-for-publish/QubesOS__qubes-core-admin__997-revision/` as
   `proofs/QubesOS__qubes-core-admin__997-revision/` and put the permalink of its `README.md` where FACTS.md
   says `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/13df56b31d1a276b37c2f84d8f671a3e16030b96/proofs/QubesOS__qubes-core-admin__997-revision/README.md`.
7. Have the PR description written again from FACTS.md by the prose step, with the folds from the proof
   folder's `traces.md`, check it (`style-check --kind pr-body` with the title, D6), and replace the body in one
   in-place edit. No comment is needed: nobody has commented on the PR.
