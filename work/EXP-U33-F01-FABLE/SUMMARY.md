# EXP-U33-F01-FABLE: summary, 2026-12-16 UTC

## State

Both items are queued. The bug report mail to win-pv-devel is `JUDGE-QUEUE/items/EXP-U33-F01-mail.json`. The QubesOS/qubes-issues ticket is `JUDGE-QUEUE/items/EXP-U33-F01-issue.json`, and the judge posts it only after the mail is in the win-pv-devel archive.

The orchestrator granted one final round for each text on 16 Dec at 19:44 UTC. Both came back clean at about 19:50 UTC: mail round 9 and issue round 6 each applied 8 cuts, and the reader test (GPT 6.3 Astra) left 0 open points. The final texts are the cut texts with one fix each, because each cut tripped the style checker on a phrase the reviewed input had passed with:

| Text | Change to the cut text | Why |
| --- | --- | --- |
| Mail | line 10 says `xenvbd version <version>` again, where the cut had `xenvbd <public-ip>` | Without the word "version", the checker reads the driver version as a public IP address (FAIL). |
| Issue | the last Brief summary sentence is back to the reviewed wording, "I tested this on Windows 11: one 4 KiB write reached the qube that provides the disk ..." | The cut wording dropped the words the security-grounds rule looks for ("what was shown": FAIL). |

Neither change adds content: both restore input wording that the council had already reviewed.

## Files

Paths are relative to `/srv/qubes-lab/runs/completion-20261212/EXP-U33-F01-FABLE` on aws.

| What | Path |
| --- | --- |
| Mail, final | `work/out/mail-final.txt`, sha256 `98469bf90b16bfbf6a4172d51a7b1f214f99bf97e92c6b4f447178fbc8e18c41` (council record `COUNCIL/EXP-U33-F01/round-9`) |
| Issue, final | `work/out/issue-final.md`, sha256 `a46c5b4d857e22ec4e7fc5a1f2496f8840f6093feca7cb49425fb5151be770ca`, and `work/out/issue-final-title.txt` (council record `COUNCIL/EXP-U33-F01-issue/round-6`) |
| Round inputs | `work/out/mail-r9.txt` and `work/out/issue-r6.md` |
| Main proof page, to publish | `proof-for-publish/xenproject__xenvbd__live-sector-size-memory-leak/` (README, logs, scripts, test programs, reference diff, earlier runs) |
| Driver Verifier page, to publish | `proof-for-publish/xenproject__xenvbd__sector-size-and-sg-bounds/` (the main page links it by this folder name) |
| Fix test logs | `logs/03` to `logs/12`, `build.log` and `driver-installs.log` in the main proof folder |
| Plan | `out/PLAN.md` (same as `work/out/PLAN.md`), with an update for msg00082 |
| Council answers | `work/out/RESPONSES-round-8.md` and `RESPONSES-issue-round-5.md`, also in the two round folders under `COUNCIL/` |
| Runners | `work/run_mail_r9.sh`, `work/run_issue_r6.sh` (round logs in `work/out/council-mail-r9.log` and `council-issue-r6.log` on aws2) |
| Judge items | `JUDGE-QUEUE/items/EXP-U33-F01-mail.json` and `EXP-U33-F01-issue.json` |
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

## Duplicate check (16 Dec, 19:15 UTC, repeated at 19:50 UTC before queuing)

No duplicate. The repeat found no thread about xenvbd, sector size or scatter-gather in the win-pv-devel archive for November or December. qubes-issues has nothing for "xenvbd sector" and nothing new for "sector-size" or "xenvbd". qubes-vmm-xen-windows-pvdrivers still has no hit for "sector". In `submissions.md` the only xenvbd item is qubes-issues#11361 (closed, about something else). In the judge queue, the only other xenvbd items are the two held Gemini-written items that these replace. The first check found: The win-pv-devel archive has 83 messages for December and 56 for November, and none is about xenvbd or the sector size. xenvbd master is still `df4cd2c55715`. On GitHub, qubes-issues has 7 hits for "xenvbd" and 8 for "sector-size windows", none about this bug. qubes-vmm-xen-windows-pvdrivers has none for "sector". Our own items for "xenvbd" are qubes-issues#11361 and pvdrivers#9, both closed. Our 3 items for "sector-size" are unrelated.

