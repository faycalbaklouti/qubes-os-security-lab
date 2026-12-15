# EXP-U56 SUMMARY: Xen 4.19.6 to 4.22.0, guest-reachable code for R4.4

**Hold, and one decision for the user.** finding-01 is a defect in Xen's FRED code and a possible Xen security issue. Xen's rules for AI assistants (`AGENTS.md` at the root of xen.git `staging`, last changed 5a6de28c70da on 9 Dec, copy in `notes/xen-AGENTS.md`) say such an issue goes to security@xenproject.org "first, and nowhere else", stays private until the security team says otherwise, and isn't passed to other model services. The brief points the same way ("a bug-report text for xen-devel or security@xenproject.org as the Xen security policy directs"), but our zero-embargo rule says the proof is published at once. Recommended: once the verifier confirms it, the mail judge sends `finding-01/mail/report.txt` to security@xenproject.org as a private report, and the proof stays in `finding-01/proof-held/` until the Xen security team agrees to publication. The decision for the user: hold the proof as Xen asks, or publish it at once under our rule. Until then nothing is queued, nothing is in `proof-for-publish/`, and council round 2 hasn't run. Please keep finding-01's details out of Matrix notes and public pages; only the first line of this file reaches the tracker's status page.

**For the verifier lane (EXP-U56-ver).** It starts on Gemini 4 Neon when STATUS says done. Gemini already saw finding-01's details (the refusal-fallback turn and council round 1 below), so verifying it there sends them to no new service. Please verify finding-01 fully, record the verdict, and queue nothing for it: no queue item and no `proof-for-publish/` folder. The orchestrator takes the verdict and the decision above to the user. N01 to N04 are non-security, and D01 to D04 are duplicates.

## Result

No result meets our claim bar for a public security claim. finding-01 was shown on an emulated FRED CPU, within one PV guest and across two PV guests, and is held as described above. Fuzzing found no crash in either version, and XTF gives the same results on 4.19.6-7 and 4.22.0-1.18. Two tracker notes cover the non-security results: what the R4.4 development Xen lacks from 4.22.1 and later (N02), and an EPT paging-write gap that Qubes can't reach (N01).

| Item | Result |
|---|---|
| Scope | 1,337 changed functions in 194 files built with the Qubes `main` config, +12,960 / -6,845 lines; every file has its own verdict in `covered-clean.md` |
| Source review | 64 diffs read in full, 68 by changed hunks or commit list, 36 not reachable from a qube or stub domain, 14 EXP-U39 files not re-read, 12 moves and new helpers |
| After 4.22.0 | `stable-4.22` to 0de4c39a865c, RELEASE-4.22.1 and `staging` to e1b61f9f54f7 (still the heads at the 15 Dec 09:00Z fetch) compared with `xen-hypervisor-4.22.0-1.18` (N02) |
| Fuzzing | Xen's own `tools/fuzz` harnesses with libFuzzer and ASan, about 6 h per campaign on aws3. Instruction emulator: 301,589,323 runs on 4.19.6 and 360,715,999 on 4.22.0 (7 jobs each). CPU policy: 3,782,575,727 and 3,710,613,219 runs (1 job each). 0 crashes; 13 timeout artifacts finish in under 0.031 s when run alone; 16 OOMs come from a leak in the harness (N03) |
| XTF | 147 test instances on 4.19.6-7 and on 4.22.0-1.18 (HVM tests booted as PVH): 0 differences |
| FRED | 39 XTF PV64 tests as dom0 on stock 4.22.0 in Bochs, with `fred=1` and with `fred=0`: the same result in both modes for every test (29 SUCCESS, 6 SKIP for features dom0 lacks, 3 ERROR and 1 crash from the dom0 set-up or an in-development test). With the set-up fixed, `pv-iopl` (both variations) and `xsa-296` (two vCPUs) pass in both modes. Only finding-01's own probes differ |
| Live checks | finding-01 probe on the R4.4 overlay (SUCCESS under IDT; our CPUs have no FRED); three arms and controls on an emulated FRED CPU (Bochs) |

## Findings

