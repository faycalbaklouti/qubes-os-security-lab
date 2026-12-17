# FINDINGS-FUZZ-R2-A2: the 13 December fuzzing round published in the tracker

Lane FINDINGS-FUZZ-R2-A2 (continuation of FINDINGS-FUZZ-R2, which had written only a STATUS before lanes4 became unreachable), 16 December 2026, on aws2. Model: Claude Fable 5.1 (`anthropic/claude-fable-5-1`, chosen by the writer gate in place of Fable 5.2; `PI_MODEL=claude-fable-5-1`). No refusal. The first run (14:07Z to 15:02Z) did the whole job and wrote STATUS `done`; the lab host restore of 16:54Z then wiped this lane's dir on aws down to STATUS, so a second run (from 17:04Z) re-checked the local deliverables, fixed what the re-check found (below) and delivered again. During the second run the provider route for Fable 5.1 failed once and the session continued on `ai-gateway-anthropic/claude-fable-5-1` (the same model through the gateway); no other model answered any step.

Deliverable: `docs.patch` against tracker commit `56021dc0e5941c713ca363398c0b975bd92878e6` (`BASE.txt`), 815 new files, 88,059 lines: one audit notes page, ten proof folders (ten READMEs by this lane plus 805 raw files copied from the three lane directories through a documented scrub table). `FILES.txt` lists every path. No existing file was changed. `git apply --check` passes on the base commit and on the tracker HEAD of 17:02Z (`2b00268b`, five commits later, none touching these paths). `docs-pages.patch` holds only the Markdown pages (the 11 pages of this lane and the two campaign-written lab notes inside the qrexec proof) and is what the council judged.

## Pages and verdicts

| Finding | Page | Verdict on the page | Source files (lab host, R = `/srv/qubes-lab/runs/completion-20261212`) |
|---|---|---|---|
| F1 QEMU EHCI qTD PID abort | `proofs/qemu-project__qemu__ehci-invalid-qtd-pid-abort/README.md` | `bug:low`, confirmed on 4 builds incl. upstream master, fix tested, tracker only; harness tier, no independent verifier | `R/EXP-U20/finding-01/`, `triage/ehci-0d4cd798/`, `verification/` |
| F2 QEMU DMA helpers stall, reset hang, bus-master abort | `proofs/qemu-project__qemu__dma-helpers-partial-map-hang/README.md` | `bug:low`, confirmed on 4 builds, two-patch fix tested, one related abort left open; harness tier plus gdb on hung workers | `R/EXP-U20/finding-02/`, `triage/dma-helpers-hang/` |
| F3 qrexec client never exits after the peer dies | `proofs/QubesOS__qubes-core-qrexec__client-hangs-after-peer-dies/README.md` | `bug:low`, reliability, 2-line fix; the finder's own live runs (nested lab, KSM on at L0) plus harness; no independent verifier | `R/EXP-U21/finding-01/` |
| F4 qubesdb OSS-Fuzz harness never reaches the parser | `proofs/QubesOS__qubes-core-qubesdb__fuzz-harness-reaches-parser/README.md` | `bug:low`, test infrastructure, 6-line fix; harness tier (the upstream fuzzer, 60 s each way) | `R/EXP-U21/finding-02/` |
| F5 GUI daemon abort and move loop on stale `_NET_FRAME_EXTENTS` | `proofs/QubesOS__qubes-gui-daemon__stale-frame-extents-abort-and-move-loop/README.md` | `bug:low`, two more effects of advisory 23's bug; advisory 23's patch fixes them (7/7 abort and 15/15 timeout artifacts clean), the lane's patch is an alternative; harness tier with the real xfwm4 on Xvfb | `R/EXP-U22/finding-01/`, `evidence/triage.tsv`, `evidence/f02-real-xfwm4.log` |
| F6 GUI agent sends 4 uninitialized stack bytes | `proofs/QubesOS__qubes-gui-agent-linux__unchecked-xgetwindowattributes/README.md` | `bug:low`, intra-qube, 9-line fix; harness tier (pattern-initialized build) | `R/EXP-U22/finding-02/` |
| F7 GUI daemon leaks the window record on a rejected `MSG_CREATE` | `proofs/QubesOS__qubes-gui-daemon__handle-create-windowdata-leak/README.md` | `bug:low`, error-path leak, 4-line fix; harness tier (allocation tracker) | `R/EXP-U22/finding-03/`, `evidence/leak-sites.txt` |
| QEMU campaign (clean coverage) | `proofs/QubesOS__qubes-vmm-xen-stubdom-linux__qemu-fuzzing-2026-12-13/README.md` | 24 jobs, 42,474,125 inputs, 23.7 job-hours; every other report known, harness or slow input | `R/EXP-U20/campaign/`, `campaign-stats.md`, `verification/`, `devset/`, `logs/`, `triage/` |
| qrexec, qubesdb, vchan campaign (clean) | `proofs/QubesOS__qubes-core-qrexec__parser-fuzzing-2026-12-13/README.md` | 824,501,569 executions, 9 campaigns, no artifact; guards and oracles held | `R/EXP-U21/campaigns/`, `coverage/`, `harnesses/`, `notes/` |
| GUI campaign (clean) | `proofs/QubesOS__qubes-gui-daemon__gui-protocol-fuzzing-2026-12-13/README.md` | 12,947,638 executions; 0 clipboard-oracle triggers; all 49 artifacts replayed and classified | `R/EXP-U22/evidence/`, `harness/` |
| All of the above | `docs/audits/fuzzing-qemu-qrexec-gui-2026-12-13.md` | findings table, security reasoning per finding, audited versions, methods, seven corrections to the lanes' own claims, clean coverage, not covered | the three lanes' SUMMARY.md, findings.json, covered-clean.md, checked against the raw logs |

