# FINDINGS-EXP-U56: the EXP-U56 audit results for the public tracker

`docs.patch` publishes every result of the EXP-U56 audit (Xen 4.19.6 to 4.22.0 on the paths that qubes and stub domains reach) and of its second reading EXP-U56-ver. It contains advisory 79 for the FRED finding, the audit page `docs/audits/exp-u56-2026-12-15.md` with every other result, and five proof folders built from the raw logs. It adds 761 new files and changes no existing file. It applies cleanly to the base `0a6f3771ae9c` (BASE.txt) and to the tracker head `0b6d415f71c9` of 16 Dec ~00:40 UTC, both checked with `git apply --cached --check` on a temporary index.

| Item | Value |
|---|---|
| `docs.patch` | 3,165,484 bytes, sha256 `c5f84c0d52e23baa5d79ae9afcc707280c74c223e7625c1bf0f581afbdc6246d` |
| Files | 761, all new (FILES.txt) |
| Council | 3 prose rounds, all `RESULT: clean` (`COUNCIL/FINDINGS-EXP-U56/round-{1,2,3}/`, each with RESPONSES.md) |

## For the publisher

- **The F01 proof folder is in this patch.** `proofs/xen__x86-fred-eretu-event-leak/` is the folder that `JUDGE-QUEUE/items/EXP-U56-F01-WRITER-A2.json` names as its proof. Its 298 files are byte-identical to `EXP-U56-F01-WRITER-A2/proof-for-publish/xen__x86-fred-eretu-event-leak/` (sha256 of every file compared; README `9116687215bc...`, the hash in the queue item). I included it because that item is held: new submissions are paused (`JUDGE-QUEUE/held/EXP-U56-F01-WRITER-A2.md`), so the folder might stay unpublished while the advisory links it. Publishing a proof in our own tracker is not a submission. When the item is released, `publish_and_push.py --name xen__x86-fred-eretu-event-leak` finds the folder unchanged and prints its permalink. It then only adds the row to `proofs/README.md`, which this patch leaves alone. If the orchestrator prefers the A2 item to publish it, drop those 298 files from the patch and apply the rest with or after that publish.
- **Keep trailing whitespace.** `git apply` warns about 8,739 lines with trailing tabs or spaces. They are verbatim TSV rows and logs. Don't use `--whitespace=fix`. The default applies them unchanged, as the byte comparison above showed.
- No README, index or existing page was edited; the documentation lanes add the links.
- **Advisory number 79.** While this lane worked, 77 went to another advisory at the tracker head (`77-LOW-xen-r43-lazy-fpu-avx-activity-between-qubes.md`), and 78 is in the pending patch of FINDINGS-EXP-11352-ORDER. So after the council rounds I renamed this advisory from 77 to 79, changing only the file name and its five links and mentions. 79 was free at head `0b6d415f71c9` and in every other lane's docs.patch at ~00:40 UTC. If another patch takes 79 first, rename the file and replace `79-LOW-UPSTREAM-xen-422` and "advisory 79" in the four pages and the ledger that name it.
- Link check: `render_md.py --check` gives 0 errors and 0 warnings on the six pages and on the F01 README. Every link resolves inside the patch.

## Files

