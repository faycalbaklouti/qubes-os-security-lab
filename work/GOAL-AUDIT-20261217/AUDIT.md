# GOAL-AUDIT-20261217: the 17 Dec goal criteria against the state at 21:54 UTC

Read-only audit. Nothing was fixed, queued, posted or published. R = `/srv/qubes-lab/runs/completion-20261212` on the lab host (aws). Transcript counts are finished assistant `message_end` events in `/srv/lanes/<LANE>/out.jsonl` and its `attempt-*` copies on aws2, by provider and model (counter: aws2 `/srv/lanes/GOAL-AUDIT-20261217/scratch/count_models.py`; errored or aborted turns counted apart). Tracker = `/srv/qubes-lab/tracker` at origin/main `92668caf6` (21:43:50Z).

| Criterion | Result | Open items |
|---|---|---|
| A1 coverage map | OPEN (small) | 3 active repositories have no line; the outside tables don't use the five ratings; section 7 is stale |
| A2 ranked gaps reviewed and verified | OPEN (map only) | all 7 ranked gaps pass; the map's section 7 and two lane STATUS files are out of date |
| A3 every lead cross-family | OPEN | ENTRY-XEN FINDING-02 (`sec:low`) verified only by Gemini; the ENTRY-GUI-AUDIO verifier is still running; 3 verifier-found leads and 1 half-verified note have no second family |
| A4 confirmed security findings submitted or held | OPEN | TABLE.md is behind on 7 findings; 5 security items wait in `items/` with no judge verdict |
| A5 EXP-U36-01 to -06 live verdict | OPEN (one sub-part) | 06 (c) has no verdict; 03 and 04 ran on 4.3.2 only |
| A6 new repositories cloned and refreshed | OPEN | `desktop-config-dist` and `icon-pack-dist` aren't cloned; the refresh loop hasn't run since 08:59Z |
| B1 ops/ complete and current | OPEN | aws2 BRIEF.md and AGENTS.md drifted at 21:12Z; `/root/setup.sh` isn't published; `ops/state/aws-repos.txt` lacks 57 clones |
| B2 REPRODUCE.md by a Claude writer | OPEN | writer and model not recorded anywhere I can read; its clone step uses the stale repo list |

## A1. Coverage map (`R/COVERAGE-GAPS-20261217/PLAN.md`, 72,921 bytes, last edit 19:45Z)

Result: OPEN, small gaps.

What holds:

- Section 1 has rows 1 to 98: rows 1 to 96 of the 15 Dec map, plus new rows 97 (QubesOS/linux-next `qubes-dev`) and 98 (QubesOS/xen `dev-qubes`). Each row has a five-value rating with an evidence line. Counts at 19:40: covered 96, partly 0, uncovered 0, hardware-only 1 (row 5), tracker-only 1 (row 93). R4.4 and `main` features are rows 32, 33, 40, 41, 95, 97 and 98.
- Section 2.1 has one line for each of the 78 QubesOS repositories that were outside `/srv/qubes-lab/repos`.
- Section 2.2 has one line for each of the 46 Whonix and Kicksecure repositories that aren't cloned. Section 2.3 covers the commits since 14 Dec.

My recount against the GitHub API (anonymous, 5 calls at 21:43Z):

| Org | Active | Cloned (by origin URL) | Not cloned | Not cloned and without a PLAN.md line |
|---|---:|---:|---:|---|
| QubesOS | 202 (220, 18 archived) | 178 | 24 | `qubes-template-whonix` (pushed 2025-10-21), `qubes-template-kicksecure` (2025-10-23) |
| Whonix | 28 (30, 2 archived) | 17 | 11 | none |
| Kicksecure | 85 (92, 7 archived) | 49 | 36 | `anon-connection-wizard` (2026-07-07) |

The three unmatched ones are cloned under another remote. `/srv/qubes-lab/repos/qubes-template-whonix` tracks Whonix/qubes-template-whonix, `qubes-template-kicksecure` tracks Kicksecure/qubes-template-kicksecure, and `anon-connection-wizard` tracks Whonix/anon-connection-wizard. So nothing is unreviewed for certain, but no PLAN.md line rates the QubesOS mirrors or the Kicksecure copy.

Open items:

