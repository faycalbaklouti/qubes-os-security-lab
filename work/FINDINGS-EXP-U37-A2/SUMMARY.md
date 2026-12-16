# FINDINGS-EXP-U37-A2: tracker pages for audit EXP-U37 (SecureDrop Workstation as installed)

Done: docs.patch adds one advisory, two proof folders and the audit notes page for every EXP-U37 finding, the refuted and corrected claims, and the clean checks. Nothing was posted, queued or pushed. The publisher applies docs.patch through the tracker gate.

| File in this lane dir | What it is |
|---|---|
| `docs.patch` | `git diff --binary` of the 52 new files (37,900 lines, about 957 KB, mostly verbatim logs), against BASE.txt |
| `BASE.txt` | tracker HEAD the patch applies to: `026faa370048627b93bcf7e9e5e990f0a30bf39d` |
| `FILES.txt` | the 52 paths |
| `docs-prose.patch` | the diff of the four Markdown pages only, the artifact judged by the council |

The council record is in `/srv/qubes-lab/runs/completion-20261212/COUNCIL/FINDINGS-EXP-U37-A2/` on the lab host (round-1, round-2), copied there by `council.py`.

`git apply --check --binary docs.patch` passes on a fresh worktree at BASE.txt, and the applied tree matches the clone. `git apply` reports 177 lines with trailing whitespace: they are in the verbatim logs and stay as the runs wrote them.

## Pages

| Page | What it covers |
|---|---|
| `advisories/04-community-projects/10-MEDIUM-securedrop-workstation-usb-keyboard-root-in-sd-devices.md` | finding 04, the one security finding: grounds first, why it works, what root reaches, "Am I affected?", workaround, how to check a fix, fix state, decisive log lines |
| `proofs/freedomofpress__securedrop-workstation__usb-attach-composite-keyboard/README.md` plus 12 logs | evidence of finding 04: the verifier's lab logs and offline checks, the finder's first run |
| `proofs/freedomofpress__securedrop-workstation__installed-checks-2026-12-14/README.md` plus logs, scripts and test changes | evidence of findings 01, 02, 03, 05 and 06 and of the clean checks: the finder's live logs from the full install, the two re-runs of 16 December |
| `docs/audits/exp-u37-2026-12-14.md` | the audit notes: findings table with verdict, tag and where each went; why the non-security findings aren't security issues; the verifier's corrections; corrections from the raw logs; the side finding in Qubes (tty1 getty gate); clean checks; not covered; versions and test levels; reports |

## Findings

| # | Finding | Verdict on the pages | Tag | Where it went | Page | Source files |
|---|---|---|---|---|---|---|
| 04 | `securedrop-usb-attach` attaches a storage+keyboard device whole to `sd-devices`; keyboard login on tty1 with no password, `sudo` root | confirmed in the verifier's lab (stock Qubes VM kernel, template built from `debian-13-minimal` with SecureDrop's steps); raised from `bug:low` by the verifier; kind review agrees | `sec:mid` | advisory 10; private mail to security@freedom.press still held (`JUDGE-QUEUE/items/EXP-U37-ver-sdw-usb-composite-keyboard.json`, held note), nothing sent as of 16 Dec | advisory, 04 proof | EXP-U37-ver/SUMMARY.md; verifier logs f04, f04b, f04c, f04d, final, setup, offline logs (from /srv/lanes/EXP-U37-ver/work/proof-for-publish/ on aws2); EXP-U37-04-KIND/KIND.md; EXP-U37/finding-04 poc logs; EXP-U58 repeat (tracker) |
| 01 | non-SecureDrop qubes reach `@dispvm:sd-viewer` and write to `sd-log` | policy gap, no security impact; framing narrowed (sd-viewer as default is intended) | `bug:low` | tracker only | notes, installed-checks proof | EXP-U37 deliver logs 03-attacker-non-sdw-dispvm, verify-finding-01, default-dispvm-listing, matrix-diff; verifier final.log; verifier verdict in EXP-U37-ver/SUMMARY.md |
| 02 | Journalist Interface onion + client-auth key staged in `/srv/salt`, copied to management disposables | exposure, no break shown | `bug:low` | tracker only | notes, installed-checks proof | 04-salt-config-leak, verify-finding-02; verifier result from its notes (log lost) |
| 03 | dom0 policy lets `sd-gpg` write to `sd-log` | defence in depth | `bug:low` | tracker only | notes, installed-checks proof | verify-finding-03 |
| 05 | `sdw-updater` crashes on inf/nan/unknown-qube progress and non-UTF-8 netcheck output, and can hang | confirmed; hang added by the verifier, re-run 16 Dec | `bug:low` | tracker only | notes, installed-checks proof | 10-sdw-updater, verify-finding-05, rerun f05-check.log |
| 06 | source key pin bypassed by delete then re-add | mechanism confirmed, items half refuted | `bug:low` | duplicate of freedomofpress/securedrop-client#3776 | notes, installed-checks proof | verify-finding-06, sqlite harness log, rerun f06-check.log |
| side | qubes-core-agent's `getty@tty` switch never gates `getty@tty1` | side finding of the verifier, matters only with 04 | `bug:low` | tracker only | notes | EXP-U37-ver/tracker-notes/qubes-core-agent-getty-tty1-gate.md; template-debian-13-minimal-offline.log, f04b.log; qubes-core-agent-linux 573c5c05 source |

