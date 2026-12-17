# FINDINGS-EXP-U33: EXP-U33 results for the public tracker

`docs.patch` adds the EXP-U33 audit (Windows qubes: Xen PV drivers, Qubes Windows Tools, QWT-NG) to the tracker. It has one advisory for the one security finding, an audit notes page with all eleven items, their verdicts and reasons, and three proof folders with scrubbed raw logs and scripts. Nothing was pushed, posted, mailed or queued.

This is the state after the tenth run of the lane, which started at 14:36 UTC on 15 December 2026. The writer gate started it on Claude Opus 5.5 because Claude Fable 5.2 and Claude Fable 5.1 did not answer, which the 15 December writer rule allows.

## Deliverables (lab host `R/FINDINGS-EXP-U33/`)

| File | Content |
|---|---|
| `docs.patch` | `git diff --abbrev=8` of the tracker clone after `git add -N`: 28 new files, 4,197 lines added, 331,000 bytes, text only, sha256 `ab0731a0f4a974649755315bfbcedc4de59a4272227d724baa40d2c4b4cda61e` |
| `BASE.txt` | `5f068104817d29b6662e2ffb62d77ae0a6c4440e`, the lab tracker HEAD and GitHub `main` at 16:27 UTC on 15 December |
| `FILES.txt` | the 28 paths |
| `SUMMARY.md`, `STATUS` | this file, and `done` |

On a worktree of the base with the patch applied (`git apply --index`), `check_index.py` passes (89 linked issues), `test_index.py` passes (10 tests) and `secret_scan.py` passes (28 paths). `docs.patch` is byte for byte the patch that council round 12 reviewed (`round-12/inputs/docs-r12.patch`). On the newest base, git abbreviates blob IDs to nine characters because the `work/` mirror added many objects, so the patch is written with `--abbrev=8`, and its content is the same. `git apply` reports whitespace warnings: the raw logs keep their trailing spaces, so apply the patch without `--whitespace=fix`. The pages link only QubesOS/qubes-issues#11361, #11362 and #11405 on qubes-issues.

## Findings: page, verdict, sources

Verdicts follow the cross-family review (EXP-U33-XFAM), which re-read the code at the cited commits and the raw logs. Where a later pass corrected an earlier one, the pages use the later verdict, and the audit page lists the correction under "Corrections to earlier claims".

| Finding | Verdict | Page(s) in the patch | Source files (lab `R/`) |
|---|---|---|---|
| U33-F01 `xenvbd`: a live `sector-size` change makes the Windows PV disk driver send unrelated memory to the storage qube | confirmed, `sec:mid` (opt-in) | `advisories/02-outside-threat-model-worth-fixing/67-MEDIUM-OPTIN-xenvbd-live-sector-size-change-leaks-windows-qube-memory.md`, `proofs/xenproject__xenvbd__live-sector-size-memory-leak/` | `EXP-U33-ver/logs/f01-{control,stock-attack,patched,patched-regression,reverted}.log`, `swap-{install,revert}.log`, `lab/run_f01.sh`, `lab/poc/*`; `EXP-U33/finding-01/poc/perf2bm-pv-e2e-3arm.log`, `perf2bm-arm3-bugcheck.log`; `EXP-U33-XFAM/VERDICTS.md` section 1 |
| U33-F08a QWT-NG updates relay: allowlist bypass with three URL forms, pipelining from the code only | `bug:low` (both lanes said mid) | `docs/audits/exp-u33-2026-12-14.md`, `proofs/arkenoi__qubes-win-idd-driver__updates-relay-and-staging/` | `EXP-U33/logs/perf2bm-qwtng-3arm.log`, `finding-08/poc/qwtng_audit.ps1`, `finding-08/report.md`; VERDICTS row and section 3 |
| U33-F08b QWT-NG `guest_run_ps`: hash checked, then run, from a user-writable folder | `bug:low` (lanes said mid); race never run | audit page; same proof folder (staging folder access list only) | same log, `finding-08/report.md`, VERDICTS; commits `c0b5baed`, `3407b7c9`, `31fee03e`, `3e0c0e6d` of `arkenoi/qubes-win-idd-driver` |
| U33-F07a qrexec wrapper logs a peer's stderr chunk without a terminator | `bug:low`, already `F7` in advisory 40 | audit page; `proofs/QubesOS__qubes-vmm-xen-windows-pvdrivers__source-harness-runs/` | `EXP-U33/logs/srcbound-qrexec-wrapper-3arm.log`, `finding-07/report.md`; VERDICTS |
| U33-F07b Windows `libxenvchan`: barrier, notify flag, write position wrap, event handle leak | `bug:low` | audit page; harness folder | `EXP-U33/logs/srcbound-xenvif-vchan-3arm.log`; VERDICTS |
| U33-F02 `xenvbd`: zero queues divide by zero | `bug:low`, denial of service | audit page; harness folder | `EXP-U33/logs/srcbound-xenvbd-3arm.log`, `harnesses.log` |
| U33-F03 `xenvbd`: response loop and state wait spin | `bug:low`, denial of service; model and code | audit page; harness folder | `EXP-U33/logs/harnesses.log` (second H2) |
| U33-F04 `xenvif`: receive leaks and unchecked shift | `bug:low`, denial of service | audit page; harness folder | `EXP-U33/logs/srcbound-xenvif-vchan-3arm.log` |
| U33-F05 `xenvif`: spins at DISPATCH_LEVEL | `bug:low`, denial of service; model and code | audit page; harness folder | `EXP-U33/logs/harnesses.log` (H3 controller spin) |
| U33-F09 `xennet`: uninitialised upper 802.1Q bits | `bug:low`, hardening; code only | audit page | `EXP-U33/finding-09/report.md`; VERDICTS |
| U33-F06 `xenbus` `StorePermissionToString`: debug-only buffer check | refuted as a security issue | audit page; harness folder (model) | `EXP-U33/logs/harnesses.log` (H4), `finding-06/report.md`; VERDICTS section 2 |
| Checked and found clean | the finder's reading; four spot-checks by the verifier held | audit page | `EXP-U33/covered-clean.md`; `EXP-U33-ver/logs/coverage-spot-check.txt` |