1. Three active repositories have no line (table above). Next action: in the next map update, add one line each to 2.1 and 2.2 saying whether each copy matches the cloned remote. A `git ls-remote` comparison is enough.
2. The outside tables use different words: "no code", "no boundary", "covered elsewhere", "gap" and "gap (small)". The criterion asks for covered, partly, uncovered, hardware-only or tracker-only. Next action: add one sentence that maps the 2.1 and 2.2 labels to the five ratings. The two former "gap" rows of 2.2 are now covered by EXP-U73.
3. Section 7 still says "running" for all six ENTRY chains. All six finders are done, and five verifiers are done (A2 table). Next action: a map-update lane rewrites section 7 once ENTRY-GUI-AUDIO-20261217-ver finishes.

## A2. Every ranked gap has a finished review and a cross-family verifier

Result: OPEN, for the map update only. The seven ranked gaps (PLAN.md section 3) all pass.

| Rank | Gap | Finder lane, STATUS, families (finished messages) | Verifier lane, STATUS, families | Cross-family |
|---:|---|---|---|---|
| 1 | EXP-U67 | EXP-U67, done 03:22Z: Gemini 4 Neon 63, Gemini 4 Carbon 18 (one Opus 5.5 turn errored) | EXP-U67-ver: Opus 5.5 143 (+5 over ai-gateway-anthropic), GPT 6.3 Astra 38 (14:27Z resume, file checks only). No STATUS at 21:54Z: a holdfix resume has run since 18:45Z, last transcript write 21:27Z. The verdicts in SUMMARY.md (04:58Z) stand. | yes |
| 2 | EXP-U68 | EXP-U68, done: Opus 5.5 192 | EXP-U68-ver, done: Gemini 4 Neon 32 | yes |
| 3 | EXP-U69 | EXP-U69, done 16:28Z: Gemini 4 Neon 37 (source pass), Opus 5.5 180 (live part, which re-checked every source lead) | EXP-U69-ver, done 18:49Z: Gemini 4 Neon 31 | yes, for the live work (01 by Opus, verified by Gemini); the source leads 02 to 08 were found by Gemini and re-run by Opus |
| 4 | EXP-U70 | EXP-U70, done: Opus 5.5 159 | EXP-U70-ver: Gemini 4 Neon 54, Carbon 9. STATUS still `blocked` (14:32Z, may not write the README); EXP-U70-VER-README (Opus 5.5 22, done 15:19Z) wrote it | yes |
| 5 | EXP-U71 | EXP-U71, done: Gemini 4 Neon 79 | EXP-U71-ver, done: Opus 5.5 102 | yes |
| 6 | EXP-U72 | EXP-U72, done: Opus 5.5 532 | EXP-U72-ver, done: Gemini 4 Neon 38 | yes |
| 7 | EXP-U73 | EXP-U73, done: Gemini 4 Neon 219 | EXP-U73-ver, done: Opus 5.5 91 | yes |

Hardware-only: row 5 is the only hardware-only row. PLAN.md section 3.1 gives the hardware each remainder needs (rows 1, 3, 5, 11, 12, 13, 37, 39, 40/97, 44, 56, 58, 82, 95). Accepted.

The LHF sweeps (not ranked) also pass the family check: C is Gemini against Opus; PY is Gemini against Opus and Fable 5.1; SH-RUST is Gemini against Opus and Fable 5.1. The SH-RUST verifier's GPT 6.3 Astra turns were 10 errors, none finished. GAPS-STATUS-20261217.md notes that its own model line is wrong.

The entry-point chains of section 7 aren't ranked gaps, but the map has to match them:

| Chain | Finder (STATUS, families) | Verifier (STATUS, families) |
|---|---|---|
| ENTRY-QREXEC | done 19:57Z, Opus 77 | done 20:16Z, Gemini Neon 42 |
| ENTRY-GUI-AUDIO | done 21:17Z, Opus 196 | no STATUS, Gemini Neon 36 and Carbon 2, running (last write 21:42Z) |
| ENTRY-XEN | done 20:50Z, Opus 169 and Gemini Neon 50 (Opus declined after turn 170; Gemini did FINDING-02 and -03) | done 21:41Z, Gemini Neon 59, Carbon 23, Opus 5 over ai-gateway-anthropic |
| ENTRY-VMDATA | done 20:00Z, Opus 85 | done 20:15Z, Gemini Neon 16 |
| ENTRY-ADMINAPI | done 20:12Z, Opus 97 | done 20:30Z, Gemini Neon 36 |
| ENTRY-UPDATES | done 20:12Z, Opus 119 | done 20:49Z, Gemini Neon 65 |