Security: none of the seven is a security issue; the audit page gives the reason per finding. Nothing was queued for posting (non-security findings are tracker-only since 14 December; no reply is owed on any thread). Duplicate check: the tracker's `docs/submissions.md`, the JUDGE-QUEUE dirs and the existing proof folders were searched; the only overlaps are advisory 23 (F5, linked as the fix) and advisory 09 (GUI agent, linked, not repeated); no earlier proof folder covers the 13 December round (the 14 December QEMU proof refers to it as unpublished).

## Corrections made against the lane summaries

Listed on the audit page under "Claims that didn't hold up": F5's fix is advisory 23's existing patch (the lane framed its own patch as the fix); the 12-42 ms timeout results were measured with advisory 23's patch, not the lane's; the "verified independent of PR #193" claim was source reading, not a run; only 1 of 5 agent artifacts reproduces on replay (the lane attributed 3 + 2 from campaign-time reports that weren't kept); "about 3 minutes" for the stock `qrexec-client-vm` is 87 s plus a direct check about 3 minutes later; two "stock" QEMU binaries had carried the fix (caught by the verification pass itself); the default-all job saved 5 inputs but logged 4 reports.

## Scrub table (applied to every copied file, nothing else changed)

`qubes-lab-aws2`/`aws2` -> `build-host-1`; `aws3` -> `kvm-host-1`; `aws4` -> `kvm-host-2`; `aws` -> `lab-host`; `perf3bm` -> `baremetal-host-1`; `perf2bm` -> `baremetal-host-2`; `<cloud-host>` and `172.31.x.x` -> `<host>`/`<ip>`; `/srv/qubes-lab/runs/completion-20261212/EXP-U2x` and `/srv/lanes/EXP-U2x` -> `/srv/audit/{qemu,qrexec,gui}-fuzz`; `/srv/exp-u21` -> `/srv/audit/qrexec-fuzz/work`; `EXP-U20/21/22` and `exp-u2x` -> `qemu-fuzz`/`qrexec-fuzz`/`gui-fuzz`; `EXPU20_` -> `QEMUFUZZ_`; `completion-20261212` -> `audit`; `EXP-U10`/`EXP-U16` -> plain descriptions; lab qubes `e2e-exp-u20-{hvm,net,hvmk,hvm-dm}` -> `test-hvm`, `test-net`, `test-hvm-kernel`, `test-hvm-dm`; `e2e-u21-{k1,tpl,sa,sb,a,b}`, `e2e-test`, `e2e-sb-persist` -> `test-vm`, `test-template`, `stock-a`, `stock-b`, `patched-a`, `patched-b`, `test-vm`, `stock-b-persist`; directory `devset/live-perf3bm` -> `devset/live-baremetal`. Qubes-internal qube addresses (10.137.x.x, 10.139.x.x) are not lab host IPs and stay. Script: `build_proofs.py` (in this lane dir), manifest `proof-manifest.txt`. Left out: 142 binary fuzzer artifacts of the QEMU campaign, corpora and seed archives, RPMs and one tar of the qrexec proof, one lane-written device-set note (`devset/DEVICE-SET.md`, model of its author unrecorded; its facts are restated in the campaign README), the lanes' SUMMARY.md, findings.json, report.md and planned-pr.md files (treated as facts to check, not text to copy). Small reproducer inputs (12 files) are included as hex dumps. The ten patch files keep their `Co-authored-by: sisyphus-dev-ai` trailer (757 patch files already in the tracker carry it); each README says to drop it.

The second run's re-check found four spellings of lane labels that the table had missed, all in copied logs and scripts of the two campaign proofs, and replaced them (`RESPONSES-after-round-3.md` lists each with its files): `expu20` -> `qemufuzz` (the test stub's file and function name, 8 files), the LVM-escaped qube names `e2e--exp--u20--hvm[k]` -> `test--hvm[--kernel]` (5 libvirt.xml files), the qube glob `e2e-qemu-fuzz` -> `test` (3 files), and `L3-e2e-ipc` -> `ipc-tests` in one comment (the qrexec campaign page's Files sentence now names `ipc-tests` as a replaced label). A residual grep of the added lines for host names, `e2e-exp`, `exp-u2`, `expu2`, `L3-e2e`, lane labels, `completion-20261212`, `/srv/lanes`, `172.31.` and instance-ID patterns now finds nothing. `u21-`/`u22-` tokens inside artifact names stay (RPM release `fc44u21k1`, container image names, policy file names, the GUI campaign's `U22-*` triage classes): they name no host, path or lane and the pages quote them as the artifacts' names.