| ID | What | Status | Where |
|---|---|---|---|
| EXP-U56-F01 | FRED: a #PF on the return to a PV guest carries stale per-CPU event data, including another domain's page-fault address | held private, not queued; shown across two PV domUs on an emulated FRED CPU, so our kind points to `sec` (priority judge to re-judge, suggested `[sec:low]`); a possible security issue under Xen's rules | `finding-01/` |
| EXP-U56-N01 | the `r_pw` access setting grants EPT paging-write regardless of the p2m type | tracker note, not reachable in Qubes | `notes/tracker-note-ept-paging-write.md` |
| EXP-U56-N02 | R4.4 development Xen needs 4.22.1 and five later stable fixes | tracker note | `notes/tracker-note-rdevel-xen-4.22.md` |
| EXP-U56-N03 | the CPU-policy fuzz harness leaks 48 bytes per call (`msrs` is never freed in `check_policy()`), so long libFuzzer campaigns reach the RSS limit | lane record only: test harness, not hypervisor code | `findings.json`, `fuzz/triage/oom/` |
| EXP-U56-N04 | the multicall continuation still passes the remaining count as 32 bits after `nr_calls` became `unsigned long` (d2bbb0d455); a batch of more than 2^32 entries is cut at the first preemption | lane record only: the calling guest's own batch, counts the commit calls bogus | `findings.json`, `covered-clean.md` (multicall.c row) |
| EXP-U56-D01 to D04 | stime2tsc() saturation, ioreq server before set-up, special p2m entries, XSA-524/525/535/543 in rdevel | duplicates, see below | `findings.json` |

### finding-01 in short

`handle_eretu_event()` in `xen/arch/x86/traps.c` (4.22.0 line 2578) copies the FRED event data from the guest frame into the fault frame instead of the reverse. When the return to a 64-bit PV guest faults with #PF on ERETU, Xen then injects the #PF with the per-CPU event data of the last ring-3 event on that physical CPU instead of the fault address. The context switch doesn't save that slot, so the value can belong to another vCPU or another domain.

| Run (Bochs 1a795b1c94c3, `wildcat_lake`, 1 CPU; Xen 4.22.0 with the Qubes config) | `pv-ldt-return` | `pv-ldt-return-2vcpu` (20,000 returns) | two PV domUs under the R4.4 dom0 kernel and `xl` (50,000 returns) |
|---|---|---|---|
| stock, FRED | FAILURE, cr2 0 instead of 0x110000 | FAILURE: 20,000 faults, 375 with vCPU1's address | FAILURE: 50,000 faults, 272 with the other domain's address |
| line swapped (test-only), FRED | SUCCESS | SUCCESS, 0 faults | SUCCESS, 0 faults |
| swapped back, FRED | FAILURE, as stock | FAILURE, as stock | FAILURE: 50,000 faults, 430 with the other domain's address |
| stock, `fred=0` (IDT) | SUCCESS | SUCCESS, 0 faults | SUCCESS, 0 faults |
| shipped `xen-hypervisor-4.22.0-1.18`, FRED | FAILURE | FAILURE: 1 of 20,000 with vCPU1's address | FAILURE: 79 of 50,000 with the other domain's address |

The two-domain counts differ between images because that run depends on timing; stock and swapped back are the same code and differ only in the build time stamp and build ID. A rerun of the proof README's steps as written gave 500 of 50,000 (`poc/bochs/runs/xdom-stock-fred1-published-steps/`).