Open items:

1. PLAN.md section 7 and the status table are behind (A1 item 3). Next action: a map-update lane, after ENTRY-GUI-AUDIO-ver.
2. EXP-U70-ver STATUS says `blocked` although its README step is done, and EXP-U67-ver has no STATUS while its holdfix resume runs. Next action: the orchestrator records EXP-U70-ver as done through EXP-U70-VER-README, and lets EXP-U67-ver finish and write its STATUS.

## A3. Every lead confirmed or refuted by a verifier of another family

Result: OPEN.

Leads with a cross-family verdict, for the ranked gaps:

- EXP-U67-01, -02, -N01, D01 to D04 (Opus).
- EXP-U68-S1, -H1, -N1, F23 (Gemini).
- EXP-U69-01 to -08 (Gemini 4 Neon, own bare-metal rerun; 02 stays downgraded).
- EXP-U70-F01 and -F02 (Gemini).
- EXP-U71-F01, -F02, -N01 and -D01 (Opus).
- EXP-U72's overall result and its four notes (Gemini).
- EXP-U73-01 to -04 (Opus).

The sources are GAPS-STATUS-20261217.md and the verifiers' SUMMARY.md files.

Leads with a cross-family verdict, for the ENTRY chains:

- QREXEC: L1 (duplicate of qubes-video-companion#48 and qubes-issues#11380) and N1 to N3.
- ADMINAPI: L1 confirmed `sec:low` live on perf3bm; L2 refuted; O2 and O3 confirmed `bug:low`.
- VMDATA: F1 downgraded to `bug:low`; L1 a duplicate of qubes-issues#11358; N1 `bug:low`.
- UPDATES: LX-01 downgraded (refuted for R4.3 L3 routing, confirmed only for L2-bridged 6.12, an addendum to EXP-U69-01); N-01 `bug:low`.
- XEN: FINDING-01 confirmed `bug:low` with its scope corrected (Opus finder, Gemini verifier); LEAD-01 downgrade upheld.

Leads without one:

| Lead | Found by | Checked by | Gap | Next action |
|---|---|---|---|---|
| ENTRY-XEN FINDING-02: R4.4 xenstored makes `@releaseDomain` readable to every domain (`sec:low`) | Gemini (ENTRY-XEN, after the Opus decline) | Gemini (ENTRY-XEN-20261217-ver: "confirmed, scope widened") | same family; the verifier itself holds its queue item until a Claude or GPT review (`ENTRY-XEN-20261217-ver/judge-queue/ENTRY-XEN-20261217-ver-r44-releasedomain.json`, which isn't in JUDGE-QUEUE) | a Claude or GPT verifier lane re-runs FINDING-02 on R4.4. ENTRY-XEN-F02-WRITER-20261217 (Opus 16 messages so far) and PRIORITY-ENTRY-XEN-F02-20261217 (Gemini Neon 14, a priority judge) are running; a Gemini priority judge isn't the missing verification. Confirm that the writer lane's brief includes the re-run, or start a verifier. |
| ENTRY-XEN FINDING-03: R4.4 `domain_alloc_permrefs()` NULL dereference | Gemini | Gemini: "refuted as new: duplicate" of our 11 Dec xen-devel RFC (lore link) | same family, but it's a factual duplicate with a link | none needed beyond a note; accept as a duplicate |
| ENTRY-GUI-AUDIO L1 (appviewer lock hang, `bug:low`), L2 (R4.4 audio event cost, `bug:low`, source only), L3 (panel Pango markup, xfce4-panel#997) | Opus | ENTRY-GUI-AUDIO-20261217-ver, running (Gemini) | no verdict yet | wait for the verifier's STATUS |
| EXP-U70-ver-NEW-01: gntdev `int << PAGE_SHIFT` overflow (`bug:low`) | Gemini (verifier) | nobody | no second family | a short Claude check, or record it as unverified in the tracker note |
| EXP-U72-ver-N1: the major-Xen-upgrade check parses file names the UpdateVM chose (`bug:low`) | Gemini (verifier) | nobody | no second family | same |
| EXP-U71-N02: the bounce frame copies the 64-bit FRED `ssx`; the cr2 part is unverified | Gemini | Opus: "confirmed (bounce frame); cr2 part unverified" | half done | a Claude check of the cr2 part, or keep it marked unverified |
| ENTRY-VMDATA-ver coverage note: `mic.py` `check_with_netvm` (`bug:low`) | Gemini (verifier) | nobody | non-security, verifier-found | record it as unverified |

EXP-U36 items: see A5.

## A4. Every confirmed security finding submitted or held with a reason

Result: OPEN. TABLE.md (`R/SUBMISSION-GAP-20261217/TABLE.md`, 50,174 bytes, updated 19:40Z) is behind the queue.

Tracker advisories: I checked all 124 files under `advisories/` at origin/main. Every file tagged `sec:` and every file in `01-in-qubes-threat-model-qsb/` is in TABLE.md: by upstream link, by advisory number, or by finding ID and title. I matched five by ID or title by hand: 79 (EXP-U56-F01), 80 and 81 (XSA-537 and -538, EXP-U60-01 and -02), 82 (EXP-U60-03) and 86 (EXP-U39-09).

Security findings whose state differs from TABLE.md at 21:54Z:

| Finding | Kind | TABLE.md says | State now (source) | Hold reason valid? | Next action |
|---|---|---|---|---|---|
| EXP-U69-01 xen-netback zerocopy completion after the queue is freed | Xen `sec:low` | Held, "send the mail" | Sent 19:42:06Z to security@xenproject.org, `<email>` (`JUDGE-QUEUE/done/EXP-U69-netback-zc-mail.md`) | n/a | move it to Submitted in TABLE.md |
| ENTRY-UPDATES LX-01: EXP-U69-01 also on L2-bridged 6.12 (non-Qubes scope) | addendum to EXP-U69-01 | absent | EXP-U69-ADDENDUM-MAIL-WRITER-20261217 running (Opus 5.5, 35 messages, no STATUS) | n/a (in progress) | record it as in progress under EXP-U69-01 |
| ENTRY-ADMINAPI L1: a limited GUI domain keeps `admin-local-rwx` and can assign dom0 PCI devices | `sec:low` (Opus finder, Gemini verifier) | absent | Gemini-written item parked 20:33Z (`JUDGE-QUEUE/parked/...limited-gui-admin-local-rwx.why`: facts written by Gemini only). ENTRY-L1-WRITER-20261217 (Opus 106) is done and queued `JUDGE-QUEUE/items/ENTRY-L1-WRITER-20261217.json`, a new qubes-issues issue | yes: the writer rule (only Claude writes submitted text) | judge the new item; add a row to TABLE.md |
| ENTRY-XEN FINDING-02 R4.4 `@releaseDomain` readable to all domains | `sec:low` | absent | held in the verifier's lane dir, not in JUDGE-QUEUE; writer lane running | yes, for now: cross-family verification is missing (A3) | cross-family verifier, then writer, then judge; add a row to TABLE.md |
| EXP-U49-02 zpool import of a qube's pool | `sec:mid` | Open, needs a writer lane | `JUDGE-QUEUE/items/EXP-U49-02-FABLE-A2-issue.json` and `-pr.json` since 15:30Z (released from hold "authorship-ok"), no verdict | no hold, just waiting | run a judge on both items |
| EXP-U48-01 fwupd `.jcat` without a signature | `sec:low` | Open, needs a writer lane | `JUDGE-QUEUE/items/EXP-U48-01-FABLE.json` since 15:30Z, no verdict | no hold, just waiting | run a judge |
| S16 Split GPG `--trusted-key` (qubes-issues#11398) | `sec:low` | Open, needs a writer lane | `JUDGE-QUEUE/items/SPLIT-GPG-11398-PR.json` since 16:42Z (SG-S16 done: shape round 5 ship, prose rounds clean), no verdict | no hold, just waiting | run a judge |
| EXP-U67-01 Xen `GNTTABOP_cache_flush` overrun | Xen `sec:mid` | Held | still held: verdict `hold` 18:43Z (judge ran on a Gemini fallback; council cut, PLAN.md, model line and stable-4.18 citation missing). The fix is running inside EXP-U67-ver (Opus). EXP-U67-01-MAIL-COUNCIL-20261217 stalled (6 messages, last 15:23Z, no lane dir on aws) | yes (judge rule, council rule) | let EXP-U67-ver finish the holdfix; stop the stalled council lane; a Claude-only mail judge |

Holds that need the user, with the reason the rules give:

- Forum guide #35168: agents never post on the forum (AGENTS.md 7f).
- The D3, D5 and D6 body rewrites: Claude cyber-safeguard declines. These are rewrites of issues already submitted, not missing submissions.

Non-security items (EXP-U69-02 to 08, ENTRY bug:low notes, OPENQA dispvm PR) stay in the tracker under the 14 Dec stop. Those are correct and aren't counted here.

Next action for the table: a TABLE.md update lane (or the next COVERAGE-UPDATE run) applies the seven changed rows above and updates the EXP-U67-01 hold note.

## A5. EXP-U36-01 to -06: independent live verdict with a proof page

Result: OPEN, for one sub-part.

The lane named in the goal, EXP-U36-VER-GPT, is `blocked`: OpenAI's content filter stopped it twice, and the same happened to -GPT2. Two lanes replaced them:

- EXP-U36-LIVE-RUN ran environment A on perf3bm (R4.3.2, KSM off). The lane ran on Opus 87, and Claude ran the commands.
- R44-LAB-EXP-U36-20261217 ran environment B on a fresh R4.4.1 install on aws (KSM off). The lane ran on Opus 311 plus 80 over ai-gateway-anthropic.

In both, the verdicts came from separate GPT 6.3 Astra sessions: `--no-model-fallback`, read tool only, outside the lane transcripts. Their transcripts and model files are published.

The proof page is at tracker origin/main `proofs/QubesOS__EXP-U36-live-verdict/`. It has README.md, `verdict/VERDICT-GPT.md` with `.models` (attempt 2: openai/gpt-6.3-astra, 14 assistant messages), `verdict/B/VERDICT-GPT-B.md` with `.models`, `gpt-transcript-B.jsonl`, `gpt-transcript-attempt2.jsonl` and `subagent-transcript-attempt2.jsonl`. Published at tracker 5633eb3b (PLAN.md row 33).

| Item | R4.3.2 (A) | R4.4.1 (B) |
|---|---|---|
| 01 | not applicable on 4.3.2 | present |
| 02 | not applicable on 4.3.2 | present |
| 03 | absent | not run (not in the B brief) |
| 04 | present | not run (not in the B brief) |
| 05 | GPT declined in run A; answered in the B session for both releases ("the present case on both releases", R44 SUMMARY) | present |
| 06 | not applicable on 4.3.2 | (a) absent, (b) present, (c) no verdict, (d) present, (e) a path answer |

Independence caveat: in run A, GPT's session loaded the global AGENTS.md. It also started a Claude Opus 5.5 subagent for two sentences restating an environment fact. `subagent-transcript-attempt2.jsonl` shows 3 Opus messages. EXP-U36-LIVE-RUN/SUMMARY.md records this.

Open items:

1. 06 (c) has no verdict. The lane's unverified reading is the journald rate-limit window: the single-sender control also stored 0 of 150 lines. Next action: a short GPT verdict session on a rerun of 06 (c) with rate limiting set as the control showed, or record it as no verdict in the goal report.
2. 03 and 04 have no R4.4 verdict. The goal doesn't require one, since all six have a live verdict on at least one release. Next action: none unless the user wants both releases.

## A6. Security-relevant new repositories cloned, and the refresh loop covers them

Result: OPEN.

What holds:

- All 18 repositories PLAN.md 2.1 rates "gap" or "covered elsewhere" are git directories in `/srv/qubes-lab/repos`: linux-next, xen, qubes-vhost-frontend, rust-vmm-xen, vhost, rust-vmm, openqa-tests-qubesos, qubes-continuous-integration, qubes-lvm2, qubes-lorax, qubes-infrastructure-mirrors, qubes-system76-firmware, qubes-dracut, qubes-gentoo, qubes-template-configs, qubes-builder-gentoo, qubes-gui-agent-wayland and qubes-tpm2-tss.
- `linux-next` is a real directory there now. `/srv/qubes-lab/repos` has 261 entries.
- `scripts/refresh_repos.sh` fetches every git directory directly under `/srv/qubes-lab/repos` (`find -mindepth 1 -maxdepth 1 -type d -exec test -d {}/.git`). It covers all of them by design, linux-next included.

Open items:

1. `desktop-config-dist` and `icon-pack-dist` (Kicksecure) aren't in `/srv/qubes-lab/repos`. A `find` to depth 4 under `/srv/qubes-lab` and in the EXP-U73 lane dir found no copy. PLAN.md 2.2 rates both "gap"; both are installed in both Qubes-Whonix 18 templates and were reviewed by EXP-U73. Next action: clone both into `/srv/qubes-lab/repos` (an orchestrator or ops step; this lane may not).
2. The refresh loop runs as an always-on monitor on the workstation (`ops/omo/omo-always-on.json`: `while sleep 21600; do ... refresh_repos.sh`). The newest run on the lab host is `R/UPSTREAM-DELTA/20261217T0859Z` (261 rows, 0 failed). No run at about 15:00Z or 21:00Z, and no crontab or timer on aws. linux-next's FETCH_HEAD is from 03:44Z, before the move, so the loop has never fetched it in its new place. Only `xen` was fetched since (21:31Z, by someone else). Next action: the orchestrator checks that the monitor is alive on the workstation and restarts it, or runs `refresh_repos.sh` once now. I couldn't check the workstation from aws2.
3. The three cloned copies of A1 item 1 track the Whonix and Kicksecure remotes. The QubesOS mirrors aren't fetched. Next action: decide in the map whether the mirrors matter.

## B1. Every non-secret file in the tracker's ops/, kept current by ops_sync.py

Result: OPEN.

Method: git blob hashes of 262 files were matched against every blob under tracker origin/main `ops/`, `skills/` and `scripts/`. The aws2 files were `/srv/lanes/*.{sh,py,md,json,ts}`, `/srv/lanes/rules/*`, `/srv/lanes/tools/*`, `/root/.omo/omo.jsonc`, `/root/.omo/agent/AGENTS.md`, `/root/.omo/agent/extensions/*`, all of `/root/.omo/agent/skills/` and `/root/setup.sh`. The lab-host files were `/srv/qubes-lab/scripts/*`, the runs-level `*.py`, `*.sh` and `JUDGE-QUEUE/README.md`. Results: `scratch/b1-result.tsv` on aws2.

| Result | Count | Files |
|---|---:|---|
| Published, byte-identical | 236 | all lane runners (`run_lane2.sh`, `run_chain2.sh`, `run_lane_rpc.py`, `lane_stop.sh`, `lane_idle.sh`, `council.py`, `prose_writer.py`, `writer_gemini_guard.py`, `WRITER-CARD.md`, templates), `omo.jsonc`, `refusal-fallback.ts`, the lane rules except BRIEF.md, `tools/`, 202 skill files, the runs-level tools; the 10 lab scripts (dom0-exec.py, boot-, install-, prep-qubes-iso, screendump, run-static-analysis under tracker `scripts/`; gate-commit-push, public_scan, refresh_repos under `ops/`) |
| Content drift | 2 | aws2 `/srv/lanes/rules/BRIEF.md` and `/srv/lanes/AGENTS.md`, both edited 21:12Z with a new amd1bm host section (backups `.bak-20261217T2112Z`). The published `ops/completion-2026-12-12/BRIEF.md` (commit of 00:53Z) and `ops/agents/workspace-AGENTS.md` (21:04Z) lack it. ops_sync.py publishes the workstation copies (FILES.md lines 16 and 21), so an edit made only on aws2 never reaches ops/. |
| Scrub-only difference | 1 | `R/publish_proof.py` against `ops/tools/publish_proof.py` (20:17Z): IP placeholders plus one `import shutil` line, which looks like the newer workstation copy |
| Hash differs, text the same | 6 | skill SKILL.md files and style_check tooling: `diff` of qubes-code-quality and qubes-submission-council SKILL.md shows no changed lines; the other four weren't diffed |
| Not published | 1 real, 4 expected | `/root/setup.sh` (aws2 bootstrap, 1,238 bytes, 12 Dec, one token-like word: check before publishing). The 4 extension files `diff.js`, `files.js`, `prompt-url-widget.js` and `tps.js` are two-line loaders omo generates for its built-in extensions: third-party, which REPRODUCE.md says is left out. `.pytest_cache` files ignored. |
| Named in FILES.md, published under another name | 2 | `/root/.omo/agent/AGENTS.md` -> `ops/agents/global-AGENTS.md`, `/srv/lanes/AGENTS.md` -> `ops/agents/workspace-AGENTS.md` (placeholders differ, plus the drift above) |

State files:

- `ops/state/aws-repos.txt` (204 lines, last changed 01:18Z) lacks 57 of the 261 clones. Among them are linux-next, grub-upstream and the 55 repositories cloned at 00:15Z (qubes-lvm2, qubes-lorax, openqa-tests-qubesos, ...).
- `ops/completion-2026-12-12/automations.json` lists 11 automations. The refresh loop isn't one of them; it is in `ops/omo/omo-always-on.json` instead.

Not checked: the workstation's own files, which aws2 can't reach. FILES.md names them as the source of most of ops/. The latest ops sync commit is b6bfa1fb7 (21:04:08Z).

Open items:

1. BRIEF.md and AGENTS.md drift. Next action: make the 21:12Z amd1bm edit on the workstation copies too, or add the aws2 copies to ops_sync.py's sources. Then sync.
2. `/root/setup.sh` isn't published. Next action: add it to ops_sync.py as `ops/hosts/aws2/root/setup.sh` with placeholders, after checking its one token-like line.
3. `ops/state/aws-repos.txt` is stale. Next action: have ops_sync.py regenerate it from `/srv/qubes-lab/repos` (name, URL, commit) on each run.

## B2. ops/REPRODUCE.md, written by a Claude writer

Result: OPEN.

`ops/REPRODUCE.md` exists at origin/main: 264 lines, 19,597 bytes. It was first committed in 3503ac0f5 (01:18:17Z, "ops: publish what an outside rebuild needs") and revised in b2f2bf434 (01:23:06Z, phone layout) and 855eddcc8 (18:01Z sync). `R/ops-stage/ops/REPRODUCE.md` (21:03Z) is byte-identical to origin/main. It covers the machines, how a piece of work flows, what to bring, the install order per host, the placeholders and what is left out. Its lab-host step 3 points at the published `scripts/` and `ops/hosts/aws/...`.

Provenance: FILES.md line 10 gives the source as the workstation file `/tmp/opencode/completion-20261212/ops/REPRODUCE.md`. No lane on aws2 wrote it: a search of every transcript written since 16 Dec 20:00Z found only PROOF-REPAIR-20261217, with no tool call writing it, and this lane. No lane dir on the lab host records a writer, and no tracker note says which model wrote it. So it came from the orchestrator session or a workstation subagent, and the writer's model family can't be checked from here. The workspace rules say orchestrator sessions don't write user-facing documents.

Open items:

1. Writer and model unrecorded. Next action: the orchestrator reads the workstation transcript of the 01:18Z commit and records the writer lane and model in `ops/FILES.md` or a short provenance line. If it wasn't a Claude writer lane, a Claude writer revises the page and the record names it.
2. Step 4 of section 3 clones "every line of `state/aws-repos.txt`", which lacks 57 current clones (B1 item 3). An outside rebuild would miss linux-next and the R4.4 repositories. Fixing B1 item 3 fixes this.

## Method and limits

- Hosts: aws2 (`qubes-lab-aws2`), aws (lab host). The workstation wasn't reachable from this lane, so its files, its monitors and the orchestrator's transcripts weren't checked.
- Verdicts were taken from the lanes' SUMMARY.md, STATUS, the queue records and the verdict files; none was re-run. Transcript counts are my own (counter above), and they match GAPS-STATUS-20261217.md's counts for the round-5 lanes where both exist.
- GitHub: 5 anonymous API calls (QubesOS pages 1 to 3, Whonix, Kicksecure); 44 requests left.
