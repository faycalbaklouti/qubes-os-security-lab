# FINDINGS-EXP-U32: the EXP-U32 audit in the public tracker

The audit EXP-U32 covered PCI SD card readers, PCIe hot-add and FireWire-class devices in dom0. It is written up for the tracker in `docs.patch`: one advisory, one audit notes page and three new proof folders, plus changes to the published proof folder of finding 1. Nothing was pushed, posted or queued. The orchestrator's publisher applies `docs.patch` through the tracker gate.

## Deliverable

- `docs.patch`: `git diff` of the tracker clone against `BASE.txt` (`dc221b980162c92b1720940f0d8a458684624e33`, the tracker head at 13:14 UTC on 15 December), with the new files added by `git add -N`. `FILES.txt` lists all 152 paths. The patch creates the folder `docs/audits/`, which the tracker doesn't have yet.
- The 13 PNG screenshots are Git LFS files in the tracker, so `docs.patch` carries their pointers. The objects are in `lfs-objects/`, listed with hash and size in `LFS-OBJECTS.txt`. All 13 are in the udev proof. The three new proof folders are also copied in full, with the real PNGs, to `proof-for-publish/QubesOS__qubes-issues__2055-sd-udev/`, `proof-for-publish/QubesOS__qubes-linux-utils__udev-block-many-partitions/` and `proof-for-publish/QubesOS__qubes-linux-kernel__pcie-hot-add-dom0/`. The changes to the published folder `proofs/QubesOS__qubes-issues__11407-sd-card/` are text only and are in `docs.patch`.
- `mkpatch.sh` (lane folder on aws2) applied `docs.patch` to a fresh worktree of `BASE.txt` and compared all 152 files: 0 mismatches. `git apply` smudges the 13 pointers from the local LFS store. With `GIT_LFS_SKIP_SMUDGE=1` exported, the PNGs stay pointer files and show up as 13 mismatches. `git apply` only notes trailing whitespace inside the raw logs, which stay byte for byte.

## Findings, verdicts and pages

Where the verifier corrected the finder, the verifier's verdict is the one on the pages, and the audit notes say so.