| Path | What it is |
|---|---|
| `advisories/02-outside-threat-model-worth-fixing/79-LOW-UPSTREAM-xen-422-fred-page-fault-address-leak.md` | the FRED advisory, `sec:low`: four grounds first, impact, check, workaround, verify, fix state, what wasn't shown, evidence |
| `docs/audits/exp-u56-2026-12-15.md` | audit page: findings with verdict, rating and placement; duplicates; narrowed claims; scope; method; clean checks; gaps |
| `proofs/xen__x86-fred-eretu-event-leak/` | the F01 proof (EXP-U56-F01-WRITER-A2's folder, unchanged) |
| `proofs/xenproject__xen__4.22-fuzzing-emulator-and-cpu-policy/` | fuzzing record with the N03 harness leak: logs, scripts, statistics, triage, artifacts as `xxd` dumps |
| `proofs/xenproject__xen__4.22-xtf-runs/` | XTF on the R4.3 and R4.4 systems, and the 39 PV64 tests with FRED on and off in Bochs |
| `proofs/xenproject__xen__4.22-guest-reachable-source-review/` | source review: the per-file ledger, scope lists, the second reading's output; N01 and N04 sections |
| `proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/stable-4.22-comparison-2026-12-15/` | N02, as a dated subfolder of the existing rdevel proof folder |

## Each finding

| ID | Page | Verdict | Rating | Sources |
|---|---|---|---|---|
| F01, FRED: a #PF on ERETU gives a PV guest stale event data of another domain | advisory 79; audit page | confirmed by the verifier with its own builds and extended to dom0 as the victim and to staging 3ddf525d3708; emulator only | `sec:low`, the tag of A2's item | EXP-U56 `findings.json`, `finding-01/report.md`, `finding-01/poc/BUILD.txt`; EXP-U56-ver `SUMMARY.md`, `logs/bochs-runs/matrix.log`, `logs/bochs-runs/dom0v2.log`, `logs/source/source-audit.txt`; the F01 proof README and logs; excerpt lines checked verbatim against the serial log |
| N01, the EPT `r_pw` setting grants paging-write regardless of the p2m type | source review, EPT section | confirmed by both readings; not reachable in Qubes | `bug:low`, stays in the tracker | `notes/tracker-note-ept-paging-write.md`, `notes/covered-clean-table.md`, the verifier's source audit, `xtf-results/u56x/vmx-features.txt`; lines 69, 83, 152 and 159-160 of `p2m-ept.c` at RELEASE-4.22.0 rechecked in xen.git, `SUPPORT.md` statuses too |
| N02, the R4.4 development Xen lacks 4.22.1 and five later fixes | N02 subfolder | confirmed by both readings | `bug:low`, stays in the tracker | `notes/tracker-note-rdevel-xen-4.22.md`, `src/logs/stable-4.22-*`, `fixes-new-code.tsv`; qubes-vmm-xen `main` 9b0525d (clone fetched 23:19 UTC); release position, commit dates and `Fixes:` tags against RELEASE-4.19.6 rechecked in xen.git |
| N03, the CPU-policy fuzz harness leaks 48 bytes per call | fuzzing record, leak section | confirmed by LeakSanitizer and by the verifier | `bug:low`, stays in the tracker | `fuzz/triage/oom/`, `fuzz/stats*`, `fuzz-pack.tgz`; `afl-policy-fuzzer.c` lines 25 and 86 rechecked in 4.19.6 and 4.22.0 |
| N04, the multicall continuation cuts the remaining count to 32 bits | source review, multicall section | confirmed by both readings | `bug:low`, stays in the tracker | ledger row of `common/multicall.c`, the verifier's source audit; `multicall.c:124` and `hypercall.c:18` rechecked in xen.git |
| D01 to D04, duplicates | audit page, second table | confirmed duplicates by the verifier | as the earlier records | the stime2tsc proof, `verification/xen-recheck-2026-12-12/xsa-542-551-mapping.md`, the rdevel proof folder |

The audit page also lists the claims that were narrowed or dropped (fuzzing timeouts, the four PV64 tests that fail without FRED too, the dom0-only 8259 restore case, the VMX `HOST_CR0` case) and the checks that found no problem.

The verifier changed no verdict of the finder, and the audit page says so. Where a lane record disagreed with the raw data, the pages follow the raw data:

- The finder's review log places 161ee09903 (SVM vNMI) after 4.22.1; the branch's commit list has it in 4.22.1.
- The first fuzzing segment lasted 1,921 to 1,959 s by the logs, not 1,925 to 1,960 s.
- The XTF skips split 23 and 4 by their output, not 22 and 5.
- Lazy FPU removal (511ab162ef) first shipped in 4.22.0.
- `stable-4.22` 0de4c39a865c was committed on 11 December; 23 November is its author date.
- The review covered the guest-reachable areas that `changed-functions.py` selects, not every changed file that Qubes builds; 36 of its 194 files turned out not reachable.

## Checks

- `style-check --kind issue`: 0 failures on all six pages. The one warning left on five of them is S6 on the `Models used:` line, which stays one sentence on one line in the tracker's form. Every other warning was fixed (identifier density, double parentheticals, a code name in a lead, a long sentence, a semicolon, one internal-vocabulary FAIL about KSM and one model-name FAIL on the audit page).
- `render_md.py`: 0 errors and 0 warnings on all six pages. I looked at the desktop and phone screenshots of the audit page and the advisory. The four-column findings table scrolls sideways on a phone, as on the 14 Dec audit pages, and the verbatim log line in the advisory's excerpt scrolls.
- Scan of all 761 files: no lab host name, IP address, instance ID, lane ID, lab path, boot ID, mail address or secret. In the four new folders the host name became `emulation-host`, boot IDs `<removed>`, lab paths `/work`, and the XTF domain prefix `xtf-test`. The ledger got three label replacements, which its README lists.
- Council (cut pass and reader test, `council.py --kind prose`, author `anthropic/claude-opus-5-5`, on the prose part of the patch, the six pages as a diff; the other files are verbatim logs and scripts):

| Round | Critic, cut / reader | Cuts | Reader | Result |
|---|---|---|---|---|
| 1 | GPT 6.3 Astra / GPT 6.3 Astra | 38 applied | lead restated, 0 gaps | clean |
| 2 | GPT 6.3 Astra / GPT 6.3 Astra | 37 applied | lead restated, 0 gaps | clean |
| 3 | GPT 6.3 Astra / GPT 6.3 Astra | 36 applied | lead restated, 0 gaps | clean |

Each round's RESPONSES.md answers every cut, every question of the reader and every sentence it skipped. After round 3, the last one allowed, I only fixed two spacing and pronoun slips, corrected the model lines' "review by" to the critic that actually ran, and changed the advisory's number from 77 to 79. The round records quote the old number.

## Model record

| Step | Model |
|---|---|
| reading the lane records and raw logs; checks against xen.git and the transcripts; scrub and assembly scripts; all page text; this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`). For part of the session the same model ran through the `ai-gateway-anthropic` route after a provider failure (NOTES.md has both switch times). Fable 5.2 was unavailable at the start, so the writer gate chose Opus 5.5 (`family.note`). |
| council, all three rounds, cut pass and reader | GPT 6.3 Astra (`openai/gpt-6.3-astra`) |
| finding, source review, fuzzing, XTF and Bochs runs (EXP-U56) | Claude Opus 5.5: 489 messages in attempt 1 and 95 in the second session (`message_end` events in `/srv/lanes/EXP-U56/{attempt-1/,}out.jsonl`); 13 messages by Gemini 4 Neon (the log recheck, a refusal fallback); 11 error-only messages with no content |
| verification and the dom0 test (EXP-U56-ver) | Gemini 4 Neon 55 and Gemini 4 Carbon 31 messages, 2 error-only Claude Opus 5.5 messages (`/srv/lanes/EXP-U56-ver/out.jsonl`). Both Gemini models ran commands for each check that the pages attribute to them (XTF comparison, fuzzing triage, N01 to N04). |
| F01 proof README (included unchanged) | Claude Opus 5.5, in EXP-U56-F01-WRITER and EXP-U56-F01-WRITER-A2; its own model line names its reviewers |

So the finding and the verification come from two families. The advisory's model line reads: `Models used: finding, tests and emulator runs by Claude Opus 5.5, log recheck by Gemini 4 Neon, verification and the dom0 test by Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5, review by GPT 6.3 Astra.`

## Duplicate check

No tracker page covered EXP-U56 before this patch: a search for `eretu` and `EXP-U56` found only files under `work/`, which mirrors lab data and isn't linked from public pages. `docs/submissions.md` (20:54 UTC) and the GitHub snapshot (22:47 UTC) have no FRED or Xen 4.22 item. The FRED report itself is A2's held queue item, and this patch only carries its proof folder. N02 extends the existing rdevel proof folder instead of making a second one, and D01 to D04 link the existing records. Nothing was queued.

## Notes

- skills loaded: qubes-description-quality, qubes-code-quality, clear-human-communication, qubes-submission-council at 22:5x UTC on 15 Dec; noted again after each route switch, with no compaction (NOTES.md).
- Lane files on the lab host: `docs.patch`, `BASE.txt`, `FILES.txt`, `SUMMARY.md`, `PLAN.md`, `NOTES.md`, `STATUS`.
- Cleanup: the tracker clone, the render output and the scratch scripts on this host are deleted, and so are the staging files and the assembly script on the lab host.
