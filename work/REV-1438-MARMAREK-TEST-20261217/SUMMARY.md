# REV-1438-MARMAREK-TEST-20261217: proof page models fix (resume of 23:16 UTC)

The post judge held the reply because the proof page's Models section left out the Gemini 4 Neon check of the reproducer's round-4 fixes. That check is now on the page, the reply carries PROOF_URL again, and the item points at the local proof folder, so the pipeline republishes the page and fills the new permalink. No result, number or other text changed.

1. Models section: one sentence was added in the section's existing form, in `work/proof/models.md`, and the page was re-rendered with `render.py`. The new sentence reads "Gemini 4 Neon for a separate check of the fixes made after the last review round, in a review session of its own. All 17 of its messages came from Gemini 4 Neon, and its verdict was accept." A diff against the old README shows only line 230 changed. The lane ID (REV-1438-FIXCHECK-20261217) is described in words instead of being named: `assemble.sh`'s scrub gate rejects `REV-1438` on a public page, and the rules keep internal IDs out of public text. The item's `models.review` still names the lane. The first wording of the sentence got an S6 long-sentence warning, so it was split.
2. Reply: the de604902 permalink was replaced with `PROOF_URL`. A diff shows this one change on line 7, and the text before the period is unchanged. The filled copy is kept as `reply.final.md.filled-f47fcced` on aws.
3. Item: `proof` points at the local folder again. `body_sha256` and `proof_readme_sha256` are updated, and `priority` is still `maintainer`. `proof_placeholders_replaced` (the old filled hash f47fcced) was removed, because the body has the placeholder again and the pipeline records the next fill. The previous item is kept as `item.prev-proofurl.json` in the aws lane folder. No hold file exists for the item, the same as before.
4. Re-staged with `assemble.sh`: it holds 128 files, and only `README.md` differs from the staged copy before this change, checked by diffing per-file sha256 lists on aws.
5. style-check: the README (`--kind issue`) has 0 failures and 8 warnings, the same set as in round 4 (`work/review/style-proof-readme.r5.txt`). The reply (`--kind reply --repo QubesOS/qubes-linux-kernel`) has 0 failures and 1 warning, the S6 warning the judge already accepted (`work/review/style-reply-final-r4.txt`). These changes are mechanical and factual, so no council round ran.

Hashes:

    ce618c352e77f65f863bb7d829c55877698a4e4f7a9f38f13266d523abba2a9b  aws /srv/qubes-lab/runs/completion-20261212/REV-1438-MARMAREK-TEST-20261217/reply.final.md
    732725285efd6c43acff576023a5f1e4c4299ea3193c21a2c921d31ef260d5ac  aws proof-for-publish/.../README.md (= aws2 work/proof/README.md)
    04d5b48533906365662b6abf332c4bcc4a7eb5ceb5892d72380321d5eed877b7  aws JUDGE-QUEUE/items/REV-1438-MARMAREK-reply.json
    d0cd9e6f58a6f093858e4ca180e0a2d1bcd226a5a5d612b01c8ca27715d769cd  aws proof folder per-file sha256 list (find | sha256sum | sort -k2 | sha256sum)

Changed files: aws2 `work/proof/models.md`, `work/proof/README.md`, `work/proof/filelist.txt` (rewritten, same content), `work/texts/reply.final.r4.md`, `work/review/r1438-placeholder.py`, `work/review/style-proof-readme.r5.txt`, `work/review/style-reply-final-r4.txt`. aws: `reply.final.md`, the item, the proof folder's `README.md`, `style-proof-readme.txt`, `style-reply.txt`, `SUMMARY.md` and `STATUS`. Nothing was pushed or posted, no trial ran, and no VM was started.

---

# REV-1438-MARMAREK-TEST-20261217: answer to marmarek's test question on QubesOS/qubes-linux-kernel#1438

## Post-judge fixes (2026-12-17, after POSTJUDGE-20261217-2247-1)

The post judge held the reply for two points, both in its text. Both are fixed, and nothing else changed.

1. Paragraph 2 said "At teardown the backend no longer mapped any grants, so netfront deferred none." as if it were observed. It now reads: "netfront defers only grants the backend still maps at teardown. The code suggests none were, but I didn't trace that." The observation before it ("The client never called `gnttab_add_deferred()`.") stays.
2. The disclosure now ends "reviewed by GPT 6.3 Astra, reproducer fixes checked by Gemini 4 Neon)." Gemini 4 Neon is confirmed from the fix-check lane's transcript: 17 of 17 assistant messages were gemini/gemini-4-neon, and the verdict was accept. The item's `models.review` names it, and reply round 3 is in `council.rounds`.

Reply council round 3 (cut and reader, GPT 6.3 Astra) came back clean. I took the cut on the changed sentence. I didn't take the other three, which reword sentences the judge passed (reasons in round-3/RESPONSES.md). style-check `--kind reply` found 0 failures and 1 warning, the S6 long sentence the judge already accepted. The final body differs from the judged e7bd7112 only in those two lines.

On aws, `REV-1438-MARMAREK-TEST-20261217/reply.final.md` is now sha256 f47fcceda62f82cbad3f7eea76c9f51ea3aaf03a6570ac70b65bc2ed578b557a (the old text is kept as `reply.final.md.judged-e7bd7112`). The item `JUDGE-QUEUE/items/REV-1438-MARMAREK-reply.json` is sha256 470a87b00eae6cfdb96086a8e78a93fd99979598431d7ad93b2c2ef32290e4a2, with `body_sha256` and `proof_placeholders_replaced` set to the new hash, `priority` still `maintainer`, and `proof_readme_sha256` unchanged at d2efa44a. The proof page didn't change. Its models line still names only GPT 6.3 Astra as reviewer. The judge didn't ask for that change, and the brief said to change nothing else, so it's left to the orchestrator. No hold file exists for this item now. Nothing was pushed or posted.

Changed files (aws2, relative to the lane dir):

```text
f47fcceda62f82cbad3f7eea76c9f51ea3aaf03a6570ac70b65bc2ed578b557a  work/texts/reply.final.r3.md
0de67d3c046896f82fcea7ded6b9e54dc0edfc37aa560aaf487fb29f789d6491  work/texts/reply.r3.md
6b3abc3398457345ee18cadc55ee0789f9101ba0d48bb532e1768ea9dfa64223  work/texts/facts-reply.r3.md
e7bd711283cea392b745e5bffcb6f1622e8e584a48ccb49efe43ead538031928  work/texts/reply.judged-e7bd7112.md
911264b6d32846c5bfd5be25aa0db506fca6a4384008c770d5fa61518c5f52b3  work/review/run-reply-r3.sh
17f3fc059ca9898afcac4346f179d9bd8c7dc35714114e5aef10b01d8cad5ed9  work/review/style-reply-final-r3.txt
63cbff5762b5dc1921e5dd7be255c85c7e0eb03c0ce6530f41fb1f148915acbf  work/queue/update-item-r3.py
f10bfc4c30d1ce7f6af27aff0bdc965a45cdd3356eed72b9e46474c9e41d7de7  work/queue/fix-quote-r3.py
470a87b00eae6cfdb96086a8e78a93fd99979598431d7ad93b2c2ef32290e4a2  work/queue/REV-1438-MARMAREK-reply.json
ba3da665b2830d9329baecb5710b8156a9fd91a356c6a5c2b9dc3d6cf74e0c8c  /srv/lanes/council/REV-1438-MARMAREK-TEST-20261217-REPLY/round-3/RESPONSES.md
```

## Earlier rounds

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
