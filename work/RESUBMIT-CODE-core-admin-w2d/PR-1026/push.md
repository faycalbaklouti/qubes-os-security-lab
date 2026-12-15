# QubesOS/qubes-core-admin#1026: push

Two commits replace the PR's one. Force-push once, with a lease on the head that was read.

| | |
|---|---|
| PR branch | `fix/paranoid-restore-policy` on `faycalbaklouti/qubes-core-admin` |
| Head on the PR now | `08850ae9fd628031bb7f063fcfee0081625cd306` (1 commit on `d6f47cb4`) |
| New commits | `e0c455bb398be2dcefce10898c96d858370e5d21` (policy), then `40d5aff1c14356ac15a8e92f1452461f0cebbae9` (test), on `main` `a9419362d5b9acfb72f855c8037f8d7323180505` |
| Tree to push | `5adf741151a9fb1be858a96f92f698c48936e01a` (the tree of the shape round); the policy commit's own tree is `956c7c5b26a01b8523f1c8c4ad4d2b395da75115` |
| Author and committer | `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned, no `Co-authored-by` |
| Bundle | `qubes-core-admin-1026-revision.bundle` (needs `a9419362` from upstream) |

    git fetch <bundle> fix/paranoid-restore-policy
    git rev-parse FETCH_HEAD            # 40d5aff1c14356ac15a8e92f1452461f0cebbae9
    git rev-parse FETCH_HEAD^{tree}     # 5adf741151a9fb1be858a96f92f698c48936e01a
    git rev-parse FETCH_HEAD~1^{tree}   # 956c7c5b26a01b8523f1c8c4ad4d2b395da75115
    git log --format='%an <%ae>%n%B' -2 FETCH_HEAD

Sign both commits with `C639016166787AC6`, for example with
`git rebase --exec 'git commit --amend -S --no-edit' a9419362`. Both trees must stay as above. Then:

    git push --force-with-lease=fix/paranoid-restore-policy:08850ae9fd628031bb7f063fcfee0081625cd306 \
        <fork> HEAD:fix/paranoid-restore-policy

If `main` has moved, don't rebase: a rebase changes the tree, and the shape review is for this tree. The commits
merge with `main` as long as nobody touches the same lines of the policy file or the end of
`TC_00_RestoreInDispVM`. Check with `git merge-tree`. On 15 Dec `main` was `fb2b66d8`, and the merge was clean.

Before the push, read the PR and QubesOS/qubes-issues#8481 again. If a person has reviewed or commented since
15 Dec 10:42 UTC, their word comes first.

## With the push

1. Title: "Allow reading default templates in paranoid mode restore [bug:mid]". It is the subject of the policy
   commit with the tag the PR has now. The issue is labelled `P: major`; the priority judge decides whether the
   tag follows that label.
2. Body: written again from `FACTS.md` by the prose step; folds from `traces.md` in the proof folder (57,533
   characters, so the visible text and the trailer lines have about 8,000 characters).
3. Publish the proof folder `proof-for-publish/QubesOS__qubes-core-admin__paranoid-restore-policy/` (it replaces
   the folder of the same name in the tracker) and use its permalink as `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f8afe7f90c7385a446299ef06538b181b363c753/proofs/QubesOS__qubes-core-admin__paranoid-restore-policy/README.md`.
4. Our comment on QubesOS/qubes-issues#8481 (issuecomment-7659648635) lists the rules of the first version. It
   needs an edit in place. Nobody has answered or quoted it.
5. QubesOS/qubes-core-admin#1033, whose body mentions this PR's disposable rule, was closed on 14 Dec at
   19:28 UTC. Its body needs no edit. (Step changed on 15 Dec by Claude Opus 5.5.)
6. `tracker-note-paranoid-restore-gaps.md` goes into the tracker. Nothing of it is sent.

## Checks the judge repeats

    style-check --kind shape --repo QubesOS/qubes-core-admin --git <checkout> --base origin/main
    style-check --kind commit-msg --repo QubesOS/qubes-core-admin <each commit message>

Results of 14 Dec are in `style-check.txt`: no FAIL. One WARN, on the test commit's message: `S11` on
`--ignore-missing`. The two hyphens belong to the option name, so the text stays.