Corrections stated on the pages: the 1,200-byte line was split into 1,000 + 217 bytes (finder said stored whole); `disp1217`'s read-back from `sd-log` timed out (finder counted it); 06 was already upstream (finder searched and found nothing); 04 upgraded.

## Evidence and what was lost

- The lab host was rebuilt on 16 Dec and its restored lane dirs have no `*.log` files. The finder's raw logs survived on aws2 in /srv/lanes/EXP-U37/deliver/, and the verifier's 04 logs in /srv/lanes/EXP-U37-ver/work/proof-for-publish/. Every published log was compared byte for byte with these originals (`cmp`): all identical except the scrubs listed in the installed-checks README (five other-lane qube names and one policy file name, a build path, the analysis host name and boot ID, the re-run's checkout path, a lane name in a script docstring).
- The verifier's lab logs for 01, 02 and 03 (f01, f01reg, f02, f03, collect) are lost. The pages say so, publish the finder's logs for those findings and give the verifier's results from its notes.
- The verifier's scripts `f05_check.py` and `f06_check.py` (from the tracker's `work/EXP-U37-ver/scripts/`) were re-run on aws2 on 16 Dec against securedrop-workstation b7f8edbd and securedrop-client 72630be6; results match the verifier's summary. Published under `logs/rerun-2026-12-16/`.
- The device-emulation and typing scripts of finding 04 are not in the proof folder (writer note); the README says the logs show what they did. Note for the orchestrator: those scripts and the planned mail are already public in the tracker's `work/` mirror (`work/EXP-U37-ver/`, `work/EXP-U37-04-FABLE/`).
- Upstream state checked 16 Dec: securedrop-workstation `main` at 979de2f5 has the same `files/securedrop-usb-attach.py` blob, the same `securedrop_salt` tree and the same policy files as b7f8edbd (only `files/admin-applications` changed). Anonymous search for "keyboard" in securedrop-workstation found nothing about this.

## Notes for the publisher and the orchestrator

- Advisory number: 08 and 09 in `advisories/04-community-projects/` were taken upstream during this lane (fwupd and heads advisories), so this page is number 10. If 10 is taken by the time the patch is applied, rename the file and update the links in `docs/audits/exp-u37-2026-12-14.md` (two places) and in the 04 proof README (two places).
- Index pages were not edited: the documentation lanes should add advisory 10 to `advisories/04-community-projects/README.md` and link the notes page. EXP-U58's pages refer to "the earlier audit"; they could link `docs/audits/exp-u37-2026-12-14.md`.
- Publication order: SecureDrop's SECURITY.md asks for private reports. The private mail for 04 is still held in the JUDGE-QUEUE. Under the zero-embargo rule the advisory can go out now; it states that no report had been sent as of 16 Dec, so if the mail goes out first, update that sentence in the advisory (Fix state) and in the notes page (findings table and "Reports to the projects").
- No judge item was queued: non-security findings stay in the tracker, 06 is a duplicate, and 04's mail item already exists (held).

## Checks

- Style check (`--kind issue --repo faycalbaklouti/qubes-os-security-lab`): 0 FAIL on all four pages. Two FAILs of the first run were fixed (a KSM table row without a timing or memory statement; an audit ID in the scrub table). One WARN remains on each page, `S6 long_sentence` on the `Models used:` line. It is the tracker's standard one-line model record, the same form as on the other advisories and audit notes, so it stays as one line.
- `render_md.py --check`: 0 errors, 0 warnings on all four pages after fixing one over-long table row. Rendered at desktop and phone, light and dark; the advisory (desktop, light) and the notes page (desktop, dark) were looked at: tables, code blocks and headings render as intended.
- `python3 -m py_compile` on the edited `f05_check.py`: ok.

