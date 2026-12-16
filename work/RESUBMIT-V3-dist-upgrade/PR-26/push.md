# Push instructions for the judge: QubesOS/qubes-dist-upgrade#26 (16 Dec 2026)

Security grounds (kind and tag unchanged, `[sec:mid]`): a compromised qube that runs during stage 5 of the in-place upgrade from R4.2 to R4.3 (sys-net, sys-firewall, sys-usb, or a qube named with `--keep-running`) and keeps an LVM volume group on its own ephemeral volatile volume or file-pool volume gets that volume added to dom0's LVM devices file. LVM in dom0 then reads the metadata the qube writes there, on every scan and after reboots. The boundary is qube to dom0, the exposure QSB-078 treated as a security issue ("may prevent many management actions on qubes from being performed, including creating, removing, starting, and resizing"). Precondition: one of the two setups QSB-078 names, ephemeral volatile volumes or a non-LVM pool next to the LVM pool; a default install is not affected. Shown in a real upgrade of R4.2.4 to R4.3.2 with the official qubes-dist-upgrade 4.2.5-1: the entries survived a reboot, and a volume group named `qubes_dom0` that sys-net then wrote made starting and creating qubes fail in 3 of 3 attempts. With this commit stage 5 imported only dom0's LUKS PV, and the same write had no effect in 3 of 3 attempts.

## What is pushed

One commit that replaces the PR's only commit `8c446065222c5631cac7433d827f72353af6be1b`.

| | |
|---|---|
| Bundle | `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-dist-upgrade/PR-26/qubes-dist-upgrade-26.bundle`, ref `refs/heads/lvm-devices-file-r42-filter`, thin (prerequisite `main` `2e5077735aab`), sha256 `89b95f27c9a2ce1027b826de1733284b4b3a248bd5dc302b81e5c4ec2dca762d` |
| Commit (unsigned) | `6974a16389495225e912690578cc2758e5ed46e9` |
| Tree, as reviewed in the shape round | `d307e4e6be6561c3fb69ec0aad12f11683dbfa6b` (`COUNCIL/RESUBMIT-V3-dist-upgrade-PR26/round-2/TREE`, `ship` from GPT 6.3 Astra) |
| Parent | `2e5077735aaba6dd9bdceba331f6406ff14805f5` (`main`, "version 4.2.5"; `release4.2` and `release4.3` are the same commit) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers |
| Diff against `main` | 1 file, 19 insertions, 2 deletions (the PR head has 23 and 5) |
| Written by | Claude Fable 5.2: the code and the commit message through its council round 3 (lane RESUBMIT-CODE-dist-upgrade, 14 Dec). Claude Opus 5.5 applied the round-3 wording of the commit message (14 Dec 23:10 UTC, as Fable's fallback). |

The bundle was checked on 16 Dec at 02:59 UTC in a fresh clone of upstream `main`: `git bundle verify` ok, one commit on top of `main`, tree `d307e4e6`, signature status `N`, no trailers, and its `git format-patch` output equals `PR-26/final.diff`.

## Steps

1. Re-read the PR: open, head still `8c446065`, base `main` still `2e507773`, no review, review comment or comment by anyone but us. At 02:59 UTC on 16 Dec the head was `8c446065` (anonymous `git fetch` of `refs/pull/26/head`), and the GitHub snapshot of 01:58 UTC shows no comment and no review. If somebody has written since, stop: what they asked for comes first, and the item returns to this lane.
2. In a clone of the fork (`faycalbaklouti/qubes-dist-upgrade`): `git fetch <bundle> lvm-devices-file-r42-filter`, check out `FETCH_HEAD`, and check `git rev-parse 'HEAD^{tree}'` against the tree above and `git log -1 --format='%an <%ae> | %cn <%ce>'` against the identity above.
3. Sign the commit with C639016166787AC6 (`git commit --amend --no-edit -S`), then check the tree hash again: it must not change.
4. `git push --force-with-lease=lvm-devices-file-r42-filter:8c446065222c5631cac7433d827f72353af6be1b <fork> HEAD:lvm-devices-file-r42-filter`. Force-push, because the PR has a single commit and no review.
5. Publish `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-dist-upgrade/proof-for-publish/QubesOS__qubes-dist-upgrade__26/` over `proofs/QubesOS__qubes-dist-upgrade__26/` and put the permalink of its `README.md` where `body.md` says `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a2c2f870a2e1b887a277f446fed20c1e3fa9c481/proofs/QubesOS__qubes-dist-upgrade__26/README.md`. The folder is the page published at tracker `66aa8232` (the same tree `d307e4e6` was tested) with one line changed: its `Models used:` line now also names this lane's steps, the shape review of 16 Dec and the PR description. The older proof folder that the current body links (`proofs/QubesOS__qubes-dist-upgrade__r43-lvm-devices-file/`) tested the earlier head and stays in the tracker, unlinked.
6. In one edit, replace the PR body with `PR-26/body.md` and the title with `PR-26/title.txt` ("Import LVM devices with the R4.2 default filter [sec:mid]"). The current title promises more than the filter does, and the current body describes a stage 3 import that the new commit no longer has.
7. No comment on the PR: nobody asked for anything.
8. Check that the GitLab pipeline on the new head passes (it builds the dom0 RPM for R4.2 and R4.3).

## If something has changed

- `main` has moved and the commit still applies: push as above, no rebase.
- `main` has moved and the commit no longer applies, or a maintainer changed the stage 5 block: return the item to this lane; don't resolve the conflict in a judge session.

## Records

- Decision and fact sheet: `PR-26/DECISION.md`, `PR-26/FACTS.md`.
- Code council of the earlier lane (plan, patch and shape rounds 1 to 4): `COUNCIL/RESUBMIT-CODE-dist-upgrade-PR26/`.
- Shape round of this lane on tree `d307e4e6`: `COUNCIL/RESUBMIT-V3-dist-upgrade-PR26/round-1` (`shrink`, answered with evidence in its `RESPONSES.md`) and `round-2` (`ship`, `TREE`).
- Body: written by `prose_writer.py` (Claude Opus 5.5, clean context), five mechanical lane edits (`PR-26/PLAN.md`), then the cut-only prose rounds in `COUNCIL/RESUBMIT-V3-dist-upgrade-PR26-body/` (critic and reader GPT 6.3 Astra).
- Mechanical checks of 16 Dec: `PR-26/checks/style-shape.txt` (0 failures, 0 warnings), `PR-26/checks/style-commit-msg.txt` (0 failures, 1 warning: the `--` it reports is the option in `vgimportdevices --all`), `PR-26/checks/shellcheck.txt` (the same 8 findings on `main` and on the branch, `bash -n` clean), `PR-26/checks/vgs-probe-r43-dom0.txt` (the read-only probe behind the shape-round answer).
- Tracker notes of the earlier lane that are not part of this PR: `RESUBMIT-CODE-dist-upgrade/PR-26/TRACKER-NOTE-stage3-window.md` (the PR text asks the maintainer about it), `TRACKER-NOTE-vgs-status.md`, `TRACKER-NOTE-qvm-run-root.md`.
