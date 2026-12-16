# EXP-U33-F01-FABLE: summary, 2026-12-16 UTC

## State

The bug report mail to win-pv-devel and the QubesOS/qubes-issues ticket are written, and both pass the style checker. Neither is queued yet. council.py now stops councils after round 3 (since 16 Dec 04:37 UTC), and both items are already past that point: the mail's next round would be 9, the issue's 6. Both runners were refused at 19:31 UTC with `COUNCIL-ROUND-CAP` and exit 4, and no round folder was created. Only the orchestrator can allow another round, so the lane holds both items.

To continue, the orchestrator writes two files on aws2 and resumes the lane:

| Grant file on aws2 | What the round reviews |
| --- | --- |
| `/srv/lanes/council/EXP-U33-F01/GRANT-ROUND-9` | `work/out/mail-r9.txt`. It was revised after Tu Dinh wrote on 16 Dec that the project can't adopt patches "in any way" and wants "bug reports without a patch, ideally with a short description and a reproducer" (win-pv-devel 2026-12 msg00082). Round 8 had one valid critique, from GPT 6.3 Astra, with no blocking points. Its record says `incomplete` because it ran under the old two-critic rule. |
| `/srv/lanes/council/EXP-U33-F01-issue/GRANT-ROUND-6` | `work/out/issue-r6.md`. It answers the three blocking points of round 5 (GPT 6.3 Astra) and ends with the one-sentence disclosure. |

After the grants, run `bash run_mail_r9.sh` and then `bash run_issue_r6.sh` in `/srv/lanes/EXP-U33-F01-FABLE/work` on aws2. Both rounds are a cut pass with a reader test, and the cut text becomes the final text. Then move the two drafts from `work/queue-after-grant/` into `JUDGE-QUEUE/items/`, with the final file and its council record.

## Files

Paths are relative to `/srv/qubes-lab/runs/completion-20261212/EXP-U33-F01-FABLE` on aws.

| What | Path |
| --- | --- |
| Mail, candidate for round 9 | `work/out/mail-r9.txt` (from `mail-r9.src.txt`, sha256 `2d6639c3ed5549d1f055f475b3063d2dcc9f163ec2f993f946263e6af33a2399`) |
| Issue, candidate for round 6 | `work/out/issue-r6.md` and `work/out/issue-r6-title.txt` (from `issue-r6.src.md`, sha256 `8031c35869bea99a2f5342c9f56e8f9a22c8bb1c516324da8a8b3cb9366205c9`) |
| Main proof page, to publish | `proof-for-publish/xenproject__xenvbd__live-sector-size-memory-leak/` (README, logs, scripts, test programs, reference diff, earlier runs) |
| Driver Verifier page, to publish | `proof-for-publish/xenproject__xenvbd__sector-size-and-sg-bounds/` (the main page links it by this folder name) |
| Fix test logs | `logs/03` to `logs/12`, `build.log` and `driver-installs.log` in the main proof folder |
| Plan | `out/PLAN.md` (same as `work/out/PLAN.md`), with an update for msg00082 |
| Council answers | `work/out/RESPONSES-round-8.md` and `RESPONSES-issue-round-5.md`, also in the two round folders under `COUNCIL/` |
| Runners | `work/run_mail_r9.sh`, `work/run_issue_r6.sh` |
| Judge item drafts | `work/queue-after-grant/EXP-U33-F01-mail.json` and `EXP-U33-F01-issue.json` (made by `work/make_queue_drafts.py`) |
| Lane notes | `NOTES.md` |

The issue title is `Windows qube can leak memory to its block device provider [sec:mid]`, for the regular Bug report template. The issue goes out only after the mail is in the win-pv-devel archive: the judge replaces `UPSTREAM_ARCHIVE_URL` with that archive link and `PROOF_URL` (in both texts) with the README permalink. The mail draft supersedes the two held Gemini-written items, `EXP-U33-ver-xenvbd-sector-size-report` and `EXP-U33-xenvbd-sector-size-sg-rfc`.

## What changed this session

Tu Dinh's message msg00082 (16 Dec, 13:28 UTC) answers our xenvif mail of 14 Dec and states the project's rule for all our mails. So `mail-r9.txt` drops the sentence that pointed to `reference-change.diff` and the sentence about the missing Signed-off-by. It also takes GPT 6.3 Astra's round-8 wording for the read side ("I didn't observe writes to unrelated guest memory."), defines `trigger_bytes` the way the issue does, and cuts the Linux comparison and its footnote. It now has 1,128 words, against 1,170 before. The diff stays in the proof folder only as the definition of the test build, and its README says that it isn't a patch submission.

The issue now ends with the one-sentence disclosure that qubes-description-quality asks of issues, worded like our recent tickets QubesOS/qubes-issues#11416 and #11418. The proof page lists the model for each step.

The main proof page got three corrections, which the RESPONSES files of 15 Dec had announced but which that run never made. `trigger_bytes` is defined as the bytes of the test's own marked data, with the 512-byte example from lines 82 and 129 of log 02. The claim that Windows goes on sending 512-byte requests until it reads the capacity is gone, because the logs don't show it. The 9.1.0.301 row now says that every write and read completes at once (in log 04, each one finishes within about 2 ms).

The aws lane dir was restored at 16:54 UTC without its `.log` and `.ps1` files and without the build disk, so the proof folder there had lost most of its logs. I restored it from the aws2 copy: the 40 files are now identical in all three copies. Other lanes lost logs the same way. For example, `EXP-U33-ver/logs` keeps only 5 `.txt` and `.md` files, and its `f01-*.log` files are gone. The texts here cite only logs in this lane's proof folder.