## Checker results

| Text | Check | Result |
| --- | --- | --- |
| `mail-final.txt` | `--kind mail` | 0 failures, 1 warning |
| `issue-final.md` | `--kind issue --repo QubesOS/qubes-issues --title "<title>"` | 0 failures, 0 warnings |
| Main proof README | `--kind issue --repo faycalbaklouti/qubes-os-security-lab` | 0 failures, 1 warning |
| Driver Verifier README | same | 0 failures, 1 warning |

Each warning is S6 on a one-line `Models used:` list. The mail keeps its disclosure on one line as in rounds 7 and 8, because the checker fails each model name on a wrapped line. The two proof pages keep their per-step model lists on one line for the same reason. The checker still reads the driver version `<public-ip>` as a public IP address, so the issue's trace fold leaves out the two driver lines and gives their content in a note.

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
| Council critics with a valid review | Plan: GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5. Mail rounds 2 to 8: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon. Issue rounds 1 to 5: the same three. Mail round 9 and issue round 6 (cut pass and reader test): GPT 6.3 Astra. |
| Final rounds, checks, the two restored phrases and queuing (16 Dec, 19:44 to 19:55 UTC) | Claude Opus 5.5 (the session fell back from Claude Fable 5.1 through two provider errors before its first reply) |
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

## Hold fix of 16 Dec, 21:05 UTC (issue item, POSTJUDGE-20261216-2035-1)

The pre-judge held the issue because its trace fold quoted the whole write-phase log. Following the orchestrator decision of 20:56 UTC, the fold now quotes 20 lines of the published `logs/02-shipped-driver.log` (proof commit c37a852) unchanged: the run header with versions and KSM off, the initial 512-byte sector size, the sector-size change made from inside the storage qube, the 4 KiB write Windows reports as successful, and the scan lines showing 32 KiB at 8 MiB with a page of the other process's buffer. Every omitted range is marked with its line numbers, and the fold links the complete log. Dropped: the base64 PowerShell lines, console banners, victim-pass lines, the other writes, the `secret_at` list and the read phase. The two driver version lines are summarised in an omission marker, because style-check reads `ver=<public-ip>` as an IP address. The paragraph that explained the old fold was removed with it. The body went from 18,132 to 7,021 bytes. Nothing else changed: the title, the template, the other sections and the filled-in links (archive msg00083, proof commit c37a852) are as before.

One cut-only council round was run (round 7, recorded in `COUNCIL/EXP-U33-F01-issue/round-7`; `GRANT-ROUND-7` there quotes the decision). GPT 6.3 Astra did the cut pass (3 cuts to the fold header) and the reader test (0 open points), and the result was clean. The final text is the cut text byte for byte: `work/out/issue-final.md`, sha256 `1086dfcac6bb77d2b9055af1af4d8e46465b21edd756da17a7f3bb008e5251e7`. style-check `--kind issue --repo QubesOS/qubes-issues --title "Windows qube can leak memory to its block device provider [sec:mid]"` gave 0 failures and 0 warnings. The answers are in `work/out/RESPONSES-issue-round-7.md`. The previous body and item are kept as `*.prev-holdfix`. The item file `JUDGE-QUEUE/items/EXP-U33-F01-issue.json` was updated in place (sha256, council round 7, `council_final`, notes and `models_holdfix`). Before this, I checked that the issue isn't posted yet: an anonymous search on qubes-issues by our account finds only #11361. The mail item was not touched.

Models for this step: Claude Opus 5.5 did the fold cut, the checks and the item update. GPT 6.3 Astra was the council cut pass and reader.
