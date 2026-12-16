# PR 26: decision (16 Dec 2026)

QubesOS/qubes-dist-upgrade#26, "Build the LVM devices file only from devices R4.2 used [sec:mid]". Read on 16 Dec at 02:10 UTC: open, head `8c446065`, one commit on `main` `2e507773`, 23 insertions and 5 deletions in `scripts/qubes-dist-upgrade-r4.3.sh`. No review and no comment by anyone, so nobody asked for this change and no reply goes with it.

**Decision: ship the earlier lane's rewrite unchanged.** Commit `6974a163`, tree `d307e4e6be6561c3fb69ec0aad12f11683dbfa6b`, 19 insertions and 2 deletions, replaces the PR head. I read it again as its author and would write the same code. The queue kind is `pr-revision`, because the code and the commit differ from what the PR shows now.

## Owner note

1. Owner: the stage 5 block "Creating LVM devices cache" in `scripts/qubes-dist-upgrade-r4.3.sh`. It is the only place on `main` that builds `/etc/lvm/devices/system.devices` on an upgraded system (added by `bf61bf1` for QubesOS/qubes-issues#9421), and it runs in dom0, which decides what its LVM trusts.
2. Existing helpers: `vgimportdevices` applies a regex filter while it imports (lvm2 `filter_regex_with_devices_file`); the filter to apply is the R4.2 lvm2 default (`lvm2-set-default-global_filter.patch`, the QSB-078 fix). `main` has no filter code (`global_filter`, `lvmconfig`, `--config`, `devicesfile`: 0 hits), and passes optional options as bash arrays (`qvm_shutdown_exclude`).
3. Siblings: the dispatcher and `-r4.2.sh` build no devices file.
4. Places this patch changes: that block only.

## Every hunk, one reason each (C0.1)

| Hunk | Why it is needed |
|---|---|
| Comment, 3 lines | Says why the filter is applied and why `vgs` gets `--devicesfile ""`; neither is obvious from the commands. |
| `lvm_filter=()` and the `lvmconfig ... grep` test | A `global_filter` in `lvm.conf` wins. QSB-078 told users whose devices the default rejects to set their own; forcing the R4.2 default on them would leave the devices file empty. The test prints only what the configuration sets (nine `lvm.conf` cases on lvm2 2.03.25, `logs/lvmconfig-test.txt`). The script has `set -e` without `pipefail`, so the pipeline's status is grep's. |
| The ten rules | Fedora's lvm2 in R4.3 no longer carries them. Same rules, same order as the qubes-lvm2 patch: I compared them again on 16 Dec (10 of 10). |
| `--devicesfile "" "${lvm_filter[@]}"` on `vgs` | Without `--devicesfile ""`, a second `--finalize` makes `vgs` read the existing file, ignore the filter and print "Please remove the lvm.conf global_filter, it is ignored with the devices file." |
| `"${lvm_filter[@]}"` on `vgimportdevices --all` | The fix itself: the import accepts only what the filter accepts. |

## Size and duplication (C3.1, C3.7, C6.4)

- `git diff --shortstat origin/main`: PR head 23 insertions, 5 deletions; revision 19 insertions, 2 deletions. The revision is smaller.
- 21 changed non-test lines (`style-check --kind shape`), 10 of them the filter rules; below the 30 that need a reason.
- Places on base and on head: `vgimportdevices` 1 and 1 (the PR head reached it from 2 call sites, stage 3 and stage 5); `vgs` 1 and 1; `lvmdevices --refresh --update` 1 and 1; the filter rules 0 and 1; `lvmconfig` 0 and 1. The new ones exist because lvm2 in R4.3 no longer has the filter and it may apply only when `lvm.conf` sets none.

## Tests and commits (C4.7)

The repository has no unit tests, no test fixtures and no lint in CI; CI builds the dom0 RPM, and openQA's `release_upgrade` job is the real test (repository guide, sections 3 and 4). So there is no test commit to split out: the branch is one fix commit. Its end-to-end proof is the test, and the RPM build of that exact tree is in the proof (`logs/package-build.txt`, tree `d307e4e6`).

## The proof still holds

- Same tree `d307e4e6` as the one tested on 14 and 15 Dec, and the patch in the published proof folder is byte-identical to the commit.
- Same base: `main`, `release4.2` and `release4.3` are all still `2e507773` (16 Dec 02:10 UTC), so no new qubes-dist-upgrade release exists.
- So no new end-to-end run (brief: "Don't redo a proof that still holds"). Checked again on 16 Dec without a lab: shellcheck 0.9.0 gives the same 8 findings on `main` and on the branch, `bash -n` is clean on every script of both (`checks/shellcheck.txt`), `style-check --kind shape` 0 FAIL, 0 WARN (`checks/style-shape.txt`), `--kind commit-msg` 0 FAIL, 1 WARN (`checks/style-commit-msg.txt`, answered in SUMMARY.md), and the ten rules against the qubes-lvm2 patch.
- Every decisive line quoted in FACTS.md is verbatim in the published logs (grep of `proofs/QubesOS__qubes-dist-upgrade__26/logs/` at tracker `66aa8232`, 16 Dec): 6 of 6 `rc=1` lines in `official-collision.txt` (3 attempts, start and create), 6 of 6 `rc=0` lines in `patched-collision.txt`, and the reverted arm in cases 1 and 2 of `patched-stage-5-cases.txt`.

## Shape round (this lane, 16 Dec)

The last review of the code, on the exact tree that ships (`d307e4e6`), by GPT 6.3 Astra; Claude Fable 5.2 wrote the code, so the critic is from another family. Records: `COUNCIL/RESUBMIT-V3-dist-upgrade-PR26/round-1` and `round-2` on the lab host.

| Round | Verdict | Blocking | Outcome |
|---|---|---|---|
| 1 | `shrink` | 1: drop `--devicesfile ""` from the `vgs` probe | Rejected with evidence (outcome d): without the option, `vgs --config devices/global_filter=...` prints "Please remove the lvm.conf global_filter, it is ignored with the devices file." on an installed R4.3.2 dom0 with a devices file and no `global_filter` of its own (read-only probe with `--nohints`, `checks/vgs-probe-r43-dom0.txt`), so every repeat `--finalize` would tell users to remove a setting they never made. marmarek removes misleading output in this script (QubesOS/qubes-dist-upgrade#25). |
| 2 | `ship` | 0 | Clean on the same tree; `round-2/TREE` holds `d307e4e6be6561c3fb69ec0aad12f11683dbfa6b`. |

`git diff --shortstat origin/main` stayed at 19 insertions and 2 deletions in both rounds.

## Title and tag

- New title: the commit subject plus the tag, `Import LVM devices with the R4.2 default filter [sec:mid]` (D2.1 for a one-commit PR). The current title says the file is built "only from devices R4.2 used", which describes neither the old head nor the new one exactly: the filter decides which devices may be imported.
- `sec:mid` stays: the judge of the first submission set it on 14 Dec, and no new proof has landed since. The grounds are QSB-078's own class (dom0's LVM reading a qube's volume), shown in a real upgrade.

## What is not in this PR

- The time between the package swap in stage 3 and stage 5, when dom0 has neither the R4.2 filter nor a devices file. The first head imported in stage 3 as well; the revision leaves it out (one problem per PR) and the proof page's Limits section names it. The earlier lane's tracker note is `RESUBMIT-CODE-dist-upgrade/PR-26/TRACKER-NOTE-stage3-window.md`.
- The earlier lane's other two tracker notes (`TRACKER-NOTE-vgs-status.md`, `TRACKER-NOTE-qvm-run-root.md`) stay with that lane for the orchestrator.