The four halted throwaway qubes on the test host (`e2e-u33f-win`, `-win-snap`, `-blk` and `-mgmt`) were removed under `/root/e2e/LOCK`. SWAP.log has the START and END lines from 19:34:24Z to 19:34:48Z (`qvm-remove` exit 0, none left, KSM off). The build VM disk on aws was already gone after the restore, and no process of it runs. Nothing of this lane runs anywhere.

## The fix shape was tested, except its lifetime cache

The mail describes three changes in words. They keep the sector sizes from the first connect, fail a request whose blocks need more bytes than its buffer has, and bound the scatter-gather walk in release builds. A reference build with all three changes was built from `db1af4dede92` with the EWDK and run on Qubes OS 4.3.2 on real hardware, with KSM off. Its first change rereads the sizes on each connect, not once for the frontend's lifetime. In that build the 4 KiB write landed at 1 MiB and nothing leaked. The shipped driver and an unmodified rebuild leaked on the same machine. Two partial builds show what each change does. Disks that start with 4096-byte or 512-byte sectors, an online resize from 64 to 96 MiB and two runs with Driver Verifier on `xenvbd.sys` all passed. The lifetime version of the first change, which the mail proposes, wasn't built, and the mail says so. 32-bit Windows and suspend and resume weren't tested.

## Duplicate check (16 Dec, 19:15 UTC)

No duplicate. The win-pv-devel archive has 83 messages for December and 56 for November, and none is about xenvbd or the sector size. xenvbd master is still `df4cd2c55715`. On GitHub, qubes-issues has 7 hits for "xenvbd" and 8 for "sector-size windows", none about this bug. qubes-vmm-xen-windows-pvdrivers has none for "sector". Our own items for "xenvbd" are qubes-issues#11361 and pvdrivers#9, both closed. Our 3 items for "sector-size" are unrelated.

## Checker results

| Text | Check | Result |
| --- | --- | --- |
| `mail-r9.txt` | `--kind mail --repo xen-project/win-pv-drivers` | 0 failures, 1 warning |
| `issue-r6.md` | `--kind issue --repo QubesOS/qubes-issues --title "<title>"` | 0 failures, 0 warnings |
| Main proof README | `--kind issue --repo faycalbaklouti/qubes-os-security-lab` | 0 failures, 1 warning |
| Driver Verifier README | same | 0 failures, 1 warning |

Each warning is S6 on a one-line `Models used:` list. The mail keeps its disclosure on one line as in rounds 7 and 8, because the checker fails each model name on a wrapped line. The two proof pages keep their per-step model lists on one line for the same reason. The checker still reads the driver version `9.1.0.0` as a public IP address, so the issue's trace fold leaves out the two driver lines and gives their content in a note.

## Model record

These counts are assistant messages, taken from the transcripts on aws2.

| Step | Models |
| --- | --- |
| Finding (EXP-U33) | Gemini 4 Neon (222) and Gemini 4 Carbon (53); Claude Fable 5.2 (33) for orientation only |
| Verification | Claude Opus 5.5 (76) and Gemini 4 Neon (80) in EXP-U33-ver; the cross-family review EXP-U33-XFAM by Claude Opus 5.5 (52) |
| Test programs and test setup | Claude Opus 5.5 |
| Reference change, builds and test runs | Claude Fable 5.2 (this lane, attempts 1 and 2) |
| First drafts of plan, mail, issue and proof pages | Claude Fable 5.2 (attempts 1, 2 and 5; attempts 3 and 4 ended in provider errors before any edit) |
| Revisions of mail, issue, proof pages and council answers | Claude Opus 5.5 (attempts 6 to 10 and this session; the writer gate moved the lane to Opus 5.5 on 15 Dec at 10:16) |
| Internal status checks and handoffs | GPT 6.3 Astra (attempts 1, 2 and 9), with no edits to any text |
| Council critics with a valid review | Plan: GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5. Mail rounds 2 to 8: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon. Issue rounds 1 to 5: the same three. |
| No work done | Claude Fable 5.1 (attempts 6 to 8 and this session): every message ended in a provider error, with no content |

Message counts per attempt:

| Attempt | Models (assistant messages) |
| --- | --- |
| 1 | Claude Fable 5.2 90, Claude Opus 5.5 92, GPT 6.3 Astra 30 |
| 2 | Claude Fable 5.2 185, Claude Opus 5.5 49, GPT 6.3 Astra 72 |
| 3 to 5 | Claude Fable 5.2 only (47, 35 and 83) |
| 6 to 8 | Claude Opus 5.5 21, 3 and 141; Claude Fable 5.1 20, 19 and 19, all errors |
| 9 | Claude Opus 5.5 16, GPT 6.3 Astra 25 |
| 10 | Claude Opus 5.5 192 |
| This session | Claude Opus 5.5 for all work; Claude Fable 5.1 2 messages, both 404 errors |

The finding is a Gemini finding, and it was confirmed by another family: Claude Opus 5.5 verified it in EXP-U33-ver and EXP-U33-XFAM.

## Notes for the orchestrator

- Both texts were written in this writer lane, not through `prose_writer.py`. That tool arrived on 16 Dec at 03:10 UTC, when the mail had been through eight rounds and the issue through five.
- The main proof folder's `poc/` holds the image generator, the two Windows test programs, the XenStore write and the scanner, which together form the reproducer. I didn't open them this session.
- The rule conflict noted on 15 Dec (at most three rounds, against "run rounds until clean") is now settled by council.py itself: the orchestrator's grant decides.