## Checks

- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` on all 13 pages: 0 FAIL each (the `Models used:` lines were rewritten into the `<step> by <model>` form the checker wants; the leak page's first sentence no longer names code). The first run had checked only the 11 pages this lane wrote; the second run's check of the two campaign-written notes inside the F3 proof found 3 FAILs (no disclosure sentence on either; `KSM on at L0.` outside a timing claim on one), fixed by adding the one-sentence trailer naming Claude Opus 5.5 as their author and by tying the KSM mention to the measured times. WARNs after the final edit: see the table below.
- `render_md.py --check` on all 13 pages: 0 ERROR (one table of the qrexec campaign proof was 889 px wide and lost its core column). Remaining WARNs: long table rows on the audit page (findings and corrections tables) and the GUI campaign page (artifact table), and "unbreakable run" warnings that measure the raw link source in table cells (the rendered link text is short). Screenshots in `render/` (desktop and phone, light and dark) were looked at for the audit page and the qrexec campaign proof.
- Council: see below.

### Style-check WARN answers

| Rule | Count | Answer |
|---|---|---|
| S6 dash_semicolon | 38 (was 119) | Semicolons that joined two full sentences in prose were split into sentences after round 1 (91 places); the remaining ones sit in table cells, in the two "guards that held" lists, in version lists and in the `Models used:` lines, where the semicolon separates items, not clauses. |
| S6 long_sentence | 66 (was 86) | Mostly table cells and lists of versions, files or commands; the prose ones left are where a split would separate a result from its condition. |
| W11 identifier_density | 64 (was 71) | Proof pages name the files a reader must open and the functions a maintainer must find; the flagged sentences are file lists, command lines and build descriptions. |
| S11 parenthetical | 25 | Version strings and file links in parentheses; rewriting them as sentences would add words without clarity. |
| W12 possessive | 19 | `the campaign's patch`, `the lane's report`, `QEMU's own test`; left as plain English possessives on people and projects, none on an identifier. |
| lead names code | 3 | Detector matches on `IDE DMA` (DMA page) and `qubes-guid` as the program under test (GUI campaign page); on the leak page the body opens on the handler's name because the critic asked for it in all three rounds and the title states the symptom. |
| W5 intensifier | 0 (was 1) | "Verbatim excerpts" became "quoted as written". |
| W6 discourse marker | 0 (was 1) | Gone with the cuts. |

Final style-check result: 0 FAIL on all 13 pages (1 to 45 WARN per page, 218 in all; the 3 on the two campaign notes are a lead that names a file, one file-list sentence and one semicolon in a sentence copied as the campaign wrote it). Final render check: 0 ERROR on all 13 pages. `git apply --check` of `docs.patch` passes against the base tree and against the tracker HEAD of 17:02Z; a secret-pattern and lab-host-name grep of the patch finds nothing.