| Finding | Verdict | Kind | Pages | Sources |
|---|---|---|---|---|
| 1. dom0 can boot the root file system of an SD card left in a PCI reader, after the passphrase | Confirmed live in two independent runs. The verifier corrected two parts: Anti Evil Maid (by the source its check should stop the boot, and only from the AEM entry) and the attacker (a compromised qube with the card attached, not only physical access) | `sec:mid` | `advisories/02-outside-threat-model-worth-fixing/66-MEDIUM-dom0-initramfs-sd-card-booted-as-dom0-root.md`; `proofs/QubesOS__qubes-issues__11407-sd-card/` (published on 14 Dec by the #11407 lane, changed here) | `EXP-U32/finding-01/`, `raw/host/boot-*`, `raw/host/phase-*.log`, `raw/host/normaluse-stock2/`; `EXP-U32-ver/SUMMARY.md`, `verdicts.json`, `verifier-notes-for-writer.md`, `raw/logs/boot-*`, `raw/logs/part2*.log` |
| 2. udev in dom0 acts on SD card contents: RAID assembly, Btrfs registration, takeover of dom0's by-uuid links | Confirmed live in both runs. Downgraded by the verifier to hardening, tracker only | `bug:low` | Audit notes, "Finding 2"; `proofs/QubesOS__qubes-issues__2055-sd-udev/` (new) | `EXP-U32/finding-02/` (report, patch, poc), `raw/ev/*`, `raw/host/normaluse-*`, `raw/host/boot-udevfix`, `raw/host/phase-chain3.log`, `phase-chain4.log`; `EXP-U32-ver/raw/logs/part1*.log` |
| 3. A card with 120 partitions kept udev in dom0 busy for 11 minutes | Confirmed in one live run and by the source. The verifier's card showed no partitions, so it was not reproduced live | `bug:low` | Audit notes, "Finding 3"; `proofs/QubesOS__qubes-linux-utils__udev-block-many-partitions/` (new) | `EXP-U32/finding-03/`, `raw/ev/1022-*`, `raw/ev/1018-*`, `raw/host/cardseq-3.log`, the finder's session record (rebuild and run command); `EXP-U32-ver/raw/source-and-dups.txt`, `raw/logs/part1d-*.log` |
| Claim: Anti Evil Maid does not help | Contradicted by the source (verifier) | - | Audit notes, "What the second pass corrected"; advisory, Impact | `EXP-U32-ver/SUMMARY.md`; qubes-antievilmaid `c085d776` |
| Claim: the attacker is a person with physical access | Corrected: `qvm-block` gives a qube write access to the whole card (shown); no run booted a card that a qube wrote | - | Same | `EXP-U32/raw/host/normaluse-stock2/run.txt` (published as `logs/qube-attach-write.txt`) |
| Checked clean: SD card in the running dom0, kernel update with a card in the reader, PCIe hot-add | Clean. For hot-add, a rescan that only root in dom0 can start is the control | - | Audit notes, "Checked and found clean"; `proofs/QubesOS__qubes-linux-kernel__pcie-hot-add-dom0/` (new) | `EXP-U32/covered-clean.md`, `raw/notes/table-sd-running.md`, `raw/host/hotadd-stock`, `raw/host/phase-chain4.log` |
| Read in source only: FireWire, Thunderbolt, USB4, CardBus | No live test. By the source, FireWire, Thunderbolt and CardBus controllers stay in dom0 (already tracked by the open qubes-issues#2454) | - | Audit notes, "Read in source only" | `EXP-U32/raw/notes/table-other-buses.md`, `source-review.md`, `notes-source.md` |

No finding is in a third-party or community project, so `advisories/04-community-projects/` was not needed.

## What this session changed (council rounds 9 and 10)

This session started from a clean round 8 and an unshipped `deliver/` folder. Before delivering, it checked the upstream state again and found one fact that had changed after the text was written.

1. QubesOS/qubes-core-admin-linux#255 was revised on 15 December at 11:09 UTC (GitHub snapshot of 13:08 UTC). Its one commit `42fdf229` now adds a boot hook for no-hostonly images that limits LVM to the LUKS devices named on the kernel command line, next to the hostonly copy of the devices file. The round-8 text had the 09:56 UTC state ("not in the pull request yet"). The advisory's fix state, the boot proof's "Not covered" list and one sentence of the audit notes now describe the revised pull request. They also say what each test covered. Run 1 tested the earlier hostonly-only version `696df560`, and run 2 an earlier draft driven by `rd.qubes.lvm_device=`. The current hook was tested only with a second disk, in `proofs/QubesOS__qubes-core-admin-linux__255-no-hostonly/`.
2. The emergency-shell boot of run 2 was described two ways ("while the card was still being detected" on the advisory, "before the card was detected" in the boot proof). Neither is shown by the logs, and the audit notes gave it as a cause ("depended on"), which GPT 6.3 Astra blocked in round 9. The journal shows only that the first LVM scan of that boot listed `dm-0` and `mmcblk0` together, and the verifier's note says the unlock came before `mmcblk0` settled. All three pages now state that observation: the disk was already unlocked when LVM first scanned the card, and that boot stopped in the emergency shell. The advisory's verify section says "Before the disk was unlocked" for the same reason.
3. The optional points of rounds 8 and 9 are applied. The udev proof opens with its main clause. Two long subjects and one abstract verb are rewritten. The earlier mentions of "the fix below" now name the earlier version that the boot tests used. The hook's condition is stated (it acts only when the command line names LUKS devices), and one line of the boot proof is split.
4. The clone was moved to the tracker head `dc221b98` before the edits. None of the 12 newer commits touch these paths, and the diff was byte-identical after the move.

## Decisions, and where they differ from the brief

1. Audit notes path: `docs/audits/sd-card-readers-pcie-hot-add-and-firewire-in-dom0-2026-12-14.md`, not the brief's `docs/audits/exp-u32-2026-12-14.md`. Three critics flagged the internal ID in a public path (rounds 3 and 4). The user's rules keep internal audit IDs out of public text, the tracker's other audit pages have descriptive names, and tracker files are never renamed later. Nothing linked the old path. The documentation lanes should link the new path.
2. Advisory folder `02-outside-threat-model-worth-fixing`, number 66, MEDIUM. The route through a qube is inside the Qubes security model, but the strict bar of folder 01 is not met: the reader was emulated, no card written by a qube was booted, and no real hardware was tested. The tracker's highest number in that folder is 65 (head `dc221b98`). The lanes' notes on the lab host record 66 as held by this lane: FINDINGS-EXP-U41 moved its second advisory from 66 to 69 on 15 December for that reason, and the other lanes hold 67, 68, 75 and 76. The publisher should still check the number when it applies the patch.
3. Finding 1 reuses the published proof folder instead of a second one. The changes there: one log line with an internal name replaced (`#255 draft`), and the dom0 journal of the verifier's no-hostonly boot with the draft's kernel option added (`logs/run2/nohostonly-with-option-dom0-after-boot.txt`, which the advisory cites). Also the three scripts that drove the boot arms of run 2 (`scripts/run2/run-part1d.sh`, `run-part2.sh`, `run-part2b.sh`), one paragraph on that boot, and the corrected sentence on the emergency-shell boot. The "Not covered" list now names the current hook of #255 and the earlier draft. The rest: the note that `files/module-setup.sh.p255` is an earlier version of the #255 commit, a replacement table that declares the placeholders its files already carried, a note on script versions, the reader sentence and the model line.
4. Script copies: the published copies came from a snapshot taken at 11:42 UTC on 14 December, but the arms from 11:48 UTC on ran later versions (the step logs print their output). Eight copies in three folders were replaced by the versions that ran those arms, scrubbed with the same map, and each README names the earlier forms that the stock runs used.
5. The 120-partition card: `mkcards.sh` first built a blank image of it, and the image behind the result was rebuilt by hand with one `sgdisk` call. The partition proof says so. It publishes the observation of the blank image and, copied from the finder's session record, the rebuild command with its output and the run's command line (settle timeout 900 seconds).
6. Raw files are scrubbed with one map (lab paths, host names, run names, qube names). Each README declares the map in its replacement table, and every entry of the four tables occurs in its folder's files. Everything else is byte for byte. Names with `u32`/`U32` (test programs, card images, audit-rule keys) stay and are explained on each page.
7. Fix state: dated by the GitHub snapshot of 15 December, 13:08 UTC, and describing the revised #255, instead of keeping the 09:56 UTC state (see the section above).
8. Council: the skill allows four rounds plus an arbiter. Round 5 was the arbiter round. Rounds 6 to 10 were confirmation rounds, because each answer changed the text and the delivered text must be the one a clean round judged.

## Submission state and duplicates

Nothing was queued. Finding 1 is covered by our open QubesOS/qubes-issues#11407 and our open QubesOS/qubes-core-admin-linux#255 (GitHub snapshot of 15 December, 13:08 UTC). The issue has no comments, and its text was last edited on 14 December at 23:40 UTC by the lane that owns it. The pull request has had one commit `42fdf229` since its revision of 15 December at 11:09 UTC, and no maintainer has answered since (the last comment is the coverage bot's, 11:30 UTC). Findings 2 and 3 are not security issues, so they stay in the tracker; non-security submissions are stopped since 14 December. No other tracker page covered this audit before.

## Checks

- `render_md.py --check`: 0 errors and 0 warnings on all six pages. Its first run after this session's edits warned that the new no-hostonly row of the advisory was 440 characters long; the row is now 377 characters. The changed sections were rendered at 1280 and 390 pixels, light and dark, and looked at. Earlier rounds rendered every page at desktop and phone width.
- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`: exit 0 and no FAIL on all six pages.
- Quote check: every line quoted in a code block on the pages is in the raw files. Ten of them carry a prefix there (patch lines with `+`, step commands after `PHASE_STEP <time>`) and were found by substring search. Every relative link resolves.
- Scrub check: the publisher's patterns over `proof-for-publish/`: 0 matches. A wider scan over all 152 changed files (host names and aliases, lane names, lab paths, any IPv4 address, instance IDs, EC2 host names): 0 hits.
- Test apply: see Deliverable, 0 mismatches.

## Style-check warnings, each answered

S6 on the `Models used:` line of all six pages is the only warning left. That line stays one sentence, the form D2.1 asks for and the round-4 critics asked to restore. Two W11 warnings (three identifiers in one sentence) came up on new sentences of the boot proof in this session. Both sentences were rewritten, and the warnings are gone.

## Council record (`COUNCIL/FINDINGS-EXP-U32/`)

| Round | Valid critiques | Result |
|---|---|---|
| 1 | none (Claude Opus 5.5 timed out; the round was stopped) | incomplete |
| 2 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | blocking (15) |
| 3 | Gemini 4 Neon, Claude Opus 5.5 | blocking (2) |
| 4 | GPT 6.3 Astra, Claude Opus 5.5 (Gemini 4 Neon stopped with the lane session; summary written by the author) | blocking (6) |
| 5 (arbiter) | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon; the Claude Fable 5.2 slot answered one intent line, not counted | blocking (3) |
| 6 | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | clean, non-blocking points applied |
| 7 | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | blocking (1) |
| 8 | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | clean; Neon's three optional points applied for round 9 |
| 9 | GPT 6.3 Astra, Gemini 4 Neon (Gemini 4 Carbon timed out after 900 s, not counted) | blocking (1) |
| 10 | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | clean (0 blocking); the text was not changed after it |

Every round has its `SUMMARY.md` and `RESPONSES.md`, which answers each point. The prose part of `docs.patch` is byte-identical to `round-10/inputs/docs-prose.patch`, the text the last round judged (sha256 `a7bdff8c5508efd5ab495c1d8ec8fc74e960761635942db0aca5b78827fea307` on both hosts). `PLAN.md` in the lane folder on the lab host has the options and decisions of rounds 1 to 10.

## Models used (from the transcripts)

Counts are assistant messages with content that didn't end in an error.

| Step | Model | Record |
|---|---|---|
| Finding (lane EXP-U32) | Claude Opus 5.5 (325: 220 in the final run, 105 in attempt 1), Gemini 4 Neon (16, refusal fallback) | `/srv/lanes/EXP-U32/out.jsonl`, `attempt-1/out.jsonl` |
| Verification (lane EXP-U32-ver) | Gemini 4 Neon (100) | `/srv/lanes/EXP-U32-ver/out.jsonl` |
| Workaround test, published in the finding 1 folder | Claude Fable 5.2 (16 messages between 19:55 and 20:06 UTC on 14 December, no other model) | `/srv/lanes/EXP-U32-11407-FABLE/out.jsonl` |
| Pages, proof READMEs, choice and scrub of raw files (this lane) | Claude Fable 5.2 (attempt 1: 163, 10 of them through the gateway route; attempts 2 and 3: 5), Claude Opus 5.5 (attempt 1: 86, refusal fallback; attempt 5: 161, 13 through the gateway route; this session: 87 up to the writing of this summary, no other model), Claude Fable 5.1 (attempt 4: 52) | `attempt-*/out.jsonl`, `out.jsonl` in the lane folder on aws2 |
| Corrections for rounds 9 and 10, and this summary | Claude Opus 5.5 (this session, chosen by the writer gate while Claude Fable 5.2 is constrained) | `out.jsonl` in the lane folder on aws2 |
| Council critics with a valid review | See the council record above | `COUNCIL/FINDINGS-EXP-U32/round-*/` |

No Gemini model wrote any page or README text. The `Models used:` lines of the pages carry these steps.

## Follow-ups (not done here)

1. QubesOS/qubes-issues#11407 says that the Anti Evil Maid source shows a later check that should stop the boot. It doesn't say that the check runs only from the AEM boot entry (`ConditionKernelCommandLine=aem.uuid`). A precise sentence there is an issue edit for the lane that owns #11407.
2. The documentation lanes should link advisory 66 and the audit notes from the index pages (this lane doesn't edit index pages).
3. The test systems' disk passphrase has appeared in published scripts since 14 December (`boot-u32.sh`, `boottest.sh`, `labup.sh`, and the run-2 scripts). It belongs to throwaway nested labs, and no standing system should rely on it.
4. No boot with an SD card has used the hook that #255 carries since 15 December. If a maintainer asks how the revision handles a card, the SD card arms of this audit can be run again with it.
5. Two wording points of round 10 were valid but not applied, so that the delivered text stays the one the clean round judged. They are for the next documentation refresh. First, three sentences say that a qube attached the card ("a qube could still attach, write and read the card" and "A qube could attach, mount, write, read and detach a card." in the audit notes, and "qubes could still attach the card through `qvm-block`" in the udev proof). In Qubes OS the user attaches the card to a qube from dom0, so those sentences should name the user or use the passive. Second, "The second attempt waited 30 seconds ... before it typed the passphrase" in the boot proof should name the test script as the one that waited and typed. The answers are in `round-10/RESPONSES.md`.
