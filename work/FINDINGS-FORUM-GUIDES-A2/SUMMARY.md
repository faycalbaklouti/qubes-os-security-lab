# FINDINGS-FORUM-GUIDES-A2: tracker pages for the EXP-U30 forum-guides audit

Continuation of lane FINDINGS-FORUM-GUIDES (stranded on lanes4 on 15 Dec; it left only a STATUS file: no notes, no council record, no queue item). This lane wrote every page from the EXP-U30 sources. Attempt 1 of this lane (16 Dec 15:07-15:58 UTC, killed before STATUS) drafted the five pages while the lab host was unreachable; attempt 2 (from 17:04 UTC) rewrote them against the lab host's copy of EXP-U30 and finished the checks.

## Deliverable

`docs.patch` against the tracker at the commit in `BASE.txt` (new files only, listed in `FILES.txt`, 30 files):

| Page | What it is |
|---|---|
| `docs/audits/forum-guides-dom0-xen-qrexec-2026-12-13.md` | Audit notes: the three findings with verdict and tag, why none is a security issue, the observations with the reason each is not a finding, what was checked and found clean, what was not covered, the ten guides with views and edit dates, the lab versions, the records note (log loss), and that nothing was reported upstream |
| `proofs/forum__18987__nvidia-driver-rpmfusion-dom0-install/` | Finding 01 (Nvidia driver guide, RPM Fusion route): README, the two run scripts, the stand-in package spec |
| `proofs/forum__20126__salt-sys-backup-firewall-xml/` | Finding 02 (Salt beginner's guide, sys-backup firewall): README, the two run scripts, `pyc-check.py` |
| `proofs/forum__9515__cuda-stubdomain-patch-r41/` | Finding 03 (CUDA passthrough guide, stubdomain patch): README, three run scripts, the inserted snippet, `start-gpu_test.out`, `start-test-hvm.out`, `hang-evidence.txt` |
| `proofs/forum__guides__top10-dom0-xen-policy-checks/` | The clean checks and observations: README, the run scripts, the two generated GRUB configurations, the verbatim guide script (21532), `ram-qube.out`, `interactive-checks.txt` |

No advisory page: none of the three findings meets the security bar (see "Findings"), so all three go on the audit notes page, as the brief says for non-security findings. No link was added to `advisories/03-community-vpn-guides-leaks/README.md` (the structure owner could not be asked from a lane; the brief says the docs page alone in that case). No existing index page was edited, no file renamed or moved.

## The raw logs are gone (important for the publisher)

EXP-U30 ran on 13 Dec in private lab u30 on aws3 and destroyed the lab at the end (`lab/teardown.log` per its SUMMARY). Its lane dir on the lab host held the raw `.log` files until 16 Dec. On 16 Dec the lab host (`aws`) was rebuilt (uptime 23 min at 17:08 UTC; every file under the runs tree carries a 16:54 mtime), and the EXP-U30 lane dir now has no `.log` file at all (`find` over the whole lane dir: scripts, `.out`, `.txt`, `.json`, `.md` only). Searched and empty: the whole of `/srv` on aws, `/srv/lanes` on aws2, the tracker's git history (`*.log` is gitignored outside `proofs/`, so `work/EXP-U30` never carried them), aws3 (unreachable since 15 Dec). The only possible remaining copy is the orchestrator's encrypted transcript backup of lane EXP-U30 (tool results in its transcript), which a lane can't open.

Consequence for the pages: every result is quoted from the reports EXP-U30 wrote on 13 Dec from those logs (`finding-0N/report.md`, `SUMMARY.md`, `findings.json`, `covered-clean.md`, `lab/interactive-checks.txt`), and each page says so, with the date the logs were lost. The Records tables list only files that exist. Two results are file-backed: the GRUB observation (both generated `grub.cfg` files survive, and I checked them: the replace variant has no `rd.luks.uuid` / `plymouth.ignore-serial-consoles` and keeps `rd.qubes.hide_all_usb`; the append variant has all of them) and the `gpu_test` start failure (`start-gpu_test.out`). `start-test-hvm.out` holds only the last `test-hvm` start (the `qemu-extra-args` one, a qrexec timeout), because the script wrote every `test-hvm` start to the same file; the page says that. If the orchestrator can restore the logs from the EXP-U30 transcript backup, they belong in these four folders and the "Records" paragraphs can be shortened; nothing else on the pages changes.

## Findings, verdicts and where they went

| # | Finding | Verdict | Tag | Page | Source files (EXP-U30) |
|---|---|---|---|---|---|
| 01 | Nvidia driver guide (forum 18987), RPM Fusion section: packages built in an app qube are installed in dom0 unsigned, scripts run as root, no warning in that section | reproduced by the finding lane with a benign stand-in package; documentation gap, no attacker shown; not `sec` (the reader runs the privileged step; dom0 behaves as designed for local files) | `bug:mid` | audit page + proof 18987 | `finding-01/report.md`, `finding-01/poc/` (scripts, spec), `SUMMARY.md`, `findings.json` |
| 02 | Salt beginner's guide (forum 20126), section 3.4: firewall rules written to `firewall.xml` stay inactive until qubesd and the qube restart | reproduced by the finding lane (six flows); the guide's method, not a Qubes bug; no attacker | `bug:low` | audit page + proof 20126 | `finding-02/report.md`, `finding-02/poc/` (scripts), `lab/interactive-checks.txt` (installed code paths) |
| 03 | CUDA passthrough guide (forum 9515): the Qubes-Community R4.1 stubdomain patch panics every stubdomain on 4.3.2, no HVM starts | reproduced by the finding lane (two HVM starts, console panic, restore); reliability only | `bug:low` | audit page + proof 9515 | `finding-03/report.md`, `finding-03/poc/` (scripts, snippet, `.out` files, `hang-evidence.txt`), `lab/interactive-checks.txt` (xenstore permissions, upstream history) |

Observations (not findings; each row on the audit page now carries the reason) and the clean checks: `covered-clean.md`, `findings.json` observations, `lab/interactive-checks.txt`, the surviving `lab/` scripts and files; all on the audit page and in the checks proof folder.

No verifier lane ran on EXP-U30 ("Reproduced in a private lab by the finding lane; no independent verifier"), so no verifier verdict overrides anything; every page says so. The tags are this lane's judgement (no separate priority judge can run from a lane); the audit page says so too.

Submission state: nothing was or will be submitted (forum guides; the forum account is the user's). `docs/submissions.md` (tracker HEAD 2b00268b9) and the JUDGE-QUEUE (items, held, done, claimed) have nothing about topics 18987, 20126 or 9515 or about EXP-U30. FINDINGS-FORUM-GUIDES queued nothing. No queue item was written by this lane.

## Scrubbing of the published scripts and files

Lines are byte for byte as recorded except these replacements, applied once in attempt 1 and checked again in attempt 2 (`grep -rn` over the four folders for `u30`, `e2e`, `aws`, `EXP-U`, `lane`, IPv4 addresses, instance ids): the lane name `EXP-U30` -> `forum-guides` (script comments, dom0 work-directory paths, the spec file's summary, description and README text); the test qube prefix `e2e-u30-` -> `test-` and `gpu_e2e-u30` -> `gpu_test`; the lab VM name `u30` -> `lab1` (not in `u30-marker`, the stand-in package name, which the pages quote as recorded); lab host names -> `<lab-host>`. The only IPv4 addresses left are the emulated Waydroid bridge's private `192.168.240.0/24` (part of the test). `hang-evidence.txt` line 7 says "taken by the lane", a quoted note from the run; left as recorded.

## Checks

- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` on every page: 0 FAIL, 0 WARN (after replacing "lane" with "audit run" / "the reports of 13 December", the checker's process-vocabulary FAIL, and splitting three long sentences; dnf5 written as "version <version>" so the IP detector skips it; "nested lab" avoided).
- `render_md.py --check` on every page: 0 errors. WARNs: table rows over 400 characters in the audit page's findings table (two rows) and the checks README (one row); the rows carry the finding text, as on the other audit pages; kept. Screenshots at desktop and phone width, light and dark, checked by eye on the audit page (lead, findings table, observations table) and the CUDA proof page: tables render with all columns, code spans intact; at phone width the wide tables scroll sideways, as on GitHub.
- Claims check (`claims-check-sources.py`, run in attempt 2 against the sources; `claims-check.py` is attempt 1's version against the raw logs, usable once the logs are restored; rerun against the 13 Dec reports, findings.json, covered-clean.md, interactive-checks.txt and the surviving files): 72 of 72 quoted results, numbers, versions and dates found in a source, and the two surviving GRUB files back the GRUB observation (replace variant without `rd.luks.uuid` and Plymouth, with `rd.qubes.hide_all_usb`; append variant with all of them). The 20984 edit date (2023-09-18) is not in the lane texts; it was confirmed from the forum topic JSON on the lab host (first post `updated_at`).
- Council (prose, repo faycalbaklouti/qubes-os-security-lab, author anthropic/claude-fable-5-1, item FINDINGS-FORUM-GUIDES-A2): round 1 **clean** (0 open reader points; all five readers restated the lead). Critic and reader on every page: `openai/gpt-6.3-astra` (109 cuts applied, 1 not found). Record: `/srv/lanes/council/FINDINGS-FORUM-GUIDES-A2/round-1/` on aws2 and `R/COUNCIL/FINDINGS-FORUM-GUIDES-A2/round-1/` on the lab host. Author's pass after the round, as the council's next-step line asks: the cut texts are the pages, with these facts restored (the Salt row says "until qubesd and the qube both restart", which the reader asked about; "the guide's method" instead of the critic's "a guide error"; the cost of the sys-usb restart; the topic sentence of the `qemu-extra-args` paragraph) and the readers' skimmed sentences dropped unless they carry the submission state, the scrub disclosure, the KSM statement or the evidence-loss fact. Reader questions answered on the pages: the `qvm-firewall` command sequence wasn't run in the lab (said now); the no-backup recovery wasn't run (added to Not tested); the cause of the QEMU hang is marked as the likely reason, with the cancelled comparison named; the lab's nondefault settings are tied to each finding; the audit page's title no longer implies that all ten guides change privileged components; the Nvidia lead distinguishes the guide's failing command from the modified one that installs. The readers also asked for links to the 13 Dec reports: the tracker mirrors them under `work/EXP-U30/` (SUMMARY.md, finding-0N/report.md, covered-clean.md, lab/interactive-checks.txt), but a link there carries the lane ID in its path and `style-check` FAILs on it (no other tracker page links into `work/`), so the pages point at `work/README.md` in words; the orchestrator can add the direct links if the rule allows.

## Models per step

| Step | Model |
|---|---|
| Finding, lab reproduction, lane reports (EXP-U30, 13 Dec) | anthropic/claude-opus-5-5 (per the EXP-U30 SUMMARY.md: every step on that model, no refusal fallback) |
| Independent verification | none |
| Every page in docs.patch (audit notes, four proof READMEs), the scrub, the claims check, this summary | Claude Fable 5.1 (this lane; the writer gate switched it from fable-5-2 at start, `family.note`). Route: `anthropic/claude-fable-5-1` for attempt 1 and the start of attempt 2; from the 18987 README write in attempt 2 the session ran on `ai-gateway-anthropic/claude-fable-5-1` (same model, other route, after a provider error). No refusal, no other family wrote any page text. |
| Council critic and reader, round 1, every page | openai/gpt-6.3-astra (OpenAI family; one critic per round per the user's 15 Dec rule) |

## WARNs answered

- style-check: none left (0 WARN on all five pages after the author's pass; the W12 possessives and S6 long sentences the cuts introduced were rewritten).
- render_md.py --check: three "table row over 400 characters" WARNs (audit findings table rows 1 and 2, checks README row 1). The rows carry the finding text; the other audit pages have the same; kept.
- claims check: the one miss (20984 first-post edit date) was confirmed from the forum topic JSON on the lab host (first post `updated_at` 2023-09-18T07:46Z).

## Host notes

- Attempt 1 (15:07-15:58 UTC): the lab host and e2e1 timed out over ssh from aws2; sources came from the tracker's `work/` mirror (commit 043a9c61) and the tracker clone from GitHub over https.
- Attempt 2 (from 17:04 UTC): the lab host answered again (rebuilt; see above). The clone was fast-forwarded to the lab host's tracker HEAD (`BASE.txt`), the EXP-U30 texts re-fetched from the lab host (same SHA-256 as the mirror copies), and the pages rewritten.
- Council round 1 of attempt 1 (started 15:33 UTC) finished only the audit page (cut + reader) and the 18987 cut before the lane was killed; its folder is kept as `/srv/lanes/council/FINDINGS-FORUM-GUIDES-A2/attempt1-round-1-incomplete/`. Attempt 2 ran a fresh round 1 on the rewritten pages.
