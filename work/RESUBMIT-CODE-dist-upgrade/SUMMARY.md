# RESUBMIT-CODE-dist-upgrade: summary (15 Dec 2026)

The lane brought QubesOS/qubes-dist-upgrade#26 in line with the rules of 14 Dec 2026 as its code author. It is our only open PR in this repository, and our only submission there (tracker `docs/submissions.md` of 15 Dec 07:25 UTC and an anonymous GitHub search, 15 Dec 11:17 UTC).

| PR | keep or rewrite | diff against `main`, before and after | tests | proof | queue item |
|---|---|---|---|---|---|
| [QubesOS/qubes-dist-upgrade#26](https://github.com/QubesOS/qubes-dist-upgrade/pull/26) | rewrite, smaller | PR head `8c44606`: 1 file, 23 insertions, 5 deletions. Revision `6974a16` (tree `d307e4e6`): 1 file, 19 insertions, 2 deletions | The repository has no unit tests or lint in CI; CI builds the dom0 RPM. Built for fc37 and fc41 from `main` and from the branch; shellcheck gives the same 8 findings on both. Real upgrade R4.2.4 to R4.3.2 on LVM and on Btrfs, with the official 4.2.5-1 and with the change, both from one saved disk per setup; the official stage 5 run again on the patched system; stage 5 cases, normal use, one container test | `proof-for-publish/QubesOS__qubes-dist-upgrade__26/` (not published yet) | `JUDGE-QUEUE/items/RESUBMIT-CODE-dist-upgrade-26.json` (kind `pr-revision`, `not_before` empty) |

## Decision

Rewrite, smaller (`PR-26/DECISION.md`). The state is dom0's LVM devices file. On `main` exactly one place builds it: the stage 5 block "Creating LVM devices cache" in `scripts/qubes-dist-upgrade-r4.3.sh`. The revision keeps the fix in that block. Both LVM commands there get the R4.2 default `global_filter` unless `lvm.conf` sets one, and `vgs` also gets `--devicesfile ""` because it ignores the filter while a devices file is in use. It drops the helper `import_lvm_devices()`, its second call in stage 3 and the top-level variable. The gap between stage 3 and stage 5 is now a tracker note, and the PR text asks the maintainer about it (FACTS.md fact 25).

Duplication (C3.7), places on base and on head: `vgimportdevices` 1 and 1 (the PR head reached it from 2 call sites), `vgs` 1 and 1, `lvmdevices --refresh --update` 1 and 1. The ten filter rules go from 0 to 1 and `lvmconfig` from 0 to 1, because lvm2 in R4.3 no longer carries the rules and the default may only apply when `lvm.conf` sets no filter.

## Council record

The record is in `COUNCIL/RESUBMIT-CODE-dist-upgrade-PR26/` on the lab host (`/srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/` on aws2). The critics in every round were GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5.

| Round | Kind | Result |
|---|---|---|
| 1 | plan | blocking, 8 points, answered in `round-1/RESPONSES.md` |
| 2 | patch | blocking, 5 points, answered in `round-2/RESPONSES.md` |
| 3 | patch | the first run was stopped after one critique and kept in `round-3/first-run-stopped/`: the critic-slot limit changed while it waited, so it never got a slot. The second run was clean, 0 blocking |
| 4 | shape, tree `d307e4e6` | clean, `ship` 3 of 3, 0 blocking; `round-4/TREE` holds the tree hash |

Claude Fable 5.2 wrote the code, so the GPT 6.3 Astra and Gemini 4 Neon reviews count as the shape reviews by other families. `git diff --shortstat` stayed at 19 insertions and 2 deletions through rounds 3 and 4.

Mechanical checks on `6974a16` (`PR-26/checks/`):

- `style-check --kind shape`: 0 FAIL, 0 WARN (tree `d307e4e6`, 21 changed non-test code lines).
- `--kind commit-msg`: 0 FAIL, 1 WARN (S11). The `--` it reports is the option in `vgimportdevices --all`, not a dash.
- The proof README with `--kind issue`: 0 FAIL, 1 WARN (S6), on the `Models used:` line, which has to name every step in one line.

## Proof

The proof folder holds 106 files (2.4 MB). All 40 files its README links exist. Its patch file is byte-identical to `6974a16`, and `logs/package-build.txt` records tree `d307e4e6`.

On LVM, the official stage 5 added the volumes of two running qubes to the devices file: sys-net's ephemeral volume and `work` on a file pool. Both entries were still there after a reboot. When sys-net wrote a volume group named `qubes_dom0`, `qvm-start` and `qvm-create` failed in 3 of 3 attempts.

With the change, the file holds dom0's LUKS PV only, also after a reboot. The same write has no effect (3 of 3), and normal use passes. Running the official `--finalize` again on that system adds all three devices back.

On Btrfs, which has no LVM pool and is a must-keep-working case, the official stage 5 adds two `loop_file` entries. With the change the file has no entry. Stages 5 and 6 exit 0 and normal use passes in both runs.

One limit remains: a system that the official package already upgraded keeps its entries. One behaviour changes beyond the fix: a repeat `--finalize` over an empty devices file now imports what the filter accepts. The container test of 15 Dec shows that `main` leaves the file empty in that case (FACTS.md fact 21a).

## Queue item

The item is `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-CODE-dist-upgrade-26.json`, with a copy in `PR-26/`. It carries:

- the bundle `PR-26/qubes-dist-upgrade-26.bundle`: thin, prerequisite `main` `2e50777`, sha256 `89b95f27c9a2ce1027b826de1733284b4b3a248bd5dc302b81e5c4ec2dca762d`. It holds one commit, `6974a16`, tree `d307e4e6`, author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned, no trailers. It was checked again in a fresh clone of `main` on 15 Dec at 11:17 UTC;
- `PR-26/push.md`: signing, the force-push with lease on `8c446065`, the new title, the proof publication, and no comment;
- `PR-26/FACTS.md` and `PR-26/traces.md` for the prose step (this lane wrote no PR body);
- the council record, the tree hash, the models and the proof path.

`not_before` is empty. Nobody but us has written a review, a review comment or a comment on the PR; the last check was on 15 Dec at 11:17 UTC.

One point is left for the judge: the second family on the security claim. The judge of 14 Dec recorded that the cross-family check of the original verification was incomplete. In this lane, GPT 6.3 Astra and Gemini 4 Neon read the proof README and its logs in council round 3, but they did not rerun anything, and Anthropic models did every run. The item says so and leaves the call to the judge.

## Who wrote what

The table counts assistant messages in this lane's transcripts on aws2 (`scratch/count-models.py`; gateway routes counted with their model).

| Attempt | Time (UTC) | Assistant messages | Work |
|---|---|---|---|
| 3 | 14 Dec 15:16-18:43 | Claude Fable 5.2 196; Claude Opus 5.5 9, all empty provider failures | decision, plan, council rounds 1 and 2, the code (tree `d307e4e6`) and its commit message, first lab |
| 4 | 14 Dec 19:14-23:16 | Claude Fable 5.2 300; Claude Opus 5.5 120, from about 22:10 as the refusal fallback | LVM upgrade runs and the commit-message reword of 21:51 (Fable); Btrfs runs, proof README and FACTS edits, and the round-3 wording of the commit message, amended at 23:10 (Opus) |
| 5 | 15 Dec 03:07-03:10 | Claude Fable 5.2 20, all provider errors | none |
| 6 | 15 Dec 09:53-10:08 | Claude Fable 5.1 34, real turns until about 10:01, then 503 errors | state check, skills reloaded, shape round prepared and started |
| 7 | 15 Dec 10:39-11:06 | Claude Opus 5.5 38; Claude Fable 5.1 17, all 503 errors after Opus was briefly unavailable at 11:01 | shape round answered, container test, checks, draft queue item |
| 8 | 15 Dec from 11:13 | Claude Opus 5.5 | leftover watchers stopped, lab disks removed, queue item, this summary, STATUS |

Claude Fable 5.2 wrote the code. It also wrote the commit message through council round 3; Claude Opus 5.5 applied the round-3 wording. No Gemini model wrote code or text in this lane; Gemini 4 Neon only critiqued in the council. Opus 5.5 and Fable 5.1 worked under the rule of 15 Dec that covers the time while Fable 5.2 access is constrained.

## Not part of the PR

- Tracker notes for non-security observations, to be filed in the tracker by the orchestrator: `PR-26/TRACKER-NOTE-stage3-window.md`, `PR-26/TRACKER-NOTE-vgs-status.md`, `PR-26/TRACKER-NOTE-qvm-run-root.md`.
- Fresh R4.3 installs on Btrfs without a devices file: duplicate of [QubesOS/qubes-issues#11413](https://github.com/QubesOS/qubes-issues/issues/11413), our own issue, so no note was written.
- The older body edit `TIGHTEN-POSTS-20261214-r12-QubesOS-qubes-dist-upgrade-26` stays held as superseded (`JUDGE-QUEUE/held/`).

## Labs and cleanup

The lane ran three private nested labs on the two KVM hosts, each with its arm overlays:

- R4.2.4 on LVM;
- a fresh R4.3.2 install on Btrfs, which stalled in Initial Setup and was stopped and removed on 14 Dec;
- R4.2.4 on Btrfs.

Removal on 15 Dec at 11:21 UTC:

- All remaining lab disks: 27 GB on the first KVM host, and 24 GB plus 16 GB of ISOs on the second.
- Two orphaned `tail -F | grep` watch pipelines and one endless watch loop of earlier attempts, stopped at 11:16 UTC. No process of this lane runs on either host, and no loop device is left.

The serial console logs are kept in `/srv/qubes-lab/runs/RESUBMIT-CODE-dist-upgrade/logs/vm-*/` on both hosts. One file was kept on purpose: the signature-checked `Qubes-R4.2.4-x86_64.iso` (7.3 GB) in `/srv/qubes-lab/runs/RESUBMIT-CODE-dist-upgrade/iso/` on the first KVM host, so a re-run that a maintainer asks for needs no new download. Delete it once the PR is closed.

Shared hosts were only read, and no lock was taken:

- a capacity check on e2e1;
- an LVM probe in the standing lab's dom0 on the second KVM host (`rpm -q`, `vgs`, `pvs`; 14 Dec 15:50);
- a look at the lock files on perf2bm and perf3bm;
- rpm signature queries on perf3bm (14 Dec 22:13).