## Council record

Item `FINDINGS-FUZZ-R2-A2`, kind prose, repo faycalbaklouti/qubes-os-security-lab, author `anthropic/claude-fable-5-1`, artifact `docs-pages.patch` (the 13 Markdown files of the diff), context `PLAN.md`. Records in `/srv/lanes/council/FINDINGS-FUZZ-R2-A2/round-N/` on aws2 and `R/COUNCIL/FINDINGS-FUZZ-R2-A2/round-N/` on the lab host; this lane's `RESPONSES-round-N.md` copies are in its lane dir.

| Round | Critic (both stages) | Cut stage | Reader stage | Result | Author's response |
|---|---|---|---|---|---|
| 1 | GPT 6.3 Astra | 56 cuts | 0 open points, 5 questions, 10 skimmed sentences | clean | 49 cuts taken, 3 reworded, 4 rejected with reasons; all 5 questions answered by text changes (real vchan in F3, F5 patch scope, default-all count, "seven findings", reproducibility); 2 narration sentences deleted (`RESPONSES-round-1.md`) |
| 2 | GPT 6.3 Astra | 22 cuts | 0 open points, 5 questions | clean | 19 cuts taken, 1 reworded, 2 rejected (same two as round 1); the nested bullet the critic found (this lane's editing error) fixed; F5 evidence cell, the sanitizer-report claim and F2's scope corrected; advisory 09 linked (`RESPONSES-round-2.md`) |
| 3 | GPT 6.3 Astra | 31 cuts | 0 open points, 5 questions | clean | 30 cuts taken, 1 reworded; the F5 results introduction (model vs real xfwm4), the figures that rest on secondary records, the F3 one-liner (its exit status now goes to a file, as in the published lab script) and two "can't" claims corrected (`RESPONSES-round-3.md`) |

The cut stage reports its cuts as applied to a copy; the lane applied them to the pages itself, so the text in `docs.patch` is the final text, which no further round judged (three is the limit). Every round's SUMMARY.md and RESPONSES.md exist. Each round's reader questions pointed at a real inaccuracy, all fixed; the critic never raised a blocking point. The second run's edits after round 3 (`RESPONSES-after-round-3.md`: the four label replacements in copied logs, two disclosure sentences and one KSM sentence on the campaign notes, two words in one Files sentence) change no verdict, number or claim on any page; no fourth round was opened.

## Models per step

| Step | Model |
|---|---|
| Reading the three lanes' summaries, findings, reports, covered-clean pages and raw logs; checking every number used on the pages against the logs (campaign stats, results tables, triage.tsv, before/after logs) | Claude Fable 5.1 (this lane) |
| Scrub script, proof folder build, manifest | Claude Fable 5.1 |
| The audit page and the ten proof READMEs | Claude Fable 5.1 |
| Style checks, render checks, screenshots looked at | Claude Fable 5.1 |
| Second run (after the lab host restore): re-check of the deliverables, the four label replacements, the three sub-README fixes, re-delivery | Claude Fable 5.1 (via `ai-gateway-anthropic` after the direct route failed once) |
| Council critic | see the council record |
| The underlying campaigns, findings, patches and verification | as stated on each page's `Models used:` line (QEMU: a pass of unrecorded model with Gemini 4 Carbon/Neon triage entries, then Claude Opus 5.5; qrexec/qubesdb/vchan: Claude Opus 5.5; GUI: Claude Fable 5.2, Gemini 4 Neon, Gemini 4 Carbon) |

## Open points for the orchestrator

- The documentation lanes should add the new audit page and the ten proof folders to the index pages (README, advisories/README, docs index); this lane edited no existing file.
- The 14 December QEMU audit page says the 13 December results "aren't in this tracker yet"; once this patch lands, that sentence and the campaign proof's "whose logs aren't published yet" could point at the new folders (not edited here, by the brief).
- The ten patch files carry the `sisyphus-dev-ai` trailer; a tracker-wide decision on stripping it from published patch files is open.
- The F3 proof's one-line reproducer now writes the exit status to a file (as the published `k1_scenario.sh` does) instead of echoing into the dead pipe; the snippet itself wasn't re-run by this lane, the lab logs come from the script.
- The render screenshots in `render/` are of the audit page and the qrexec campaign proof; `render/audit` was re-taken after the final edits, `render/p4` is from before the council rounds.