Affected by source: 4.22.0, 4.22.1, stable-4.22 and staging (FRED on by default on AMD, where the docs call it fully supported), and 4.21.1 to 4.21.3 and stable-4.21 (FRED off unless `fred=1`). Not 4.21.0 or 4.20. Not run: real FRED hardware. Workaround: `fred=0`. In Qubes the possible attackers are a compromised stub domain or a PV qube, and the possible victims dom0, other stub domains and PV qubes. What can leak is fault addresses and debug or NMI bits, never memory contents. Details: `finding-01/report.md`; draft report for the Xen security team: `finding-01/mail/report.txt` (To and Subject in `recipients.txt`), which carries the two-domain results, like the proof README in `proof-held/` (updated 08:15Z and 08:26Z). Council record: `/srv/lanes/council/EXP-U56-F01-xen-report/` (also in the lab host's `COUNCIL/`).

Steps left once the user decides: council round 2 on `mail/report.txt` (it would send the full text to the same three services as round 1), `VERIFIER_MODELS` filled in the report's model line, then the mail judge. Xen's CI has a Panther Lake runner with FRED (d9e36605ff1d), so the security team can run the reproducer on hardware.

## Brief coverage

- One lane did both halves (EXP-U56a and EXP-U56b).
- Fuzzing ran 7 jobs per version for the emulator and 1 for the CPU policy, not 8 cores each, for 21,570 to 21,656 s per campaign; the emulator campaigns were restarted twice (Incidents).
- XTF on 4.22.0 ran the R4.4 development package `xen-hypervisor-4.22.0-1.18` itself, so it is built as `rdevel` builds it.
- finding-01 has three XTF tests of its own; no other candidate needed one.
- finding-01 couldn't run on the R4.4 overlay with FRED, because none of our CPUs has it. Its three arms ran on an emulated FRED CPU instead, including the shipped R4.4 hypervisor, dom0 kernel and toolstack; the overlay ran the IDT control.

## R4.4 development build

`xen-hypervisor-4.22.0-1.18` is 4.22.0 with the Qubes queue and the XSA-515 and XSA-523 patches; `qubes-vmm-xen` `main` still builds 4.22.0. 4.22.1 brings XSA-509 to 518 and 524, 525, 535, plus twelve non-advisory fixes. XSA-542, 543, 548 to 551 and five non-advisory fixes (`ab1acd95f4`, `00e7dfe520`, `2c73a56c35`, `8d6db324a9`, `0f978ed374`) are newer than 4.22.1. Every XSA fix after 4.22.0 has a `stable-4.19` backport, except the Arm or grant-cache-flush ones (519, 520, 437) and C xenstored live update (514). XSA-544 and 546, rated "Yes" (QSB-129), are Linux driver advisories. Tracker note N02 has the table; it carries no FRED detail.

## Duplicates

- stime2tsc() large positive delta, still unsaturated in 4.22.0 and staging e1b61f9f54f7: duplicate of `JUDGE-QUEUE/items/EXP-U19-ver-02-stime2tsc-saturate-rfc.json` (held 14 Dec, not sent). This lane adds only that the code is unchanged.
- ioreq server used before set up (`00e7dfe520`): duplicate of the tracker's `verification/xen-recheck-2026-12-12/xsa-542-551-mapping.md` (item 11327-07).
- special p2m entries (`8d8d8662dd`): duplicate of the same mapping.
- XSA-524, 525, 535 and 543 missing from rdevel: duplicate of EXP-U34 and EXP-U16.
- finding-01: no earlier item anywhere (tracker, queue, `docs/submissions.md`, GitHub snapshot, xen-devel subjects for November and December, the XSA list to XSA-551, staging and stable-4.22 history), re-checked 15 Dec 09:00Z.

## Incidents

- Fuzzing, first restart. All four fork-mode campaigns stopped at 03:20:32-03:21:09Z after about 1,925-1,960 s with "MERGE: failed to parse the control file" and "No such file or directory" for their temp files under `/tmp`. The likely cause is this lane: the emulator harness prints every emulator callback to stdout, and the two emulator campaigns' temp dirs under `/tmp` on aws3's shared root disk held 25 GB and 27 GB of job logs when they were removed today. Other lanes on aws3 may have hit a full disk around 03:20Z too. I restarted at 03:40:21Z with `TMPDIR` inside each run dir, for the seconds missing to 21,600. Logs: `meta-seg1.txt`, `fuzz-seg1.log`.
- Fuzzing, second restart. At 05:45Z the two emulator runs held 112 GB of job logs and aws3's shared disk was at 99% (5.5 GB free). I stopped them with SIGTERM, removed their temp dirs and restarted at 05:51:44Z from the saved corpora with `-close_fd_mask=1`, which drops the harness's stdout but keeps sanitizer reports and assertion messages on stderr. The disk went back to 76% and stayed there. The policy fuzzers ran in one piece from 03:40:21Z.
- Provider outage. Attempt 1 of this lane ended at 08:31Z after 22 empty error turns in a row ("502 all tunnels failed"), before SUMMARY and STATUS. Its fuzz wrap-up script was still waiting on aws3 with its output going to a closed pipe; this session started it again at 09:02Z with a log file, and it finished at 09:08:44Z.

## Writing checks

- Tracker notes N01 and N02: `style-check --kind issue` 0 failures, 0 warnings (re-run in this session). The INFO prompts on N01 are adjectival participles ("are mapped", "is read") that the passive detector counts. Their `[bug:low]` tags are provisional until a priority judge looks at them.
- finding-01 report text (`mail/report.txt`): `style-check --kind mail` 0 failures, 0 warnings (re-run in this session), without `--title`, because the subject follows Xen's `component: summary` form without our tag; the classification belongs in the queue item.
- finding-01 proof README: `style-check --kind issue` 0 failures, 3 W11 warnings at lines 191, 194 and 195. All three are in the reproduction steps, where the names are what the reader types.
- `covered-clean.md`, `findings.json`, `finding-01/report.md` and this file are internal lane records.
- The texts were written by Claude Opus 5.5 because Fable 5.2 wasn't available to this lane. The finding-01 report and README need a Fable rewrite only if every outgoing text must come from Fable; the tracker notes need one before publication if tracker pages must.

## Model record

Counted from the transcripts (assistant messages with content):

| Session | Model | Messages | Steps |
|---|---|---|---|
| Lane, attempt 1 (02:32-08:31Z) | `anthropic/claude-opus-5-5` | 479 | source review and mapping, stable-branch comparison, fuzz builds, campaigns and restarts, XTF runner and runs, finding-01 tests, Bochs set-up and every run (including the two-domain runs), test-only change, tracker notes, finding-01 report, report text, proof README, PATCH-SPEC |
| Same session, refusal-fallback turn (07:24:56-07:29:09Z) | `ai-gateway/gemini/gemini-4-neon` | 13 | recheck of the two-domain logs and test sources, archive of the raw runs, a lane note, a fuzz monitor; it read finding-01's details, so they also reached that service |
| Forked memory-reflection session (07:25:26-07:31:46Z) | `anthropic/claude-opus-5-5` | 23 | recorded the two-domain results in `report.md`, `findings.json` and the summary draft |
| This session (08:53Z on) | `anthropic/claude-opus-5-5` | 76 by 09:37Z, the rest on the same model | fuzz wrap-up and triage, finding-01 re-read and duplicate re-check, ledger rows re-read file by file, `findings.json`, this summary, cleanup |
| Council round 1 on the report plan | `openai/gpt-6.3-astra`, `gemini/gemini-4-neon`, `gemini/gemini-4-carbon` | 3 critiques | critique only; `anthropic/claude-fable-5-2` returned nothing |
| Harness memory-recall sidecars | `anthropic/claude-sonnet-5-5` | 4 | memory recall, no lane work |

Turns that ended in an error with no content: 21 at the end of attempt 1 (`claude-opus-5-5` through two providers, and one `claude-fable-5-2` retry) and 9 at the start of this session. For the model line of any later item: finding, tests, emulator runs and texts by Claude Opus 5.5; log recheck by Gemini 4 Neon (refusal fallback); plan review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

No step has been checked by a second model family yet. Gemini 4 Neon, the brief's verifier, did the one log-recheck turn. Claude Opus 5.5 then found the runs it archived byte-identical to the forked session's copy (08:10Z), and in this session the serial logs and metadata of all 28 archived runs byte-identical to the originals on aws3 (09:30Z, before they were removed). So a Gemini verifier is independent of everything but that recheck.

## For the verifier

- finding-01: the proof README's Reproduce section (`finding-01/proof-held/xenproject__xen__fred-eretu-stale-event-data/README.md`) uses relative paths and was rerun as written. Bochs has to be rebuilt (`scripts/bochs-build.sh` there), because the aws3 build is gone. The Xen images of the arms and of the R4.4 hypervisor are in `finding-01/arms/`. The XTF test binaries, the R4.4 dom0 kernel and the two-domain initramfs are in `finding-01/poc/images/` (`SHA256SUMS`), with hashes and build inputs in `finding-01/poc/BUILD.txt`. Raw logs of every finding run are in `finding-01/poc/bochs/runs/`, and those of the PV64 sweep in `poc/bochs/runs-sweep/`. Reread `handle_eretu_event()` against `entry_FRED_R3`, `entry_from_pv()` and `__context_switch()`.
- XTF: `scripts/xtf-run.py`, results in `xtf-results/`.
- Fuzzing: `fuzz/` (`fuzz-build.sh`, `fuzz-final.sh`, `fuzz-triage.sh`, `fuzz-stats.py`, `stats.md`, `triage/`, `fuzz-pack.tgz` with corpora and logs), `scripts/fuzz-run.sh`, `scripts/fuzz-restart-emul.sh`.
- Source verdicts: `covered-clean.md` per file, `notes/review-log.md` for the reasoning; the per-file table comes from `scripts/gen_covered_clean.py` with `report/covered-clean.head.md` and `report/covered-clean.tail.md`. Diffs and function lists: `src/diffs/`, `src/logs/`.

## Hosts and evidence

| Run | Host | boot_id | KSM |
|---|---|---|---|
| Fuzzing, Bochs runs | aws3 | `b09c74d7-8e85-44e6-8f77-eae7f8c6831a` | on (no effect on fuzzing results or an emulated single-CPU run) |
| XTF 4.19.6-7, probe | standing shared lab `dom0` (nested, `xen-hypervisor-4.19.6-7`) | `bc0c5942-3438-4f30-a797-90a308f0e0b7` | on at L0 |
| XTF 4.22.0-1.18 | private overlay `u56x` of `base-r44dev-20261214.qcow2` on aws4 (L0 boot_id `f5499e3c-8777-430a-b19c-e05bdad32330`) | dom0 `af9dff9f-c08a-490b-bf41-d0ad8647aa9f` | on at L0 |
| Probe on 4.22.0-1.18 | `u56x` again, 05:36-05:38Z | dom0 `4db99a0d-f687-440f-bfb2-7e1ef7bfe266` | on at L0 |
| Copy of the R4.4 dom0 kernel, modules and Xen 4.22 tools for the two-domain run | `u56x` once more, 07:10-07:12Z | dom0 `9f96bc69-d0e8-4cbd-a727-9783bcac3086` | on at L0 |
| Builds, source review | aws2 | `e8ad5338-df7d-4ce8-b79d-67546ebeb636` | n/a |

## Cleanup

- aws4: at 08:54Z no `/srv/e2e/u56*` and no QEMU process of this lane.
- aws3 (09:36Z): removed `/srv/qubes-lab/runs/EXP-U56` (Bochs build and runs, fuzz trees, corpora and logs, the published-steps check) and the four libFuzzer temp dirs of the first fuzz segment, after copying the fuzz pack, the Bochs input images and the small files of all 106 Bochs runs to the lane dir. The disk went from 76% to 65%, and no process of this lane runs there.
- Standing shared labs at 09:20Z: `dom0` (`bc0c5942-...`), `aws3-lab-dom0` (`ad2c0b25-...`), `aws4-lab-dom0` (`67a87fa9-...`), `e2e1-lab2-dom0` (`c9003412-...`) and `e2e1-lab3-dom0` (`33e4926b-...`) have no `e2e-exp-u56` domain, qube, file or console log.
- aws2: removed the clones and worktrees (`xen`, `xtf`, `qubes-vmm-xen`, three worktrees) and the scratch under `tmp/`. The small source records in `src/` stay, and they are also on aws. The clone's local branch commit 020301bc82 also exists in `/srv/lanes/XEN-KITS-PUBLIC/xen-work/xen`, where the clone came from. The three arms' build logs were untracked files in a worktree and went with it; `finding-01/poc/BUILD.txt` keeps the tree, configuration, command and image hashes, and the images are in `finding-01/arms/`.

STATUS is written last, in the lane dir.
