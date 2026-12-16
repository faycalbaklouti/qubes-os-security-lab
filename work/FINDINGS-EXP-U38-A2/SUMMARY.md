# FINDINGS-EXP-U38-A2: audit EXP-U38 published in the tracker

docs.patch puts the whole EXP-U38 audit (third-party code in dom0's Fedora 41 base that handles qube data, and the published fixes it lacks) into the tracker: one advisory for the security finding, one audit notes page with every finding, correction and clean check, two proof folders with the scrubbed logs and tables, and one pointer line in advisory 36. BASE is d27c0c0a; the patch also applies to the tracker head 20c177b9 (16 Dec 06:04 UTC, `git apply --check`). Nothing was queued, posted, pushed or mailed, and no subagent was started.

## Files in docs.patch (100 files, all text, 27758 added lines)

| File | What |
|---|---|
| `advisories/02-outside-threat-model-worth-fixing/83-MEDIUM-qubes-manager-qube-text-images-decoded-in-dom0.md` | new advisory (`sec:mid`): the four grounds, impact, check, workaround, verify, fix state, code links at v4.3.25-1, untested scope |
| `advisories/02-outside-threat-model-worth-fixing/36-LOW-qubes-manager-richtext-escaping-and-firewall-editor-fixes.md` | one sub-bullet in item 1: the same text also carries images; points to advisory 83 and #488, which was closed unmerged |
| `docs/audits/exp-u38-2026-12-14.md` | audit notes: findings table, why one security issue, the verifier's corrections, clean checks, untested scope, versions and test levels, reports |
| `proofs/QubesOS__dom0__fedora41-third-party-fix-gaps/` (83 files) | README, inventory, classification, CVE table, the first run's VM and container evidence, the verification's bare-metal, container and OpenSSL logs |
| `proofs/QubesOS__dom0__pango-markup-stack-overflow/` (14 files) | README, the Pango container runs and the bare-metal and container zenity runs |

The fix's published proof folder (`proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/`) is reused unchanged. Index pages (README.md, advisories/README.md, the folder-02 README) are not edited; the documentation lanes add links to advisory 83 and the notes page.

## Findings

| Finding | Verdict | Tag | Page | Sources |
|---|---|---|---|---|
| EXP-U38-01: the Template Manager and the backup and restore tools show UpdateVM and backup-qube text as Qt rich text, so dom0 decodes the qube's images with Qt SVG 6.8.3 and Qt PDF 6.8.3 | confirmed; the verifier widened it to backup and restore, and ran the whole Template Manager on bare metal (stock, draft fix, stock: SIGSEGV, alive, SIGSEGV) | `sec:mid` | advisory 83, notes, audit proof folder; fix: #488 (closed unmerged 15 Dec) with its published proof | EXP-U38 evidence/live/*, evidence/container/*; EXP-U38-ver raw-logs/container-qt-sinks.log, container-vg/vg-*, proof-for-publish logs/bare-metal-3arm-qvm-template-gui.log |
| EXP-U38-02: Pango 1.56.3 CVE-2026-147323 makes the known device-name and file-copy markup bugs a crash | confirmed, denial of service only; duplicate of qubes-issues#11384, desktop-linux-manager#366 (open PR) and tracker Finding 03 (tracker patch) | `bug:low` (existing items) | Pango proof folder, notes | EXP-U38 evidence/container/out/pango-*, gtk-*; EXP-U38-ver raw-logs/perf2bm-3arm-run1-with-zenity.log, container-vg/zenity-*.log |
| EXP-U38-03: the Fedora 41 base gets no updates; unfixed code that qubes can't reach (X server 21 fixes, GLib 25, OpenSSL 82) | confirmed, context, no security claim | none | notes, audit proof folder | inventory/, cve/cve-table.tsv |
| OpenSSL CVE-2026-22796 and CVE-2026-45447 on the opt-in firmware path (first run's note) | refuted: the path runs `openssl cms -verify`; both bugs are in the PKCS#7 API (OpenSSL advisories 20260127 and 20260609, the latter: "Applications using the CMS APIs for this processing are not affected") | none | notes, audit README, corrected table rows | EXP-U38-ver raw-logs/perf3bm-openssl-and-packages.log |
| Pango commit labels in the first run | corrected: 8aa2f8e9 fixes CVE-2026-147323 (pango-item.c), 25f693e3 fixes CVE-2026-147322 (break.c), as the two diffs show | none | audit README, SOURCES.md, cve tables | evidence/upstream-sources/pango-*.diff |

Duplicate state: #488 is our own PR for EXP-U38-01 and the pages link it; nothing new was prepared for it. Orchestrator note honoured: nothing queued for the repositories Marta maintains. FINDINGS-EXP-U38 queued nothing (JUDGE-QUEUE items, claimed, done and held checked at 05:2x UTC).

## What the build of the proof folders changed (build_proofs.py)

- Raw logs stay byte for byte apart from the scrub: perf3bm becomes bare-metal-dom0, perf2bm bare-metal-dom0-2, the lab test qube test-updatevm, lane names and boot IDs removed. The verifier's published copy of the bare-metal log (without its restore lines, which listed other lanes' qubes) is used, with only the machine name changed.
- The finder's tables and script comments: its own scrub had turned lane IDs into "an earlier audit lane"; they now read "an earlier audit", "this audit" and similar. The two stand-in services in evidence/live/ differ from the logged hashes only in those labels, which the README says.
- Corrected rows: OpenSSL CVE-2026-22796 and -45447 are "not fixed; not applicable to how dom0 uses it" with the reason, the openssl counts row in cve-table.md is 80 n/a and 1 opt-in, the two rows left the md list; the Pango commit labels are swapped back in cve-table.tsv, cve-table.md and SOURCES.md.
- Left out: the finder's short list `cve/reachable-and-unfixed.md` (stale proposals; the README carries the corrected short list), the finder's own README and notes, and the verifier's unit and CI logs, which tested its draft and not the sent patch.
- Not in the patch: the verifier's eight bare-metal screenshots (PNG, Git LFS) in `aws:/srv/qubes-lab/runs/completion-20261212/EXP-U38-ver/proof-for-publish/QubesOS__qubes-manager__escape-rich-text-qube-strings/screenshots/`. They show the stock Template Manager drawing the SVG and PDF and the crash, and the draft fix. If the publisher wants them, they fit in `proofs/QubesOS__dom0__fedora41-third-party-fix-gaps/evidence/verification/screenshots/` through LFS; no page refers to them now.
- `git diff --check` reports trailing whitespace in cve-table.tsv (Debian descriptions cut after a space) and a blank last line in paths.md. Both are copied data; `git apply` only warns.

## Checks

| Check | Result |
|---|---|
| style-check `--kind issue` on the four new pages | 0 FAIL on each; one WARN each, S6 on the `Models used:` line (the per-step line is one line by the tracker convention, and the checker requires it right before the disclosure, so it isn't split) |
| style-check on advisory 36 | 27 FAIL and 32 WARN, the same counts on the base file before the pointer line; all in the existing text, which this lane doesn't rewrite |
| render_md.py `--check` | 0 errors and 0 warnings on the four new pages; 3 existing warnings on advisory 36 |
| Render, desktop and phone, light and dark | looked at the advisory (desktop light), the notes page (desktop dark, phone), the audit README (phone tiles); the script table became a list after the phone render showed sideways scrolling; the five-column findings table of the notes page scrolls sideways on a phone, as on the other notes pages |
| Secret and identifier scan of docs.patch | no tokens, keys, instance IDs, lab host or qube names, lane IDs, private addresses, internal paths or boot IDs |
| Council (prose, faycalbaklouti/qubes-os-security-lab, author anthropic/claude-opus-5-5) | round 1 clean, round 2 clean, round 3 clean on the final prose (docs-prose.patch sha256 cdaa0d3e...); RESPONSES.md in each round folder of `COUNCIL/FINDINGS-EXP-U38-A2/`. After round 3 only the model lines changed, to name the critic. |

## Models per step (from the transcripts)

| Step | Model |
|---|---|
| Finding EXP-U38: inventory, classification, CVE table, VM and container runs | Claude Opus 5.5 (615 assistant turns); its first attempt: Claude Opus 5.5 (452) and Gemini 4 Neon (40) |
| Verification EXP-U38-ver: bare-metal runs, container valgrind and zenity runs, OpenSSL check, corrections | Gemini 4 Neon (230 turns) and Gemini 4 Carbon (145) |
| Patch in #488 and its live test | Claude Fable 5.2 (from its published proof page) |
| This lane, first attempt: survey, tracker clone, first copy script, first plan | Claude Fable 5.1 (29 turns, then declined) |
| This lane: proof folders, corrections, all page text, checks, council answers, deliverables | Claude Opus 5.5 (refusal fallback, 120 turns) |
| Council prose rounds 1-3 (cutter and reader) | GPT 6.3 Astra |

## Files in this lane dir

docs.patch, BASE.txt, FILES.txt, SUMMARY.md, NOTES.md, OLD-NOTES.md, PLAN.md, FACTS.md (the facts and sources given to the council), docs-prose.patch (the prose that round 3 judged), docs-prose.final.patch (the same with the final model lines), build_proofs.py, checks/ (style-check and render-check outputs), council-r1.log to council-r3.log, STATUS.
