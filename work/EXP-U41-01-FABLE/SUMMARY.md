# EXP-U41-01-FABLE: summary

One short security comment for QubesOS/qubes-core-admin#1013 is ready for a judge to post. It is `comment.md`, written by Claude Fable 5.2 and revised by Claude Opus 5.5 after rounds 3 and 4, with a proof folder that the judge publishes first. There is no issue, no PR and no patch of ours. The council record is complete: nine rounds, rounds 7 to 9 clean, every point answered. Claude Fable 5.1 (this session, 15 Dec) re-read both texts as their author, verified the code claims again, changed one README sentence that two critics had marked, and ran round 9 on that change.

## What goes where

| | |
|---|---|
| Target | QubesOS/qubes-core-admin#1013 (Zrubi's open PR "Add sriov-pool extension: SR-IOV VF per disposable"), one top-level comment |
| Title | none (a comment has no title); kind and priority for the record: `[sec:low]` |
| Text | `/srv/qubes-lab/runs/completion-20261212/EXP-U41-01-FABLE/comment.md` |
| Proof | `/srv/qubes-lab/runs/completion-20261212/EXP-U41-01-FABLE/proof-for-publish/QubesOS__qubes-core-admin__1013__sriov-pool-paranoid-restore/` (37 files): publish it first, then replace `TRACKER_PROOF_URL` in the comment with the commit permalink of its `README.md` |
| Queue item | `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/EXP-U41-01-FABLE.json` |
| Superseded | `EXP-U41-pr1013-review-comment` and `EXP-U41-ver-pr1013-sriov-restore-comment` (both already held; never post them) |

## The PR still has the problem

Head b4f3f4ce since 10 Dec, checked with `git ls-remote` at 20:42 and 22:31 UTC on 14 Dec and at 09:38 UTC on 15 Dec. Seven comments and one review, last activity 12 Dec 10:23 UTC (search API, 20:42 UTC on 14 Dec; the comments endpoint with `since=2026-12-12T10:24:00Z` answered an empty list at 09:38 UTC on 15 Dec). I re-read the whole thread from the dump of 16:28 UTC. The rework that Zrubi announced moves the hook to `domain-create-on-disk` and keeps the `sriov-pool` feature, so a feature still turns into a VF assignment. Nobody in the thread mentions backups, restore or permissions.

## Proof results

