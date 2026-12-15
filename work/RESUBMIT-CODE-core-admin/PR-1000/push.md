# Push instructions for QubesOS/qubes-core-admin#1000

Written 14 Dec 2026 by Claude Fable 5.2 (lane RESUBMIT-CODE-core-admin). For the judge; the lane has no credentials and pushed nothing.

## What goes out

One commit that replaces the PR's only commit: the handler compares the disposable's rules with a fresh load from disk, one test in the existing class replaces the 210-line test class, and the commit message is new (no prefix, `Fixes` in the form the builder counts, no `Co-authored-by` trailer).

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin/pull/1000 |
| Head branch | `fix/dispvm-persist-firewall` in `faycalbaklouti/qubes-core-admin` |
| Head on GitHub now | 50ef69c4f4054eda0b85b16f1230fd767728b5b7 (read 14 Dec 19:03 UTC) |
| Bundle | `qubes-core-admin-1000.bundle`, sha256 d5a3c630e6fddb135a405d3681688fb5ff5d558273f835c2c36f1006bf242914 |
| Ref in the bundle | `refs/heads/rcca/1000` = 7c22a020d9249bc364e18b9a394d144057af4c23 (unsigned) |
| Parent | 54618967645f712a6cab3f412b29584d8a2a75d1 (upstream `main` when the lane started; `main` is now a9419362, and the commit merges into it without conflict) |
| Tree that the shape review judged | f8a23152675d8f26384a7054a3f8053ad809068f |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| New title | `Save firewall rules cloned from the disposable template [sec:high]` |

The issue QubesOS/qubes-issues#11318 carries `[sec:high]` in its title and the maintainers' label `P: default`. Have the priority judge look at that before the tag is set again; the issue and the PR share one tag.

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has reviewed or commented since 19:03 UTC, stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-core-admin` that has upstream `main`:

   ```
   git bundle verify qubes-core-admin-1000.bundle
   git fetch qubes-core-admin-1000.bundle refs/heads/rcca/1000
   git checkout -B fix/dispvm-persist-firewall FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print f8a23152675d8f26384a7054a3f8053ad809068f
   git log -1 --format='%an <%ae>%n%cn <%ce>%n%B'
   ```

3. Sign the commit without changing it (`git commit --amend --no-edit -S`, key C639016166787AC6, author date kept), then check the tree again: it must still be f8a23152675d8f26384a7054a3f8053ad809068f.
4. Push once:

   ```
   git push --force-with-lease=fix/dispvm-persist-firewall:50ef69c4f4054eda0b85b16f1230fd767728b5b7 origin HEAD:fix/dispvm-persist-firewall
   ```

5. Publish the proof folder `proof-for-publish/QubesOS__qubes-core-admin__1000-r2/` from the lane dir and put the permalink of its README where `FACTS.md` says `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/README.md`. The folder is already sanitized (see its last paragraph); the raw logs are in `PR-1000/live-raw/`.
6. Set the title, and replace the body with the text the prose step writes from `FACTS.md` (written again from the fact list, not edited on top of the old body). No reply is owed to anyone.

## Checks already done on this commit

- `style-check --kind commit-msg --repo QubesOS/qubes-core-admin`: 0 failures, 0 warnings (`style-commit-msg.txt`).
- `style-check --kind shape`: 0 failures, 0 warnings, no warning (`style-shape.txt`).
- `style-check --kind issue` on the proof README: 0 failures; its warnings are about sentences that name the commit, the package and the repository, and about the fixed-form models line.
- Council: the last round, a shape round on this tree, is clean (`COUNCIL/RESUBMIT-CODE-core-admin-1000/`, shape rounds 3 and 4).
- The commit merges into `main` a9419362 without conflict and its test modules pass on the merged tree (`merge-check/`). It is not rebased.
