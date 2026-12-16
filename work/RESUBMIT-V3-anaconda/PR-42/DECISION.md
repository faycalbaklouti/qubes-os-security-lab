# QubesOS/qubes-anaconda#42: decision

**Rewrite, using the revision of 14 Dec unchanged** (commit f779c62d15d153ba98283b482c27aa765aae0755, tree 28bbc58b49364b4fd348c574f41aa2049194369d). Queue kind `pr-revision`: the branch changes from the PR head a068a9a to that commit.

Written by Claude Opus 5.5 on 16 Dec 2026 after reading the PR, the code it touches and the earlier rework (`RESUBMIT-CODE-anaconda/PR-42/DECISION.md`, whose reasons I checked and keep).

## State read (16 Dec, 01:55 UTC)

Open, base `main` 388f85b, head a068a9a, one commit. No review, no review comment, no comment. QubesOS/qubes-issues#11404 has no comment. Nobody asked for a change.

## Why the PR's code doesn't stay

- **Owner.** `ImportRPMKeysTask` in Anaconda imports the keys listed under `[Payload] default_rpm_gpg_keys` of the Qubes OS profile (`qubesos.conf`) and already replaces `$releasever` with `VERSION_ID` of the installed system. The PR keeps the post-script `50-qubes.ks` as a second importer, with its own key list, its own `VERSION_ID` lookup and a loop in shell (C3.7: two places doing one job).
- The PR's commit carries a `Co-authored-by` trailer for a tool (C5.3) and a `50-qubes.ks:` subject prefix, which the repository's commits since December 2024 don't use (guide, section 5).
- It says `Fixes QubesOS/qubes-issues#11404`, but existing installs keep the two keys until QubesOS/qubes-qubes-release#38, so the issue shouldn't close on this merge.

## Why the 14 Dec revision is what I would write

- It lists the three keys that dom0's repository files name in the profile (`RPM-GPG-KEY-fedora-41-primary`, `RPM-GPG-KEY-qubes-$releasever-primary`, `RPM-GPG-KEY-qubes-$releasever-unstable`) and deletes the post-script with its `Source8:` line and `%{SOURCE8}` argument. One importer, one list, no new code.
- `$releasever` is needed with the deletion: `main` builds the devel installer, and without the glob a devel install would otherwise get the R4.3 key instead of the devel host key.
- Maintainer precedent: marmarek keeps the key paths in `qubesos.conf` (7960cc5) and replaced a post-script by Anaconda's own mechanism, deleting the script (9dc9cf4).
- I looked for a smaller change. Narrowing the glob in the post-script keeps two importers. Removing the two key files from qubes-release alone keeps the glob, and the next key file there would be trusted again, which is how QubesOS/qubes-issues#8632 came back.

| | `git diff --shortstat` against `main` 388f85b |
|---|---|
| PR head a068a9a (before) | 1 file changed, 8 insertions(+), 1 deletion(-) |
| Revision, tree 28bbc58b (after) | 3 files changed, 3 insertions(+), 8 deletions(-) |

No maintainer commented on size, so the growth rule (C6.4) doesn't apply; the revision adds fewer lines anyway (3 against 8).

## Commits and tests (15 Dec standard)

- One commit, no test in it. This repository has no test suite; CI only builds the RPM (guide, section 3), and none of upstream Anaconda's unit tests covers the Qubes profile or the post-scripts. So there is no test commit to split off.
- The commit builds on its own: CI's own builder job ran on this exact tree on 14 Dec, exit 0 and 15 RPMs (`proofs/QubesOS__qubes-anaconda__42/build/builder-job.log`). The tree is unchanged since, so no new run.
- The end-to-end proof holds for this tree (three installs, the container test of Anaconda's key import with three arms, the first boot). Not redone.

## What I don't change

- The commit message (checked again: 0 failures, 0 warnings).
- The branch name `fix/50-qubes-ks-import-keys`, although it names the deleted post-script: it is only the fork's branch name.
- The tracker note on qubes-release shipping no devel unstable key (`RESUBMIT-CODE-anaconda/tracker-notes/qubes-release-devel-unstable-key.md`) stays a tracker note.

## Re-read on 16 Dec, 02:40 UTC (second attempt of this lane)

- Unchanged: PR head a068a9a, `main` 388f85b (`git ls-remote`), no review, review comment or comment (snapshot of 01:58:57Z; PR last updated 12 Dec).
- New: QubesOS/qubes-core-admin-linux#254, our PR, was merged into `main` by marmarek on 15 Dec at 18:51 UTC (merge 3cddca7, commit 07d3c73). With it, `qubes-receive-updates` checks a received package only against the keys of the repositories enabled for that run. core-admin-linux `main` is 4.4.1, the devel line; its `release4.3` is still 4.3.26 without #254. qubes-builderv2's `qubes-os-r4.3.yml` builds both components from `release4.3`, and `qubes-os-main.yml` from `main`.
- What that changes here: on the devel line the two extra keys no longer decide what dom0 accepts from the UpdateVM. The code decision stays. The post-script is still a second importer that puts every key file into the RPM database of a new install, next to Anaconda's own import. R4.3 installs, built from `release4.3`, are still affected, and this commit cherry-picks there unchanged (checked today: `git cherry-pick --no-commit f779c62` on `release4.3` e2a5faf, exit 0, the same 3 files, 3 insertions and 8 deletions).
- FACTS.md now says where the change matters (devel: hardening; R4.3: the shown case, through the cherry-pick). The description is written again from it (D2.9), not patched.
- Title suffix: stays `[sec:mid]`, the tag QubesOS/qubes-issues#11404 carries (maintainers' `security` label, `P: default`; an issue and its fix PRs share the tag). With #254 on `main`, the judge may lower the priority; the issue's tag would then change with it. The queue item says so.

## Proof page

The published README lists the models in the older one-line form, and its text entry predates the new PR description. This lane adds the steps of 16 Dec (shape round, description, cut and reader check) as a per-step list. The folder is otherwise byte-identical to the published one, in `proof-for-publish/QubesOS__qubes-anaconda__42/`.