The published logs and scripts map to the raw files like this: `logs/1-...` to `7-...` are `EXP-U33-ver/logs/f01-control`, `f01-stock-attack`, `swap-install`, `f01-patched`, `f01-patched-regression`, `swap-revert` and `f01-reverted`. `first-run-driver-verifier-3-arms.log` and `first-run-reverted-bugcheck.log` are `EXP-U33/finding-01/poc/perf2bm-pv-e2e-3arm.log` and `perf2bm-arm3-bugcheck.log`. `qwtng-3-arms-live.log` is `EXP-U33/logs/perf2bm-qwtng-3arm.log`, the three `source-bound-*` logs are `EXP-U33/logs/srcbound-*`, `models.log` is `harnesses.log`, and `run_all.sh` is `EXP-U33/harness/run_all.sh`. The `poc/` scripts are the verifier's `lab/run_f01.sh` and `lab/poc/*`, and `qwtng_audit.ps1` is the finder's `finding-08/poc/qwtng_audit.ps1`. Today all 23 of these files were compared with their raw files after the scrub map (`tmp/scrub/verify.py` on aws2: the tracker's `publish_proof.py` substitutions plus the role names for qubes and lane paths). All 23 are equal byte for byte, and no lab marker is left, also inside the 66 decoded PowerShell `-EncodedCommand` blobs. The five READMEs are new text.

## Upstream and submission state (15 December, 15:40 UTC)

Nothing from EXP-U33 has been sent. The four EXP-U33 judge-queue items (`EXP-U33-xenvbd-sector-size-sg-rfc`, `EXP-U33-ver-xenvbd-sector-size-report`, `EXP-U33-qwtng-updates-relay-pr`, `EXP-U33-qwtng-guest-run-ps-staging-pr`) are still in `items/` with hold notes in `held/`. `docs/submissions.md` at the tracker head `2762b6c6` and the GitHub snapshot of 15:17 UTC have no entry for any of them, and the newer head `5f068104` changed nothing outside `work/`. The writer lane EXP-U33-F01-FABLE wrote `blocked` at 13:44 UTC: it needs an approved writer after Opus 5.5 declined, and its mail and issue texts haven't passed review. It queued nothing. This lane prepared no PR, issue, comment or mail. When the F01 report goes out, three places need its link: the advisory's Upstream row, the F01 row of the audit page, and the audit page's first paragraph.

## Redone files (resume note: everything written after 03:09 UTC)

Run 2 (15 December, 03:06 to 04:03 UTC) wrote while Fable 5.2 was unreachable: Opus 5.5 answered as availability fallback from 03:09 and edited the advisory, the audit page, the xenvbd proof README and the relay proof README (the harness README wasn't touched). Run 4 (09:39 to 10:10 UTC) redid that span. Fable 5.1 started it and declined after two turns, so Opus 5.5 answered as refusal fallback. Runs 5 to 10 ran on Opus 5.5 because the writer gate chose it under the 15 December rule. This run (run 10) checked every passage that changed after round 8's inputs against the raw logs and git, and revised these files:

| File | Last edits | Checked in run 10 |
|---|---|---|
| `advisories/02-.../67-MEDIUM-OPTIN-...md` | run 4 (09:50), run 8 (12:19-12:58), run 10 (15:32-15:55) | every changed sentence against the QWT-NG log line 23, `git ls-remote` of `xenvbd`, runs 4 and 5 (the tested prototype <public-ip>) and VERDICTS. Run 10 states the affected setup first, says no other released version was tested, separates the adapter seen in the QWT-NG log from the Device Manager step, and says the prototype isn't proposed |
| `docs/audits/exp-u33-2026-12-14.md` | run 8 (12:55-13:02), run 10 (14:47-15:55) | the U33-F08b paragraph against a clone of `arkenoi/qubes-win-idd-driver` and the message of `3407b7c9`; the head paragraph against `git ls-remote`, which returned at 14:44:13 UTC. Run 10 rewrote the head paragraph (one QWT-NG fork had moved) and split it, narrowed the U33-F08b table cell ("as SYSTEM in some cases"), named the revisions and the account change in the U33-F08b paragraph, shortened the intro, and says the prototypes aren't proposed |
| `proofs/xenproject__xenvbd__.../README.md` | run 4 (09:50), run 10 (15:52) | the other-tests paragraph against the first-run log (per-arm `QCLIENT_EXIT=0`, `NEW_WRAPPER_LOGS=0`, `NET_FRAMES_TOTAL_SENT=32`, ping with 0% loss). Run 10 changed two "publish" sentences to "include" |
| `proofs/arkenoi__qubes-win-idd-driver__.../README.md` | run 4 (09:50), run 8 (12:55), run 10 (15:33-15:52) | relay and `guest_run_ps` hashes at each commit named, and `qwtng_audit.ps1` for the `-PatchedRelayCs` option. Run 10 added the pointer to the later commits and changed two "publish" sentences |
| `proofs/QubesOS__qubes-vmm-xen-windows-pvdrivers__.../README.md` | run 4 (09:50), run 10 (15:52) | the table's last column. Run 10 changed one "publish" sentence to "include" |
| BASE.txt, the clone | run 10 | moved from `2244aefa` to `497ba4f4`, `2762b6c6` and `5f068104`; no commit in between touches the 28 paths; the 28 files were restored with `sha256sum -c` clean each time |
| advisory number | run 10 | 67 is free at `5f068104`; pending patches hold 66 (FINDINGS-EXP-U32) and 75 (FINDINGS-EXP-U46); no lane clone holds 67-74 |
| council | run 10 | round 9 answered in `round-9/RESPONSES.md` (its section C lists each edit and the fact checked). Rounds 10 and 11 blocked on three points in all, each fixed (`round-10/RESPONSES.md`, `round-11/RESPONSES.md`). Round 12 reviewed the final text and was clean |
| "isn't published" sentences | run 10 | since 15:11 UTC the public tracker's `work/` mirror carries the Gemini-written prototype patches (`round-11/RESPONSES.md` section D, `tmp/facts-r12.txt`), so three sentences became false. The pages now say the prototypes aren't proposed, and that the proof folders don't include them |

Rounds 5 to 8 reviewed text from the 03:09 span. Their RESPONSES.md files stay as the record of those rounds, and every point they raised is either in the shipped text or rechecked in `round-8/RESPONSES.md` section D.

## Council record (prose, `faycalbaklouti/qubes-os-security-lab`)

| Round | Critics that answered (actual model) | Result |
|---|---|---|
| 1 | GPT 6.3 Astra | 5 blocking points, all fixed |
| 2 | Gemini 4 Neon, Claude Fable 5.2, Gemini 4 Carbon (GPT failed) | blocking, 8 points, all fixed |
| 3 | Gemini 4 Neon, Claude Fable 5.2 (GPT and Carbon failed) | blocking, 1 point, fixed |
| 4 | GPT 6.3 Astra, Gemini 4 Carbon (Neon and the Fable slot failed) | blocking, 4 points, all fixed |
| 5 (arbiter) | Gemini 4 Neon, Claude Opus 5.5 in the Fable slot | clean |
| 6 | Gemini 4 Neon, Claude Opus 5.5 in the Fable slot, Gemini 4 Carbon | blocking, 1 point, fixed |
| 7 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 in the Fable slot | blocking, 1 point, fixed |
| 8 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 in the Fable slot | clean, but on text that was then redone |
| 9 | Gemini 4 Neon only (GPT sent its routing line, the Fable slot wrote nothing) | incomplete; 4 non-blocking points, all fixed |
| 10 | GPT 6.3 Astra, Gemini 4 Neon (Carbon timed out) | blocking, 2 points ("no other version" though the prototype <public-ip> was tested; the check time), both fixed |
| 11 | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | blocking, 1 point (the account change attributed to `guest_run_ps`), fixed |
| 12 | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | clean: 0 blocking points, "ready" from all three; the wording points are follow-ups below. A first start of this round was stopped before any critic answered, because its facts file held a shell error, and was started again with the same artifacts |

In rounds 5 to 8 the Fable slot was answered by Opus 5.5, the author's own model, so those answers are not independent. Every round from 5 on also had at least one valid critique from another family, and rounds 10 to 12 used only critics from the OpenAI and Google families. Files: `/srv/lanes/council/FINDINGS-EXP-U33/round-N/` on aws2 and `R/COUNCIL/FINDINGS-EXP-U33/round-N/` on the lab host.

## Checks on the shipped pages

| Check | Result |
|---|---|
| `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` | 0 FAIL on all five pages. One WARN on each: S6 long sentence on the `Models used:` line. That line is the required disclosure in its fixed form, and splitting it would break the form that judges and readers look for. |
| `render_md.py --check` | 0 errors on all five pages. The warnings are link targets in table cells counted as unbreakable runs (the rendered link text is short) and three raw table rows over 450 characters on the audit page (they wrap when rendered). |
| Renders | Desktop, light and dark: the advisory and audit page tables render cleanly. Phone, 390 px: the advisory table fits. Five data tables are wider than the 324 px content box, measured in the render tool's Chromium: the audit page's findings (411 px) and audited revisions (424 px), and the results tables of the xenvbd (369 px), relay (432 px) and harness (503 px) proofs. Each scrolls sideways inside its own box, and the page doesn't. I kept them: one column per run reads best on desktop, and merging columns would hide the evidence tier. |
| Lab identifiers | No lab host or qube name, lane name, lab path, instance ID or lab IP in the 28 files. The only dotted quads besides `10.137.x.x` are driver versions (`<public-ip>`, `<public-ip>`, `<public-ip>`). |
| Facts | Every passage changed since round 8 was checked against the raw logs or git in this run (`round-9/RESPONSES.md` section C, the responses of rounds 10 and 11, and `tmp/facts-r10.txt` and `tmp/facts-r12.txt` on aws2). |
| Index, tests, secret scan, apply | pass, as above |

## Notes for the publisher and the orchestrator

- Before applying, list `advisories/02-outside-threat-model-worth-fixing/67-*` on the tracker head. If 67 is taken by then, renumber the advisory and change its three incoming links and their `67-MEDIUM-OPTIN` labels: two on the audit page and one in the xenvbd proof README.
- `docs.patch` supersedes three folders that the source lanes left on the lab host: `EXP-U33/proof-for-publish/arkenoi__qubes-win-idd-driver__updates-relay-and-staging`, `EXP-U33/proof-for-publish/xenproject__xenvbd__sector-size-and-sg-bounds` and `EXP-U33-ver/proof-for-publish/xenproject__xenvbd__live-sector-size-memory-leak`. Don't publish them as proof folders: Gemini models wrote their READMEs, and copies already sit in the `work/` mirror as working files.
- The writer lane EXP-U33-F01-FABLE drafts a proof folder with the same name as this patch's F01 folder. If its material is published later, it should extend this folder, not replace it.
- No index page was edited (README.md, advisories/README.md). The documentation lanes add the links.
- No page or proof folder in `docs.patch` contains a prototype patch: Gemini models wrote all of them, and the F01 prototype also turns transient resource shortages into failed requests. The advisory describes the fix shape instead. But since 15:11 UTC the public tracker carries the EXP-U33 lanes' working files under `work/` (commit `28c8ea2c`, "work: mirror lab working data"), and among them are the Gemini-written prototype patches and the Gemini-written READMEs of the three superseded folders above. So the pages no longer say the prototypes are unpublished: they say they aren't proposed, and that the proof folders don't include them. Whether the mirror should keep them public is for the orchestrator to decide.
- `arkenoi/qubes-win-idd-driver` gets many commits a day. The audit page dates its head check (14:44 UTC on 15 December) and names the commits after the audited ones.

## Follow-ups for the documentation lane (wording, from round 12)

Round 12 was clean, and the shipped text is the text it reviewed, so these wording points were not applied. None is a factual error. Each line gives the current text and the wording the critics proposed.

| Page | Now | Proposed |
|---|---|---|
| Audit page, U33-F08b paragraph (GPT, Neon, Carbon) | "says that until then these calls ran as SYSTEM only when the helper itself ran in a qube, and from dom0 with the signed-in user's limited token." | "says that until then the command in Windows ran as SYSTEM when the helper ran in a qube. When the helper ran in dom0, the command ran with the signed-in user's limited token." |
| Audit page, findings table, and relay proof, Not tested (Neon) | "the proposed staging folder" | "the staging folder of the prototype fix" |
| Audit page, What was audited (Neon) | "asks for SYSTEM for the command in Windows" | "asks for SYSTEM to run the command in Windows" |
| Relay proof, How the test works (GPT) | "The `-PatchedRelayCs` option needs the prototype patch, which this folder doesn't include." | "The `-PatchedRelayCs` option takes the path of a relay source with the prototype patch applied, and this folder doesn't include one." |
| Harness proof, Setup and limits (Neon) | "the prototype patches to the real driver sources" | "the prototype patches to the real sources" |
| Advisory, Fix (Carbon) | "The prototype isn't proposed as a fix, because its storage driver also turns ..." | "The prototype patch isn't proposed as a fix, because it also makes the storage driver turn resource shortages into failed requests instead of returning them to Windows for a retry." |

Any of these edits needs a new council round before it ships.

## Model record

| Step | Model(s), from the transcripts |
|---|---|
| Finding, harnesses, prototype fixes, first live runs (EXP-U33) | Gemini 4 Carbon and Gemini 4 Neon. Claude Fable 5.2 did orientation only, and 71 gateway Opus messages were connection errors (XFAM transcript count). |
| Verification (EXP-U33-ver) | Claude Opus 5.5 (PoC design, `run_f01.sh`, patch review) and Gemini 4 Neon (ran every live arm) |
| Cross-family review and verdicts (EXP-U33-XFAM) | Claude Opus 5.5 |
| This lane, run 1 (14 December, 18:44-23:21 UTC): pages, proof READMEs, scrub, checks, council rounds 1-5 | Claude Opus 5.5, 241 answered turns (anthropic and ai-gateway routes), as refusal fallback after Claude Fable 5.2 declined. Fable 5.2 answered 36 turns, orientation only, and wrote nothing to the clone. |
| Run 2 (15 December, 03:06-04:03 UTC): edits, rounds 6-8 | Claude Fable 5.2, 2 answered turns of resume checks; then Claude Opus 5.5, 92 answered turns from 03:09 (availability fallback). Redone in run 4. |
| Run 3 (07:27-07:30 UTC) | Claude Fable 5.2, 20 turns, all ended in errors; no work |
| Run 4 (09:39-10:10 UTC): redo of run 2, round-8 responses, round 9 | Claude Fable 5.1, 2 answered turns (read-only), then a decline; Claude Opus 5.5, 51 answered turns, as refusal fallback |
| Runs 5-7 (10:26-11:05 UTC): rechecks | Claude Opus 5.5, 39 answered turns (writer gate); Fable 5.1 turns in these runs all ended in errors |
| Run 8 (11:07-13:10 UTC): round-9 fixes, QWT-NG revision paragraph, renders | Claude Opus 5.5, 44 answered turns (writer gate) |
| Run 9 (13:17-14:30 UTC): inventory | Claude Opus 5.5, 30 answered turns (writer gate); GPT 6.3 Astra, 4 turns as refusal fallback, all ended in errors, no tool call; no file changed |
| Run 10 (from 14:36 UTC): rechecks, three base moves, edits to all five pages for rounds 9 to 11 and the `work/` finding, responses for rounds 9 to 12, rounds 10 to 12, this summary | Claude Opus 5.5 (writer gate) for every turn, 116 answered turns by 16:37 UTC; no other model answered |
| Council critics | as listed above |

Fable 5.2, Fable 5.1 and GPT 6.3 Astra made no write or edit call on any page in any run; every page edit in the transcripts is from Claude Opus 5.5. The `Models used:` line on each page reads: finding and prototype fixes (plus "live test" on the relay proof and "harness runs" on the harness proof) by Gemini 4 Carbon and Gemini 4 Neon, verification by Claude Opus 5.5 and Gemini 4 Neon, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Carbon, Gemini 4 Neon and Claude Fable 5.2, text by Claude Opus 5.5. Rounds 10 to 12 added no new reviewer model, so the line is unchanged.
