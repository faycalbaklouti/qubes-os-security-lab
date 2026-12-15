# Push instructions for the judge: QubesOS/qubes-core-agent-linux#712, revision of 15 Dec 2026

Security grounds, as on the PR since the judge edit of 14 Dec: whoever controls one of the template's update mirrors
can get a package of their choice installed as root in a community Arch template, and with it in every qube based on
it, because pacman trusts a master key whose secret part is in the public template package. A qube based on the
template can also read that secret key from the root volume. Precondition: a community Arch template built since
qubes-builder-archlinux f077e5e (January 2021), its clones or standalones; community templates are opt-in. Shown on
Qubes OS 4.3.2 with the published template 202608190001: a repository signed with that key was installed before the
upgrade and refused after it. The tag stays `[sec:high]`.

## What is pushed

One commit that replaces the PR's only commit, `ba4c3a6ed88c3fb2728e885ad72536b93f34971c`.

| | |
|---|---|
| Bundle | `PR-712/qubes-core-agent-linux-712-rev.bundle`, ref `refs/heads/fix/arch-pacman-keyring-remediation`, sha256 `394b6d654bca64030331351db8ef5fc6c1177c5d3d5739e8bd359dc25a2005ba` |
| Commit (unsigned) | `d2ff8498ad7b4d9099a693cff0e2caf6f9d463ab` |
| Tree, as reviewed in the shape round | `a65edfa3e1f2797cc69a39ff010731d0e4d99625` |
| Parent | `573c5c057134b6966c2d507e671d7f55dfbd5e1b` (`main`) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against `main` | 1 file, 27 insertions (the PR head has 4 files, 740 insertions, 1 deletion) |
| Written by | Claude Fable 5.2 (ca6cb7d9) and Claude Opus 5.5 (the round-3 and round-4 changes); see DECISION.md |

## Steps

1. Re-read the PR. Expected: open, head still `ba4c3a6e`, no review and no comment by a person (hourly snapshot of
   11:00 UTC on 15 Dec: only the Codecov bot). If a person has written since, stop and return the item to this lane.
2. In a clone of the fork: `git fetch <bundle> fix/arch-pacman-keyring-remediation`, check out `FETCH_HEAD`, compare the
   tree with the hash above and the author and committer with the identity above.
3. Sign with C639016166787AC6 (`git commit --amend --no-edit -S`). The tree must not change. `git log -1 --format=%B`
   must equal `PR-712/commit-msg.txt`, with no `Co-authored-by` line.
4. `git push --force-with-lease=fix/arch-pacman-keyring-remediation:ba4c3a6ed88c3fb2728e885ad72536b93f34971c <fork> HEAD:fix/arch-pacman-keyring-remediation`.
5. Publish `proof-for-publish/QubesOS__qubes-core-agent-linux__712-arch-keyring/` as
   `proofs/QubesOS__qubes-core-agent-linux__712-arch-keyring/` and put its permalink where FACTS.md says `<PROOF>`.
   `style-check --kind issue` on its README: 0 failures (output in SUMMARY.md).
6. Title: `archlinux: stop trusting the published pacman master key [sec:high]`. Have the prose step write the body
   again from `PR-712/FACTS.md` (grounds first, D4.1), run D6 and `style-check --kind pr-body`, and edit the body once.
7. No comment on the PR. After the push, check `policy/qubesos/code-signing` and the GitLab pipeline.

## Records

- Plan, decision, facts: `PR-712/PLAN.md`, `PR-712/DECISION.md`, `PR-712/FACTS.md`.
- Council `RCALW2B-712`, rounds 1-6 (aws:/srv/qubes-lab/runs/completion-20261212/COUNCIL/RCALW2B-712/): every
  round's SUMMARY.md and RESPONSES.md; the shape round's TREE.txt holds the tree hash above.
- Tests: `ci-logs/main-573c5c05.txt`, `ci-logs/pr712-d2ff8498.txt`. Live runs and container cases: the proof folder.
- Companion for new images: QubesOS/qubes-builder-archlinux#83 (ours, open).