## Council

Item `FINDINGS-EXP-U37-A2`, kind prose, author `anthropic/claude-opus-5-5`, artifact `docs-prose.patch` (the diff of the four pages). Three rounds, each one cut critic and one reader from another family:

| Round | Critic | Cut pass | Reader | Result |
|---|---|---|---|---|
| 1 | GPT 6.3 Astra | 23 cuts; 22 applied to the pages (2 reworded by me), 1 skipped: deleting "One finding is a security issue." would take the security finding out of the lead of the notes page | lead restated, 0 gaps | clean |
| 2 | GPT 6.3 Astra | 22 cuts proposed, none applied (the result was already clean) | lead restated, 0 gaps | clean |
| 3 | Gemini 4 Neon (GPT's cut pass failed) | 12 deletions; 4 applied (repetitions), 8 kept because they carry a fact (the five-sentence lead of the installed-checks README, why the first run rated 04 low, why the side finding stays here, the hand-built template) | lead restated, 0 gaps | clean |

Round 2 was first started on a text I then changed (one sentence split for a style WARN); I stopped it and reran it on the final text. Round 3 was likewise restarted after the model lines gained the text-review credit. After round 3 I made two more edits from the reader's non-blocking questions: the advisory's sentence on what `sd-devices` can reach now separates the real qube's known `qubes.OpenInVM` path (securedrop-workstation#1238) from the refusals seen in a root test on a copy, and the Files table of the installed-checks README links the script files instead of pointing folder labels at single files. The other reader questions are answered on the pages (the headline rests on the lab result and the lead says so; the disclosure state is stated as of 16 Dec; the device-emulation scripts are left out on the writer note).

All three rounds and the records are in `/srv/qubes-lab/runs/completion-20261212/COUNCIL/FINDINGS-EXP-U37-A2/round-{1,2,3}/` (local copy `/srv/lanes/council/FINDINGS-EXP-U37-A2/`).

## Models

From the transcripts (model of each assistant message) and the source lanes' own records:

| Step | Model | Source |
|---|---|---|
| Finding, first live run on the full install, prototype test changes (EXP-U37) | Gemini 4 Neon (614 assistant messages), Gemini 4 Carbon (455), Claude Opus 5.5 (610, refusal fallback) | EXP-U37/SUMMARY.md |
| Verification, the 04 login runs and offline checks, the scripts `f05_check.py` and `f06_check.py` (EXP-U37-ver) | Claude Opus 5.5 (240) | EXP-U37-ver/SUMMARY.md |
| Kind review of 04 (EXP-U37-04-KIND) | GPT 6.3 Astra for the first reads (one refusal), then Gemini 4 Neon as refusal fallback for the verdict | EXP-U37-04-KIND/SUMMARY.md |
| Repeat of 01 and 04 on a full install (EXP-U58) | Gemini 4 Neon | tracker `docs/audits/exp-u58-2026-12-15.md` |
| This lane, first attempt, 12:41 to 15:58 UTC | Claude Opus 5.5 (36), writer-gate fallback from Fable 5.2; no pages written | `attempt-1/out.jsonl` |
| This lane, this session: orientation, 17:03 to 17:07 UTC | Claude Fable 5.1 (21) | `out.jsonl` |
| This lane: source and raw-log checks, scrubbing, the 16 Dec re-runs of `f05_check.py` and `f06_check.py`, all four pages, style and render checks, deliverables | Claude Opus 5.5: anthropic route (116 by 18:50 UTC, a few more for the delivery) and ai-gateway-anthropic route (14, 17:13 to 17:16 UTC) | `out.jsonl` |
| Text review and cuts, council rounds 1 to 3 | GPT 6.3 Astra (rounds 1 and 2), Gemini 4 Neon (round 3) | council records |

Turns declined by the provider's cyber safeguard (about 17:14 UTC on Fable 5.1 and Opus 5.5, and one later turn, rerun on Opus 5.5 as refusal-fallback retry 1) produced nothing that was used. GPT 6.3 Astra wrote the replacement wording of the council cuts that were applied (council round 1); every page's model line says "text review and cuts by GPT 6.3 Astra and Gemini 4 Neon". Gemini 4 Neon only proposed deletions; no Gemini model wrote any page text.

## Cleanup

No VM, qube, lab job or perf host was used. The tracker clone and scratch clones on aws2 are deleted after delivery.
