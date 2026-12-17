# REV-1438-MARMAREK-TEST-20261217: answer to marmarek's test question on QubesOS/qubes-linux-kernel#1438

Result: done for this resume. Round 4 of the reproducer review (council item `REV-1438-MARMAREK-TEST-20261217-REPRO`, granted by the orchestrator, the last round) came back with 4 blocking and 9 non-blocking points. All of them are fixed or kept with their reasons in `round-4/RESPONSES.md`, and each new validator check is shown to fail on the round-4 scripts. No result changed, and the reply is unchanged. The proof folder is re-staged on aws and the item's `proof_readme_sha256` is updated. The hold stays in place for the orchestrator's cross-family review (Gemini 4 Neon). Nothing was pushed or posted.

The run that made these fixes stopped before it wrote `STATUS`. The resume after it checked every change again on aws2, aws and perf3bm, and all of them held. It corrected the slips in `RESPONSES.md`: 25 synthetic runs, not 21; 65 `<TASK>` sections, not 67; the two controls, not "four network runs". It also added a sentence that every value the victim reports is checked, and added the real-folder check below. It redid the message counts in the item's model record, because the old ones (690 and 40) don't come back with a plain count. `STATUS`, this file, `NOTES.md` and `style-proof-readme.txt` are in the lane folder on aws, where the lane runner and the item's records read them, and in the lane dir on aws2.

## For the orchestrator

1. Have the fixes reviewed. The changed files and their hashes are in the last section of this file. The round-4 critique is `/srv/lanes/council/REV-1438-MARMAREK-TEST-20261217-REPRO/round-4/openai_gpt-6.3-astra.md`, the answers are `round-4/RESPONSES.md` in the same folder, and the old-versus-new evidence is `work/review/r4-old-vs-new.txt` (rerun with `python3 work/review/r4-old-vs-new.py /srv/lanes/council/REV-1438-MARMAREK-TEST-20261217-REPRO/round-4/inputs work/proof work/proof/QubesOS__qubes-linux-kernel__gnttab-deferred-test/logs` in the lane dir). A second check, `work/review/r4-reallog-check.txt` (rerun with `python3 work/review/r4-reallog-check.py`), makes the critic's changes in copies of the real run folders and of the first real `c739-1` record: the round-4 scripts accept each changed run and the new ones reject it.
2. When that review accepts, add the reviewing model to the proof page's models line (`work/proof/models.md`), run `python3 work/proof/render.py` and `bash work/proof/assemble.sh` in the lane dir, and update `proof_readme_sha256` in `JUDGE-QUEUE/items/REV-1438-MARMAREK-reply.json` on aws. The reply's disclosure names GPT 6.3 Astra as the only reviewer. Adding the new model there changes the reply text, which the reply council reviewed byte for byte, so that is your call.
3. Then delete `JUDGE-QUEUE/held/REV-1438-MARMAREK-reply.md` on aws. The item has `"priority": "maintainer"`.

## What changed in round 4

| Point | Fix | Shown by |
|---|---|---|
| Absolute warning counters | `validate_runs.py` fails a run when the end value minus the start value isn't the reported delta | selftest "start counter", "end counter"; the round-4 script accepts both |
| Settings the victim reports | pool, lead and delay on the victim's start line must equal the trial header, which must equal the required settings | selftest "victim pool", "victim lead", "victim delay" |
| Contexts of incomplete records | `check_warns.py` needs ordered, balanced stack sections and the end line last; incomplete records get "unknown: incomplete record" | selftest `no_end`, `no_task_close`, `task_twice`, `swapped`, and the critic's three mutations of the real first `c739-1` record |
| Network sentence | the page says only that qubesd was inactive and that the client recorded 12 interface removals and 12 attachments with passing connectivity checks | `qubesd=inactive` in both `run.log` files |
| Cycle numbering (non-blocking) | cycle lines numbered 1 to the end line's count; network rounds numbered 1 to the requested number | selftest "cycle numbers", "round numbers" |
| Comparison populations (non-blocking) | `check_warns.py` imports `COMPARISON` and `REQUIRED` from `validate_runs.py` | a `c739-6` folder counts as preliminary in both |
| Wording (non-blocking) | new lead, network observation in its own paragraph, scheduling sentence as a suspicion, ping sentence, argument sentence split | `work/review/r4-readme.diff` |