Live, on a private nested Qubes OS 4.3.2 system (qubes-core-dom0 4.3.53, which is the PR's base tag v4.3.53) with an emulated igb NIC and two VFs. Each run restores the same backup with `qvm-backup-restore --paranoid-mode` and then creates a disposable from the restored template.

| qubes-core-dom0 files | `sriov-pool` after the restore | New disposable |
|---|---|---|
| as packaged | set | no PCI device |
| PR head | set | VF assigned as `required`; started; `lspci` inside lists it; Xen lists the VF under the disposable's domain |
| PR head with the fix for qubes-issues#9963 | set | the same, with no workaround |
| PR head with a dom0-only check | not set (qubesd refuses the call) | no PCI device; after `qvm-features` in dom0 the next disposable gets the VF |

In all four restores the policy allowed `admin.vm.feature.Set+sriov-pool` and refused the `admin.vm.device.pci.Assign` that the same backup lists. Without the #9963 fix, creating the disposable first failed with `KeyError: 'disp-backup-restore'`, with and without the PR; those runs then used the workaround from that issue.

Unit level (qubes-core-admin test classes, fake VF, Fedora 41 container): base passes/skipped, base with the #9963 fix passes/passes, PR head fails/skipped, PR head with the fix fails/fails, PR head with the fix and the check passes/passes. "Skipped" means the disposable could not be created because of #9963.

The README's commands were run from a fresh clone: the unit tests give the published results, and `make-payload.sh` gives the same sha256 list as the files installed in the lab.

## Kind and priority: sec, low

Re-judged with D4.1 and D4.2. Attacker: whoever made a backup that the user restores in paranoid mode. They control the features, properties and data of the restored qubes. Boundary: the restore disposable has no right to assign devices (no device rule in `85-admin-backup-restore.policy`; the manual lists "PCI devices assignments" as skipped), and with the PR a feature makes dom0 assign a PCI device to a qube whose content comes from the backup. Precondition: the PR merged, a free VF with the ID named in the backup, #9963 fixed or worked around, and a disposable created from the restored template. Shown: the live runs above.

It is none of the D4.2 exclusions: not denial of service, not confined to one qube, not dom0 acting on dom0. Device assignment is a privileged operation, and here a caller without that privilege causes one. The priority is low: the code is unmerged, the VF pool and paranoid mode are both opt-in, and #9963 blocks the path today.

## Where paranoid-mode restore filters features today

As far as I verified it in the code (qubes-core-admin-client v4.3.36 at 57a4b6c6 and `main` at 38dc70db; qubes-core-admin at the PR head):

- The client filters no feature. `backup/core3.py` reads every feature of a qube from the backup, and `backup/restore.py` (lines 2143-2148 at v4.3.36) sets each one through the Admin API. A refused call is logged and the restore goes on.
- The same loop skips tags that start with `created-by-`, `guivm-`, `audiovm-` or `relayvm-`, and it tries every device assignment of the backup. In paranoid mode the policy refuses those, which is how "PCI devices assignments" get skipped.
- The paranoid wrapper (`backup/dispvm.py`) adds no filter. It creates the restore disposable from `management_dispvm`, tags it `backup-restore-mgmt` and runs the same tool inside it.
- In dom0, `85-admin-backup-restore.policy` allows `admin.vm.feature.Set` for any feature name. `qubes/ext/admin.py` refuses four internal feature names (`PROHIBITED_FEATURES`) for every caller, dom0 included. Nothing else looks at the feature name.

## Duplicates

None found. GitHub search for `sriov-pool` in the QubesOS organisation (19:01 and 20:42 UTC): only #1013 and Zrubi's feature request QubesOS/qubes-issues#11293, neither with this point. Nothing about SR-IOV or #1013 in `RESUBMIT-20261214/ACTIONS.md`, in the tracker's `docs/submissions.md` or in the tracker tree. The judge queue has only the two superseded items. Closely related but different: QubesOS/qubes-issues#11414 with QubesOS/qubes-core-admin#1033, and QubesOS/qubes-issues#11358 with QubesOS/qubes-core-admin#1032. The orchestrator's `ledger/dup-search-EXP-U41-*.json` files are not on aws or aws2.

## Council record

Files: `/srv/qubes-lab/runs/completion-20261212/COUNCIL/EXP-U41-01-FABLE/round-1` to `round-9` (same on aws2 under `/srv/lanes/council/EXP-U41-01-FABLE/`). Each round has `PROMPT.md`, the critiques, `SUMMARY.md` and `RESPONSES.md`.

| Round | Kind | What it judged | Critics (model that answered) | Result | Answers by |
|---|---|---|---|---|---|
| 1 | plan | the first attempt's plan | GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 (configured; this council.py version did not record the answering model) | blocking, 9 points | Claude Opus 5.5 |
| 2 | prose | the first attempt's comment and README | GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 (configured, as above) | blocking, 10 points | Claude Fable 5.2 |
| 3 | reply | Claude Fable 5.2's texts after the live runs | GPT 6.3 Astra, Claude Opus 5.5; Gemini 4 Neon never got a slot. The summary was written by the lane | blocking, 3 points | Claude Opus 5.5 |
| 4 | reply | Claude Opus 5.5's first revision | GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 (all as recorded) | blocking, 2 points | Claude Opus 5.5 |
| 5 | reply, arbiter round (skill step 5) | the second revision | GPT 6.3 Astra, Gemini 4 Neon, and Claude Opus 5.5 answering the Claude Fable 5.2 slot (not independent of the reviser) | blocking, 1 point (fixed) | Claude Opus 5.5 |
| 6 | reply, confirmation | the texts after the arbiter decisions | GPT 6.3 Astra, Gemini 4 Neon, and Claude Opus 5.5 answering the Claude Fable 5.2 slot (not independent) | blocking, 1 point (fixed); Gemini "ready" | Claude Opus 5.5 |
| 7 | reply, confirmation of the round-6 changes | `comment.md` (final) and the README | GPT 6.3 Astra, Gemini 4 Neon, and Claude Opus 5.5 answering the Claude Fable 5.2 slot (not independent) | clean, 0 blocking points; non-blocking points on the README only, three of them applied | Claude Opus 5.5 |
| 8 | reply, confirmation of the round-7 changes | the final `comment.md` and the README, byte for byte | GPT 6.3 Astra and Gemini 4 Neon (ready); the Claude Fable 5.2 slot and the spare Gemini 4 Carbon slot failed with empty answers | clean, 0 blocking points; both critics suggested shortening one README sentence (KSM, Limits) | Claude Fable 5.1 |
| 9 | reply, confirmation of the round-8 changes | the README with that sentence changed and the 15 Dec session added to its `Models used:` line; `comment.md` unchanged | GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 (all three as recorded; the author slot was Claude Fable 5.1) | clean, 0 blocking points, no change requested | Claude Fable 5.1 |

What the arbiter round decided, and how the texts apply it: the two scope fixes in the README stand, with the commits named; the unlogged shutdown clause is gone; the README warns that the scripts delete existing `pool-dvm` and `restore-store` qubes; the comment keeps the manual line and the journal lines and drops the #904 sentence. The two independent arbiters split on that sentence, and the evidence decided: D1.5 deletes sentences that explain Qubes basics to Qubes maintainers, and the README keeps the precedent. Rounds 6 to 9 only confirm these changes and the small fixes they asked for (one sentence about timing and memory, the tested head in the README lead, an `admin.py` permalink, a published KSM reading with the host's boot_id, exact wording for which logs say `ksm_run=0`, one order of steps in both disclosure lines, and in round 8 a shorter subject for the KSM sentence, which round 9 confirmed).

## Mechanical checks

- `style-check --kind comment --repo QubesOS/qubes-core-admin --sec comment.md`: 0 failures, 1 warning, 328 visible words. The warning is S6 (long sentence) on the last line, `Written with AI assistance (...)`. That line has to be one sentence in this form and has to list every step and model.
- `style-check --kind issue --sec README.md`: 0 failures, 1 warning, S6 on the `Models used:` line, for the same reason (re-run on 15 Dec after the one-sentence change: the same result, 1669 visible words). The first draft had 1 FAIL (the four grounds were not all in the first paragraph) and 6 warnings, all fixed. The revision after round 4 brought three new warnings (two W11 identifier-density, one S11 double parenthetical), and the arbiter changes one more S11; all were fixed.
- `render_md.py README.md --check`: 0 errors, 0 warnings (14 Dec, and again on 15 Dec after the one-sentence change). I looked at the desktop and phone screenshots in light and dark mode on 14 Dec. The grounds are a list, the two tables have three columns and fit a phone, and code blocks have a language.
- No lab host, lane or stray qube name in the comment or the proof folder (grep, and the checker's private denylist; grepped again on 15 Dec for host names, lane names, instance IDs and IP addresses: nothing).

## Model record

| Step | Model | Source |
|---|---|---|
| Finding | Gemini 4 Neon (raised the restore policy and the missing permission check) and Claude Fable 5.2 (read the extension first) | session of lane EXP-U41: 229 and 135 assistant messages |
| Verification | Claude Opus 5.5 (unit chain and a policy check with stand-in qubes), GPT 6.3 Astra (record review and write-up), Claude Fable 5.2 (3 messages) | session of lane EXP-U41-ver: 69, 50 and 3 messages |
| First attempt in this lane | Claude Fable 5.2 (facts), then Claude Opus 5.5 after a declined turn (re-runs, the first unit test module, texts that are now superseded) | 56 and 108 messages |
| Live end-to-end runs, their scripts, `make-payload.sh`, `dom0-only-check.diff` | Claude Fable 5.2 | the 14 Dec session |
| Unit test module | Claude Opus 5.5 (first version), Claude Fable 5.2 (skip on the #9963 error, matched tree, runner) | both sessions of this lane |
| `fix-9963.diff` | the first commit of our QubesOS/qubes-core-admin#1025, moved to the 4.3.53 files by Claude Opus 5.5; used as a test aid only | first attempt |
| Texts: `comment.md`, proof `README.md`, `PLAN.md`, `CONTEXT.md`, round-2 answers | Claude Fable 5.2 | the 14 Dec session, 18:47-21:20 UTC (two routes of the same model) |
| Revision of `comment.md` and the proof `README.md` after round 3, round-3 answers, `CONTEXT.md` update | Claude Opus 5.5 | the 14 Dec session, 21:42-21:56 UTC: Claude Fable 5.2 declined that turn and the refusal fallback ran it on Claude Opus 5.5 |
| Revision of both texts after round 4 (22:24 UTC) | Claude Opus 5.5 (`anthropic` route) | the 14 Dec session: Claude Fable 5.2 declined that turn; the turn then failed on the provider and was declined on a second route |
| Rechecks, three README style fixes, round-4 answers, round-3 summary note, `CONTEXT.md` update for round 5, the draft of this summary and of the queue item | Claude Opus 5.5 (`ai-gateway-anthropic` route) | the 14 Dec session from 22:28 UTC. The fallback note for this turn named GPT 6.3 Astra, but every assistant message of the turn is recorded as Claude Opus 5.5, so nothing is credited to GPT here |
| Review | GPT 6.3 Astra (rounds 1-9), Gemini 4 Neon (rounds 1, 2 and 4-9), Claude Fable 5.2 (round 4 as recorded; rounds 1 and 2 as configured) and Claude Opus 5.5 (round 3, the Fable slot of rounds 5-7, and round 9 as itself) | the rounds' SUMMARY.md files |
| Arbiter decisions applied, round-5 answers, round-6 setup | Claude Opus 5.5 (`ai-gateway-anthropic` route) | the 14 Dec session, 22:42-22:47 UTC |
| Author's re-read of both texts, the code checks of 15 Dec, one README sentence (KSM, Limits), round-8 answers, round 9, the final summary and queue item | Claude Fable 5.1 (`anthropic/claude-fable-5-1`; the lane runner's writer gate mapped the lane's Claude Fable 5.2 to it after five attempts on 5.2 ended in provider errors) | the 15 Dec session: every assistant message in its session file is `anthropic/claude-fable-5-1` |

No Gemini model wrote any text or code that is published or posted here. The `text by` list of the README's `Models used:` line names Claude Fable 5.2, Claude Opus 5.5 and Claude Fable 5.1; the comment's disclosure line names Claude Fable 5.2 and Claude Opus 5.5, because no sentence of `comment.md` changed on 15 Dec.

## Lab use and cleanup

- Private lab `u41f` on aws3: booted 19:15 UTC after `CAPACITY OK`, stopped and removed 20:46 UTC (`STOPPED_AND_REMOVED u41f`; capacity back to 4 of 5 private labs). Its test qubes were removed before that; the packaged qubes-core-dom0 files were put back and `rpm -V` listed no `.py` file.
- The first attempt's throwaway qubes on the shared hosts were removed in that attempt; the 14 Dec session checked at 18:54 UTC that none was left. The 15 Dec session started no VM, qube, container or build.
- KSM: on at the KVM host, off in the lab's dom0. Nothing in the proof depends on timing or memory.
- aws2: unit tests in a podman container (a few seconds each), trees under `/var/tmp/sriov-pool-unit`, the proof folder under `/var/tmp/sriov-pool-proof`.

## What is missing or was changed along the way

- The anonymous GitHub core API quota was used up at 19:01 UTC (HTTP 403 for the PR, its timeline, its review comments and qubes-issues#9963). I used the timeline dump of 16:28 UTC, `git ls-remote` and the search API (HTTP 200) instead. The judge re-reads the live thread before posting.
- The 14 Dec session lost 30 minutes to a provider error at 19:21 UTC, just after the lab had booted; the orchestrator's check at 19:51 UTC resumed it. Nothing on disk was lost.
- Round 3's `SUMMARY.md` was written by the lane, not by `council.py`, and says so. Its third critic (Gemini 4 Neon) never got a slot: `council.py` then let a critic start only below 16 critic processes on aws2, and 19 to 24 ran for the whole hour. The round's monitor would have killed `council.py` at 21:56 UTC, so it was stopped at 21:52 UTC. Its two critiques are answered in `round-3/RESPONSES.md`, and round 4 judged the revision with three critics.
- Claude Fable 5.2 declined three turns of the 14 Dec session (21:42, 22:16 UTC and one in the first attempt) and Claude Opus 5.5 one more on another route (22:27 UTC). Each time the refusal fallback ran the turn on Claude Opus 5.5. The turn of 22:16 UTC also lost about ten minutes to provider errors.
- The first two live runs (20:17-20:25 UTC) were repeated in one complete sequence after two small script changes, so every published log comes from the published scripts. The first runs' logs are on aws2 under `work/live/logs-first` and gave the same results.
- The live cleanup could not remove the two VFs (igb refuses that while VFs are bound to pciback). It doesn't matter: the lab was destroyed.

- The 14 Dec session ended at 23:25 UTC, after round 8 was clean, before it had answered round 8, synced the final files to the lab host or written this summary, the queue item and STATUS. Three restarts on 15 Dec (03:05, 07:24, 07:31 UTC) each ended within five minutes with every assistant turn in error and did nothing. The session of 15 Dec 09:35 UTC (Claude Fable 5.1) finished the lane: PR head and comments re-checked (`b4f3f4ce`, no comment since 12 Dec 10:23 UTC, checked 09:38 UTC), duplicates re-checked (tracker `docs/submissions.md` of 07:25 UTC, the judge queue, `ACTIONS.md`, the tracker tree: nothing new), the client restore loop, the policy file and the extension's hook read again in the checkouts, the proof folder grepped for lab names (none).

## Files in this lane dir

`PLAN.md`, `CONTEXT.md`, `comment.md`, `SUMMARY.md`, `STATUS`, `NOTES.md` (dated working notes), `RESPONSES-round-2.md` to `RESPONSES-round-9.md` (copies of the council answers), `proof-for-publish/` (the folder to publish, 37 files), `superseded-attempt-1/` (the first attempt's plan, context, comment and proof folder, kept as a record). Council rounds: `/srv/qubes-lab/runs/completion-20261212/COUNCIL/EXP-U41-01-FABLE/round-N/`.
