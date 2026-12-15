# Push plan: QubesOS/qubes-core-admin#1011, fork branch `fix/refuse-running-duplicate-ip`

One commit replaces the PR's only commit (a64b06fa, 1093 added and 31 deleted lines in three files) with a
smaller one (47 added lines in two files). It is unsigned; author and committer are
`faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. The PR title changes with the commit
subject (step 7).

| | commit | tree |
|---|---|---|
| parent: upstream `main` | `a9419362d5b9acfb72f855c8037f8d7323180505` | `34616caaf50120896f5007a10897cebe09fd6af0` |
| `Refuse to start a qube with an IP in use on its netvm` | `39d534652dfdd28f9a80beea9554770571037a8c` | `0b14d66f31a8bc8c00b91d2e36c9c2d473f75d4a` |

The tree `0b14d66f` is the tree of the shape round (council RESUBMIT-w2a-PR1011, round 4, `TREE.txt`).

Files in this directory:

| file | sha256 |
|---|---|
| `qubes-core-admin-1011-revision.bundle` (ref `refs/heads/w2a-1011`, needs `a9419362`) | `f0e6268eaa1f8395d13a605308b9c63eab986252c1dbe00cbf958e28d9ef09a2` |
| `0001-Refuse-to-start-a-qube-with-an-IP-in-use-on-its-netv.patch` | `5ac2fc174a06b4b3336b5779d892e5bb43cfd4127ecc41e5e12a26aad3090120` |
| `commit-msg.txt` | the commit message, as checked with `style-check --kind commit-msg` |

`git am` of the patch onto `a9419362` gives the same tree as the bundle (checked).

Steps:

1. Read #1011 and QubesOS/qubes-issues#11365 again. On the PR, a comment or review by a person since 14 Dec
   19:46 UTC, or a head other than `a64b06faa969526518283c7f308504b3cb766ddb`, stops the push until it is read.
   On the issue, the last comment I read is marmarek's of 11 Dec 13:04 UTC. A later comment there is read first:
   it can change what the maintainers want.
2. `git fetch <bundle> w2a-1011:judge-1011`, then check `git rev-parse judge-1011` = `39d53465...`,
   `git rev-parse judge-1011^{tree}` = `0b14d66f...` and `git rev-parse judge-1011~1` = `a9419362...`.
3. If upstream `main` moved since `a9419362`, run
   `git log a9419362..origin/main -- qubes/vm/mix/net.py qubes/tests/vm/mix/net.py qubes/vm/qubesvm.py`.
   Empty: rebase onto the new main; the commit's diff must stay the same 47 lines
   (`git range-diff a9419362..judge-1011 origin/main..HEAD`). Not empty: hold the item; the lane rebases and
   tests again, because the check depends on how `start()` fires `domain-pre-start`.
4. Sign the commit without changing its tree (`git commit --amend --no-edit -n -S`), then check
   `git rev-parse HEAD^{tree}` against the table.
5. `git push --force-with-lease=fix/refuse-running-duplicate-ip:a64b06faa969526518283c7f308504b3cb766ddb <fork remote> HEAD:fix/refuse-running-duplicate-ip`
6. Publish `proof-for-publish/QubesOS__qubes-core-admin__1011-revision/` as
   `proofs/QubesOS__qubes-core-admin__1011-revision/` and put the permalink of its `README.md` where FACTS.md
   says `<PROOF_URL>`.
7. Set the PR title to `Refuse to start a qube with an IP in use on its netvm [bug:low]`. Have the PR
   description written again from FACTS.md (text 1) by the prose step, with the folds from the proof folder's
   `traces.md`, check it (`style-check --kind pr-body` with the title, D6), and replace the body in one in-place
   edit.
8. Have the comment for QubesOS/qubes-issues#11365 written from FACTS.md (text 2), with its own council round
   and `style-check --kind reply`, and post it as one comment on the issue after the push. It corrects what we
   wrote there on 11 Dec at 12:57 UTC about `netvm` and `ip` changes. Nothing is posted on the PR.