The new scripts print byte for byte the same output as the round-4 versions on the published logs: 24 required runs checked, 0 failed, 0 missing, and 59 plus 6 warnings, all in complete records, with the same contexts. `review/compare.py` confirms that the page quotes that output exactly.

## The question and the answer (unchanged)

marmarek, top-level comment, 2026-12-17T15:29:44Z: "Can you create a test for this? Is it reproducible easily enough to have reliable test? If so, https://github.com/QubesOS/qubes-core-admin/blob/main/qubes/tests/integ/network.py sounds like a good place for such a test."

The reply (aws `REV-1438-MARMAREK-TEST-20261217/reply.final.md`, sha256 def50b3c2276c5ecffcfc121464702afcab96f78be1fa80fdf5abdb31f7f30e7, the reply council's round-2 cut text byte for byte) says: yes, on this machine the race reproduces in about a minute without kernel changes, but not with network load, so network.py seems a poor fit. It asks one question: an integration test under qubes/tests/integ/, or the standalone reproducer. No qubes-core-admin PR was opened. The PR was unchanged at 21:31:19Z: open, head da2c23d0, only marmarek's comment, no reviews or labels (`work/logs/pr1438-r4-recheck.log`).

## Evidence (bare-metal Qubes OS 4.3.2, Xen 4.19.6, KSM off, dom0 boot ID 7824a2b8-eb42-41a8-83e8-a7c58072aefd, unchanged)

| Kernel in the qube | Grants per cycle | Result | Cycles with a timer run during the free |
|---|---|---|---|
| stock 6.18.66-2 | 8192 | 5 of 5 runs warned, 9 warnings in 280 cycles | 161 |
| stock 6.18.66-2 | 16384 | 5 of 5 runs warned, 14 warnings in 271 cycles | 269 |
| official 7.3.9-1 | 16384 | 5 of 5 runs warned, 36 warnings in 270 cycles | 263 |
| 7.3.9-104, PR head da2c23d0 (tree 0e92e566) | 16384 | 0 of 5 runs warned, 0 warnings in 271 cycles | 264 |

Network-style load (like test_111 and test_113, 6 rounds on each of 6.18.66-2 and 7.3.9-1) caused no call of `gnttab_add_deferred()` in the client. Same-boot controls show that the probes counted the control's 15,361 frees exactly.

## Checks on the final proof page (README sha256 d2efa44a7ddd3adebb47c9d09d76a1e012558c8b579e716c5e1f99a22c160b00)

- Both `--selftest` pass in the published folder under `python3 -X dev -W error`.
- style-check `--kind issue`: 0 failures, 8 warnings (`work/review/style-proof-readme.r4.txt`). The models-line warning is expected on a proof page. The 7 W11 warnings are on the qube-name safety line and the file list, which the critic said to keep. The split argument sentence no longer warns.
- `render_md.py --check`: 0 errors, 0 warnings. I looked at the desktop light and dark and the phone dark renders of the changed part.
- The staged copy on aws has the same hashes (128 files).

## Council record (every critic GPT 6.3 Astra, actual gpt-6.3-astra)

- Plan, round 1: blocking, 3 points, all accepted.
- Reply, rounds 1 and 2: clean; the final text is the round-2 cut text byte for byte.
- Reproducer and proof page, rounds 1 to 3: blocking (8, 4 and 4 points), all fixed.
- Round 4 (granted): blocking, 4 points and 9 non-blocking. All fixed or kept with reasons; not reviewed yet.

## Models (from the records)

- Claude Opus 5.5: this lane, including the round-4 fixes (lane.conf `anthropic/claude-opus-5-5 max`; family.note: Fable unavailable at each start). All 331 assistant messages in the lane's four transcripts are claude-opus-5-5: 229 on the anthropic route and 102 on ai-gateway-anthropic (`message_end` events, 22:23 UTC).
- Claude Fable 5.1: the reply draft, with two edits by Claude Opus 5.5 that reply round 2 reviewed.
- GPT 6.3 Astra: every council round.

## Test host

No trial ran in this resume. perf3bm was left clean after the trials (`/root/e2e/SWAP.log` lines 660-663, and `logs/host-package-changes.log` in the proof). Checked again at 21:44 UTC without qvm commands: same boot ID, no `e2e-r1438` or `gnttab-test` qubes or folders, and no `kernel-latest` packages.

## Follow-up outside this lane

If marmarek wants an integration test, it belongs in a new module under qubes/tests/integ/, built on the core-admin fixtures and with real failure handling. It would fail on unfixed kernels until both kernel series carry the fix.

## Changed files and hashes

On aws2, from the lane dir `/srv/lanes/REV-1438-MARMAREK-TEST-20261217` (check with `sha256sum -c`):

```text
c08a38457d0d7d7c1dbfa9389c6a3ca0e1110a8fe87dcddc4c121d4229f9574e  work/proof/validate_runs.py
17eea46785a8d127302b4186e62472648a40b4e05547fbea2c1da108849f03d5  work/proof/check_warns.py
9215225d7e466ff889c982376993c98d07c36c4af6a0288ddda62cf765332933  work/proof/README.template.md
dee8ddec30e47f60ec5bb34264a54fbb97a7f33f71f37de35a0ce904a425bf42  work/proof/netresult.md
d2efa44a7ddd3adebb47c9d09d76a1e012558c8b579e716c5e1f99a22c160b00  work/proof/README.md
8ce1c7e66bcd85f0fbdec2c283c0954a4ac4ad999765e529d0c4c770960703b6  work/proof/filelist.txt
6821731ac8cafc8bfa29564dd54f0d83112048fefe07565264a3e41f66a930be  work/review/r4-old-vs-new.py
fbb4e33aec6369034eb54b94acc3a87ffe44823d5cfd3455d672d20f89e1dd71  work/review/r4-old-vs-new.txt
64c672581403bbdb46b124a3cd74317a5b614f2822862c684abfd165738ad9bf  work/review/r4-reallog-check.py
d3f8f710e550ee7273e36afc38398c1bd833daa986bcb0525636dcf7454a6b84  work/review/r4-reallog-check.txt
f3f04484bf85965002ba6abf06282c8a3928b7ea2b0447c08a4d20e89bcb7bb5  work/review/r4-readme.diff
fae8ede08930903b57cb80f4baf9b48e68acc9a4d25380c02c5d1da2c4fc1992  work/review/style-proof-readme.r4.txt
36835065a51cfcf3c1c96f244e2fe88ed6d52e600580582e5a67c20f846ac3db  work/logs/pr1438-r4-recheck.log
5b1815586b06f8a79dd23d69aceaa327ffaf9405e7d1b2827de32508e4dd3e9c  work/queue/REV-1438-MARMAREK-reply.json
249d927892dc9f5ac23675df9cc6484c89d9ea3496d930d18d691031307cd883  work/queue/held-REV-1438-MARMAREK-reply.md
7134b2cf0aee37f7b0c5310cbdd90834b39a4a41c734d54a34ec8ee6a38d4956  work/notes.md
c3c0ecfd0eb8e19998dfc7044662bf165c5ad059fecd086f59e326859a175688  /srv/lanes/council/REV-1438-MARMAREK-TEST-20261217-REPRO/round-4/RESPONSES.md
```

The two validators and `README.md` are the same files as `scripts/validate_runs.py`, `scripts/check_warns.py` and `README.md` in the proof folder.

On aws, from `/srv/qubes-lab/runs/completion-20261212`:

```text
5b1815586b06f8a79dd23d69aceaa327ffaf9405e7d1b2827de32508e4dd3e9c  JUDGE-QUEUE/items/REV-1438-MARMAREK-reply.json
249d927892dc9f5ac23675df9cc6484c89d9ea3496d930d18d691031307cd883  JUDGE-QUEUE/held/REV-1438-MARMAREK-reply.md
7134b2cf0aee37f7b0c5310cbdd90834b39a4a41c734d54a34ec8ee6a38d4956  REV-1438-MARMAREK-TEST-20261217/NOTES.md
fae8ede08930903b57cb80f4baf9b48e68acc9a4d25380c02c5d1da2c4fc1992  REV-1438-MARMAREK-TEST-20261217/style-proof-readme.txt
```

The proof folder `REV-1438-MARMAREK-TEST-20261217/proof-for-publish/QubesOS__qubes-linux-kernel__gnttab-deferred-test` on aws has 128 files, the same as on aws2. `find . -type f -print0 | xargs -0 sha256sum | LC_ALL=C sort -k2 | sha256sum` in it gives 678d834d25ae6a413dbc71f8a966723a97ced99688b8773f35dace27ab815f04. In round 4, `README.md`, `scripts/validate_runs.py` and `scripts/check_warns.py` changed in it.
