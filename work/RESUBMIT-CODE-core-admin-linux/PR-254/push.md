# Push instructions for QubesOS/qubes-core-admin-linux#254

Written 15 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-CODE-core-admin-linux; the writer gate fell back from Fable 5.2
and 5.1 on provider errors). For the judge; the lane has no credentials and pushed nothing.

## What goes out

One commit that replaces the PR's only commit, on the same base. The design marmarek asked for stays; rpmcanon now
also checks packages against the run's keys (it used all of dom0's keys before), the keys are imported from the
locked file, one test now fails without the helper, three comments and the commit message are new.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin-linux/pull/254 |
| Head branch | `fix/receive-updates-one-transfer` in `faycalbaklouti/qubes-core-admin-linux` |
| Head on GitHub now | 07d3c73234f7e70b7cbc6a78e290b8e8e2b0a509 (GitHub snapshot of 15 Dec 13:08 UTC; last update 14 Dec 23:27, the openQA summary) |
| Bundle | `qubes-core-admin-linux-254-rpmcanon.bundle`, sha256 1913c93351952ff50b5fef17f65642d9ae9729a3fb746d805e494b244e568e7e |
| Ref in the bundle | `refs/heads/rcal/254` = c902ed3499f2a8b3b43297aaa6009c48347feccd (unsigned); prerequisite f2120f69f8fa |
| Parent | f2120f69f8fa906698d994c68880c48a2ee87ddd, the PR's base. main is 2532b67, which touches only vmupdate/*.py; the commit merges into it without conflict (tree 8419b567) and CI passes on the merge |
| Tree that the shape review judges | fe2f62f391806d25e3fa3bd2e9dc93df0a5b7f48 |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>; no Co-authored-by trailer |
| New title | `dom0-update: verify packages only with enabled repos' keys [sec:mid]` (the commit subject plus the tag) |

## Steps

1. Read the PR again (body, comments, reviews, head). If a person has reviewed or commented since 14 Dec 06:41 UTC
   (our last comment), stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-core-admin-linux` that has upstream `main`:

   ```
   git bundle verify qubes-core-admin-linux-254-rpmcanon.bundle
   git fetch qubes-core-admin-linux-254-rpmcanon.bundle refs/heads/rcal/254
   git checkout -B fix/receive-updates-one-transfer FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print fe2f62f391806d25e3fa3bd2e9dc93df0a5b7f48
   git log -1 --format='%an <%ae>%n%cn <%ce>%n%B'
   ```

3. Sign the commit without changing it (`git commit --amend --no-edit -S'C639016166787AC6'`, author date kept), then
   check the tree again: it must still be fe2f62f391806d25e3fa3bd2e9dc93df0a5b7f48.
4. Push once:

   ```
   git push --force-with-lease=fix/receive-updates-one-transfer:07d3c73234f7e70b7cbc6a78e290b8e8e2b0a509 \
       origin HEAD:fix/receive-updates-one-transfer
   ```

5. Publish `proof-for-publish/QubesOS__qubes-core-admin-linux__254-keyring-rpmcanon/` from the lane dir as
   `proofs/QubesOS__qubes-core-admin-linux__254-keyring-rpmcanon/` and put its README permalink where `FACTS.md`
   says PROOF_URL. The folder is scrubbed of lab host names; its only IP address is dnf's own output for the public
   mirror mirrors.edge.kernel.org.
6. Set the title, and replace the body with the text the prose step writes from `FACTS.md` (written again from the
   fact list, not edited on top of the old body). No reply is owed to anyone.

## Other queue items on this PR

- `R1-254-keyring-revision-v2`: done (pushed 07d3c73 on 14 Dec). `R1-254-keyring-revision`: held, never push.
- `TIGHTEN-POSTS-20261214-r05` (body edit) and `-r23` (edit of comment 7690041101): held as superseded; r23's own
  note says to drop it once a revision replaces 07d3c732. Neither applies after this push.

## Checks already done on this commit

- `style-check --kind commit-msg --repo QubesOS/qubes-core-admin-linux`: 0 failures, 5 warnings, all S11 on dnf
  option names (`--dump-repo-config`, `--releasever`, `--allowerasing`), not dashes.
- `style-check --kind shape --base f2120f6`: 0 failures; WARN size 94 non-test lines (marmarek's three-part design:
  the helper 50, the receiver 28+/4-, qubes-dom0-update 12, the spec 3).
- CI jobs in the GitLab CI image: black, pylint 10.00/10, mypy clean; `run-tests.sh` 59 passed on the commit and on
  its merge with main 2532b67 (main 45); the new tests fail on the base (14 of 14).
- Lab run on the built package (stock, main, PR head, this commit, main again): the proof folder's README.
- Council: see `council_record` in the queue item; the last round is a shape round on this tree.
