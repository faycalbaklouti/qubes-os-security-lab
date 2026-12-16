# QubesOS/qubes-anaconda#43: decision

**Rewrite, using the revision of 14 Dec unchanged** (commit 6f2df2239040e6250bb6576ba08f758e73c4dbf4, tree 0b28108a4026929e8a37962504ad5c2707c42f8b). Queue kind `pr-revision`: the commit, the patch file name and its description change, the code hunks don't.

Written by Claude Opus 5.5 on 16 Dec 2026 after reading the PR, both dracut scripts in full and the earlier rework (`RESUBMIT-CODE-anaconda/PR-43/DECISION.md`, whose reasons I checked and keep).

## State read (16 Dec, 01:55 UTC)

Open, base `main` 388f85b, head f5dbb1b, one commit. No review, no review comment, no comment. On QubesOS/qubes-issues#11406 marmarek wrote "Ok, we can disable OEMDRV as an extra hardening" (12 Dec); nothing since asks for a change.

## The code: keep the hunks

- **Owner.** Two rule generators in upstream Anaconda's dracut module: `kickstart-genrules.sh` registers the rule that fetches `/ks.cfg` from `LABEL=OEMDRV` (its `""` case), `driver-updates-genrules.sh` the one that runs `driver-updates` on it (`DD_OEMDRV`). Nothing else in the dracut stage acts on the label; stage 2 only hides such disks.
- The patch deletes each rule in the script that registers it, with the variable and the comment that only served it: 2 insertions and 13 deletions inside the patch, no new code. This is how the queue turns off upstream behaviour (0034, "Do not add resume= to the kernel cmdline"), and it removes both halves, as marmarek agreed for OEMDRV as a whole.
- I looked for a smaller change. Dropping only the `else` branch leaves `DD_OEMDRV` as a variable that is always empty; leaving the loop comment leaves a comment naming a rule that no longer exists.
- The hunks of the revision are byte-identical to the PR head's. The earlier lane typed them again from the stock scripts because our records say a Gemini model wrote the first version; the result is the same two deletions.

## Why the commit still changes

| | PR head f5dbb1b | Revision |
|---|---|---|
| Patch `From:` | `faycalbaklouti@users.noreply.github.com`, which doesn't link to the account | `133955468+faycalbaklouti@users.noreply.github.com`, the commit identity |
| Patch description | says the RPMs go "into the installer overlay and target system", which the runs didn't show; doesn't say the driver rule also runs with `inst.ks=` | one condition per rule, the precondition, the lost disk wait, the issue reference |
| Subject | `dracut:` prefix | no prefix, as the repository's commits since December 2024 (guide, section 5) |
| Outer commit | repeats the description, ends with a tool `Co-authored-by` trailer | "Add 0048-... to the queue." and `Fixes QubesOS/qubes-issues#11406`, as 98e5609 did for patch 0042 |

| | `git diff --shortstat` against `main` 388f85b |
|---|---|
| PR head f5dbb1b (before) | 2 files changed, 71 insertions(+) |
| Revision, tree 0b28108a (after) | 2 files changed, 78 insertions(+) |

The seven added lines are all in the patch description; the code inside the patch is the same. No maintainer commented on size, so C6.4 doesn't apply. The repository guide asks for self-contained patch descriptions, because PR bodies here often defer to them (section 2).

## Commits and tests (15 Dec standard)

- One commit, no test in it. No unit test of upstream Anaconda runs these two scripts (they only generate udev rules), and this repository has no test suite of its own; CI only builds the RPM. So there is no test commit to split off.
- The commit builds on its own: CI's own builder job ran on this exact tree on 14 Dec, exit 0 and 15 RPMs (`proofs/QubesOS__qubes-anaconda__43/build/builder-job.log`). The patch applies to the stock scripts (`patch -p1 --fuzz=0`, checked again today on `main`'s 47-patch tree: see `NOTES.md`).
- The end-to-end proof holds for this tree (15 boots: before, after, and the must-keep-working cases). Not redone.

## What I don't change

- Both commit messages (checked again: 0 failures, 0 warnings).
- The upstream comment in the `cdrom` case that mentions the "5 sec wait for OEMDRV feature": changing upstream comments the fix doesn't need adds lines to carry.
- The sentence in our issue text on #11406 that says the `QUBES_OEM` entry isn't affected stays a tracker note (`RESUBMIT-CODE-anaconda/tracker-notes/oemdrv-records-to-correct.md`): the driver-update half also runs with `inst.ks=`. The new PR description states it correctly.

## Re-read on 16 Dec, 02:40 UTC (second attempt of this lane)

- Unchanged: PR head f5dbb1b, `main` 388f85b (`git ls-remote`), no review, review comment or comment on the PR; on QubesOS/qubes-issues#11406 the last comment is still the one of 13 Dec 12:01 UTC by another person, labels `diagnosed` and `pr submitted` (snapshot of 01:58:57Z).
- Release branch, checked today: `git cherry-pick --no-commit 6f2df22` on `release4.3` e2a5faf conflicts in `anaconda.spec.in` only, because that branch ends at `Patch0045`. The patch file itself applies there unchanged: patches 0001 to 0045 are identical on both branches, and 0046 and 0047 touch only the welcome spoke and the storage platform code. FACTS.md has this as one clause, and the description is written again from it (D2.9).
- Code decision and title suffix `[sec:mid]` unchanged.

## Proof page

The published README lists the models in the older one-line form, and its text entry predates the new PR description. This lane adds the steps of 16 Dec (shape round, description, cut and reader check) as a per-step list. The folder is otherwise byte-identical to the published one, in `proof-for-publish/QubesOS__qubes-anaconda__43/`.
