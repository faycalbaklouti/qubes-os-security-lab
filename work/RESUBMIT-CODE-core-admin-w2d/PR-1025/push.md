# QubesOS/qubes-core-admin#1025: push

One commit replaces the PR's two. Force-push once, with a lease on the head that was read.

| | |
|---|---|
| PR branch | `fix/created-by-removed-qube` on `faycalbaklouti/qubes-core-admin` |
| Head on the PR now | `bc55cf91dba9c4b28ac34f69a7c41f9a56e27db7` (2 commits on `d6f47cb4`) |
| New commit | `0d9fbc20c210b57359aa05e9193cc815bc16ff1b` on `main` `a9419362d5b9acfb72f855c8037f8d7323180505` |
| Tree to push | `5faa45102323a06f4dcb519afae1453f47b8c6f8` (the tree of the shape round, council round 4) |
| Author and committer | `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned, no `Co-authored-by` |
| Bundle | `qubes-core-admin-1025-revision.bundle` (needs `a9419362` from upstream) |

    git fetch <bundle> fix/created-by-removed-qube
    git rev-parse FETCH_HEAD            # 0d9fbc20c210b57359aa05e9193cc815bc16ff1b
    git rev-parse FETCH_HEAD^{tree}     # 5faa45102323a06f4dcb519afae1453f47b8c6f8
    git log --format='%an <%ae>%n%B' -1 FETCH_HEAD

Sign the commit with `C639016166787AC6` (`git commit --amend -S --no-edit`); the tree must stay `5faa4510`. Then:

    git push --force-with-lease=fix/created-by-removed-qube:bc55cf91dba9c4b28ac34f69a7c41f9a56e27db7 \
        <fork> HEAD:fix/created-by-removed-qube

If `main` has moved, don't rebase: a rebase changes the tree, and the shape review is for this tree. The commit
merges with `main` as long as nobody touches the two handlers. Check with `git merge-tree`.

Before the push, read the PR again. If a person has reviewed or commented since 14 Dec 19:13 UTC, their word comes
first.

## With the push

1. Title: "Tolerate created-by-* tags naming removed qubes [bug:mid]" (the commit subject and the tag the PR has
   now). The part ", don't copy them to disposables" goes with the dropped commit.
2. Body: written again from `FACTS.md` by the prose step; folds from `traces.md` in the proof folder.
3. Publish the proof folder `proof-for-publish/QubesOS__qubes-core-admin__created-by-removed-qube/` (it replaces
   the folder of the same name in the tracker) and use its permalink as `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/36a8911223cec98769b63613604ef0ef2423cc33/proofs/QubesOS__qubes-core-admin__created-by-removed-qube/README.md`.
4. Three of our issue comments describe the dropped commit and need an edit in place. Nobody has quoted them:
   - QubesOS/qubes-issues#8618, issuecomment-7659162081
   - QubesOS/qubes-issues#9963, issuecomment-7659161866
   - QubesOS/qubes-issues#9256, issuecomment-7659162269

## Checks the judge repeats

    style-check --kind shape --repo QubesOS/qubes-core-admin --git <checkout> --base origin/main
    style-check --kind commit-msg --repo QubesOS/qubes-core-admin <commit message>

Results of 14 Dec are in `style-check.txt`: no FAIL. One WARN on the commit message, `S11` on
`qvm-backup-restore --paranoid-mode`: the two hyphens belong to the option name.
