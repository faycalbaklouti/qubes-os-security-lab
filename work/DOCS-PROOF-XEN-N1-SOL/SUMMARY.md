# Xen HVM MTRR proof handoff

The candidate adds `proofs/xenproject__xen__hvm-mtrr-save-slot0/README.md` and six logs under its `xen-hvm-mtrr-save-1/` subdirectory. Round 4 changed only the closing disclosure: it names Claude Opus 5.5 for the original live tests, GPT 6.2 Sol for the page and evidence checks, and Gemini 4 Neon for the prose review. These are the same roles shown in the model table. The shared proof path, its links, the held RFC, and the mail remain unchanged. Nothing was committed, queued, or published.

## Evidence

- The stock debug guest read slot 0's base and mask back in every slot. The patched debug guest read back all eight original values. The decisive lines in the README match the corresponding logs byte for byte and stay in source order.
- The shared proof summary groups debug and release together. The new page distinguishes them: the patched release `xen-hvmctx` dumps match, but neither the run log nor the serial log contains the post-restore guest verdict. The XTF hvm64 selftest succeeds on all three builds. The patched debug run also logs a QMP connection reset.
- The pinned shared README and the copied run and serial logs establish Xen 4.23-unstable at `fd1959f8f6f5`, GCC 13.3.0, and a nested KVM run with an Ubuntu 24.04 control domain on Linux `6.8.0-147-generic`. KSM was on in the outer host and off in the control domain.
- The N1 section of `XEN-DEVEL-PLAN-FIX2-SOL/REPORTS.md`, `XEN-DEVEL-PLAN-REV3-20261222/REVIEW.md`, and `XEN-DEVEL-N1-MAIL-SOL/{NOTES,SUMMARY}.md` support the first affected release and the source-only checks of stable branches. No new Xen runs, migration tests, bare-metal tests, or Qubes OS package tests were performed.
- The original README, run script, guest test and logs were read from the proof at `7aa9765817721365bdbc62be77855b9d8e049244`. The six added logs total 237,150 bytes and have the same Git blob IDs as at that commit. Log attribution comes from the pinned proof; kit attribution comes from `JUDGE-QUEUE/held/XKe2e2-xen-xen-hvm-mtrr-save.md`. The original finding and initial fix author model are not recorded in those sources.
- `docs/submissions.md`, `GITHUB-SNAPSHOT/INDEX.json`, the active/claimed/done/held queue, and `advisories/retracted/` showed no submitted copy or retraction for this finding. The older RFC manifest is still held. This patch neither reopens it nor authorizes a mail.

## Checks

- Round 4 `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 failures, 0 warnings. There is no issue title to check. The checker reports the passive description of the historical source checks as information only.
- Round 4 `render_md.py --check`: 0 errors, 0 warnings. Inspected desktop (1280 px) and phone (390 px), light and dark, with folds closed and open. Neither the phone page nor its model table scrolls sideways. Long trace lines scroll inside their code blocks. The before renders show the unchanged shared page, since the new path did not exist.
- Ran the mail style checker with just the old and the proposed proof paths in otherwise identical placeholder URLs. The old path triggers `FAIL internal` for `e2e-2026-12-12`; the date-free path passes. This is a path check, not a mail review or a claim that the new URL is live.
- Round 4 `git diff --cached --check` and `git apply --cached --check --whitespace=error` passed. Applied `docs.patch` to a fresh disposable index at the recorded base and verified all seven additions in `FILES.txt`. Every log blob matches the original pinned proof, and every selected trace line matches its source log in order. The log hunks are identical to those from round 2. Git binary hunks retain the original CRLF and trailing spaces without changing tracked attributes. A read-only `git apply --check --whitespace=error` also passed on the lab tracker. None of the seven paths is ignored.
- `BASE.txt` records the lab tracker commit used for the original candidate. The ordinary and shallow clones hit missing objects in the lab's partial clone; a filtered clone stalled. For round 4 the private checkout was seeded directly from the same base commit and trees. The lab checkout was read only.

Skills loaded on 2026-12-22 UTC: `clear-human-communication`, `qubes-code-quality`, `qubes-description-quality`, and `qubes-submission-council`. Read `qubes-code-quality/references/repos/xen.md` at 13:27 UTC; no tracker-specific repo guide was present in the code skill.

## Council

Round 1 timed out at the monitor deadline. On retry, Gemini 4 Neon returned five plan-specific blockers and selected the standalone page. The revised plan and round 1 responses record the choices and the checks that address them.

Round 2 reviewed the combined patch with Gemini 4 Neon. Result: clean, no edits, zero open reader points. The round 2 patch SHA-256 is `185e298dc6959da04357b2f98fc88f8ec6354f56230b1bfd39774e70f9b68848`.

Round 3 rechecked the revised plan against the reviewed page. Gemini 4 Neon confirmed the standalone approach but blocked the handoff because the closing sentence did not repeat the writer and reviewer named in the table. The orchestrator granted one final prose round to fix that sentence. The round 4 patch SHA-256 is `4eef0418e37ba00db09ae28ac1db3bdcaa9f7ad3c65c4720eb3f893e44766dae`.

Round 4 reviewed the regenerated `docs.patch` as `prose`. Gemini 4 Neon made no edits and the reader gate found zero open points: `RESULT: clean`. The council's input matches the handoff patch byte for byte. The round 4 `RESPONSES.md` records the limits raised by the reader. No further patch edits followed review.

## Model record

| Step | Model or evidence |
| --- | --- |
| Original finding and initial fix | Not recorded in the pinned proof or held record |
| Original kit and kit review | Gemini 4 Carbon and Claude Opus 5.5 prepared the kits; Gemini 4 Carbon reviewed |
| Original live tests | Claude Opus 5.5, per the pinned shared proof |
| Later report plan and source checks | GPT 6.3 Astra; independently reviewed by Gemini 4 Neon in the REV3 record |
| N1 mail-plan evidence check | GPT 6.2 Sol; Gemini 4 Neon reviewed the prior mail plan |
| Dedicated proof text, evidence checks, and render verification | `openai/gpt-6.2-sol` |
| Dedicated proof plan and text reviews | Gemini 4 Neon, confirmed by council actual-model record and the successful prose cut/reader gates |
