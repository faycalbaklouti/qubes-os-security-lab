# Push instructions for the judge: QubesOS/qubes-dist-upgrade#26, revision of 14 Dec 2026

Security grounds, unchanged in kind from the PR: a qube that runs during stage 5 of the in-place upgrade from R4.2 and keeps a volume group on one of its own volumes gets that volume added to dom0's LVM devices file. dom0's LVM then reads metadata that the qube writes, on every scan and after every reboot. The boundary is qube to dom0. Precondition: one of the two storage setups that QSB-078 names (ephemeral volatile volumes, or a file-backed pool next to an LVM pool); a default install is not affected. Shown in a real upgrade of R4.2.4 with the official qubes-dist-upgrade 4.2.5-1: stage 5 added the volumes of two qubes, the entries survived a reboot, and a volume group named `qubes_dom0` that sys-net then wrote made `qvm-start` and `qvm-create` fail. With the change the devices file holds the LUKS PV only and the same write has no effect. Not shown: a qube imitating or reading another qube's disk, or code execution in dom0.

## What is pushed

One commit that replaces the PR's only commit `8c446065222c5631cac7433d827f72353af6be1b`.

| | |
|---|---|
| Bundle | `PR-26/qubes-dist-upgrade-26.bundle`, ref `refs/heads/lvm-devices-file-r42-filter` |
| Commit (unsigned) | `6974a16389495225e912690578cc2758e5ed46e9` |
| Tree, as reviewed in the shape round | `d307e4e6be6561c3fb69ec0aad12f11683dbfa6b` (council round 4, 15 Dec: `ship` from GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5) |
| Parent | `2e5077735aaba6dd9bdceba331f6406ff14805f5` (qubes-dist-upgrade `main`, "version 4.2.5") |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against main | 1 file, 19 insertions, 2 deletions (the PR head has 23 and 5) |
| Written by | Claude Fable 5.2: the code and the commit message through council round 3. Claude Opus 5.5 applied the round-3 wording changes to the commit message (14 Dec, 23:10 UTC, as Fable's fallback). Lane RESUBMIT-CODE-dist-upgrade. |

## Steps

1. Re-read the PR: state open, head still `8c446065`, `main` still `2e507773`, no review, review comment or comment by anyone but us. At 10:44 UTC on 15 Dec there was none (read without credentials; the PR was last updated at 03:55 UTC on 14 Dec, when we opened it). If somebody has written since, stop: what they asked for comes first, and the item returns to this lane.
2. In a clone of the fork (`faycalbaklouti/qubes-dist-upgrade`): `git fetch <bundle> lvm-devices-file-r42-filter` and check out `FETCH_HEAD`. Check `git rev-parse 'HEAD^{tree}'` against the tree above and `git log -1 --format='%an <%ae> | %cn <%ce>'` against the identity above.
3. Sign the commit with C639016166787AC6 (`git commit --amend --no-edit -S`), then check the tree hash again: it must not change.
4. `git push --force-with-lease=lvm-devices-file-r42-filter:8c446065222c5631cac7433d827f72353af6be1b <fork> HEAD:lvm-devices-file-r42-filter`. Force-push because the PR has a single commit and no review; no second commit.
5. Publish `proof-for-publish/QubesOS__qubes-dist-upgrade__26/` (including the container test of 15 Dec, `logs/container-empty-devices-file.txt`) as `proofs/QubesOS__qubes-dist-upgrade__26/` and put its permalink where FACTS.md says `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/README.md`. The folder that the body links now (`proofs/QubesOS__qubes-dist-upgrade__r43-lvm-devices-file/`) tested the earlier head; leave it in the tracker and don't link it from the new body.
6. Replace the PR body with the text the prose step writes from `PR-26/FACTS.md` and the folds in `PR-26/traces.md`, and set the title to the commit subject plus the tag: "Import LVM devices with the R4.2 default filter [sec:mid]". One edit. The title on the PR now ("Build the LVM devices file only from devices R4.2 used") promises more than the filter does, and the body describes the stage 3 import that the new commit no longer has.
7. No comment on the PR: nobody asked anything. The older body edit `TIGHTEN-POSTS-20261214-r12-QubesOS-qubes-dist-upgrade-26` is held as superseded; never apply it.
8. Check that the GitLab pipeline on the new head passes (it builds the dom0 RPM for R4.2 and R4.3).

## If something has changed

- `main` has moved and the PR still merges: push as above, no rebase.
- `main` has moved and the commit no longer applies, or a maintainer has changed the stage 5 block: return the item to this lane; don't resolve the conflict in a judge session.

## Records

- Decision and plan: `PR-26/DECISION.md`, `PR-26/PLAN.md`.
- Council: `/srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/` on aws2, copy in `COUNCIL/RESUBMIT-CODE-dist-upgrade-PR26/` on the lab host; the rounds and their results are listed in the lane's SUMMARY.md.
- Shape round: `COUNCIL/RESUBMIT-CODE-dist-upgrade-PR26/round-4/` (`TREE`, the three critiques, `SUMMARY.md` with `RESULT: clean`, `RESPONSES.md`).
- Mechanical checks on commit 6974a16, run again on 15 Dec: `PR-26/checks/style-shape.txt` (tree `d307e4e6`, 0 failures, 0 warnings), `PR-26/checks/style-commit-msg.txt` (0 failures, 1 warning: the `--` it reports is the option in `vgimportdevices --all`), `PR-26/checks/shellcheck.txt` (the same 8 findings on `main` and on the branch).
- Tests: `proof-for-publish/QubesOS__qubes-dist-upgrade__26/`.
- Two tracker notes that are not part of this PR: `PR-26/TRACKER-NOTE-stage3-window.md` (the time between stage 3 and stage 5; the PR text asks the maintainer about it) and `PR-26/TRACKER-NOTE-vgs-status.md`.
