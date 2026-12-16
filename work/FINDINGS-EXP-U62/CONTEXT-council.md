# Fact sheet for the prose council: FINDINGS-EXP-U62 tracker pages

What the draft is: the Markdown part of a patch to our own public audit tracker (github.com/faycalbaklouti/qubes-os-security-lab). It adds one audit-notes page (docs/audits/exp-u62-2026-12-15.md), four proof READMEs (proofs/<owner__repo__topic>/README.md) and a dated correction to an older entry (audit/tcb/historical-qsb-gap-components.md, Finding 06). These are tracker pages, not PR descriptions or issues: headings, tables and folds are normal there, and nothing is sent upstream. The raw logs and scripts of each proof folder are in the full patch, copied verbatim (lab names replaced by same-length role names).

Tracker conventions the pages follow (see docs/audits/exp-u57-2026-12-15.md and proofs/QubesOS__qubes-issues__11369-recheck/README.md in the tracker): audit-notes pages open with the result, then "What was audited", "How", a findings table, a section per finding, "Checked and found clean", "Not covered", reference links, a "Models used:" line and "Written with AI assistance." last. Corrections of old entries are dated notes that keep the original text readable (advisories/WORKAROUNDS.md uses "> **Correction (12 December 2026):**"; other pages use "**Status, 14 December 2026:**").

Facts, each checked against the raw logs (paths are inside the tracker clone /srv/lanes/FINDINGS-EXP-U62/tracker):

| Fact | Source |
|---|---|
| Second run: Qubes OS 4.3.2 in a KVM VM, Xen 4.19.6, dom0 kernel 6.18.66-2.qubes.fc41, ksm=0 in dom0, boot_id ad2c0b25-..., 15 Dec 2026; stock RPMs rpm -V clean before and after | proofs/*/logs/01-setup.log, logs/99-cleanup.log |
| First run: bare-metal Qubes OS 4.3.2, KSM off, kernel 6.18.64-1, boot_id 2b9452b8-... | proofs/QubesOS__qubes-desktop-linux-manager__updater-64k-line-stall/first-run/3arm-do-update-selected.log |
| Window on main: G1 and G4 end with ValueError: Separator is found, but chunk is longer than limit; G2 and G3 OK; G1 standalone text_chars=0, template 19 (40 in G2); G3 longest_line=65536 | proofs/QubesOS__qubes-desktop-linux-manager__updater-64k-line-stall/logs/gui_G*.log |
| Both update commands print the 65,536-byte qube line as a 65,561-byte line | captures/long64k_jpp_show_pipes__*.stdout (65,651 bytes each) |
| 5bcf944 (2026-07-20, "updater: migration to asyncio") is on no v* tag and not on release4.3; main version file 4.4.0 | git tag --contains (28 mm_* build tags only) |
| perform_update() enables Next only after update_selected(), which catches only CalledProcessError | qui/updater/progress_page.py at 364dc8a, lines 163-220 |
| --no-progress --show-output after a failure: 4.3.26 prints stdout under :out: and :err:, drops stderr; main prints both under both | proofs/QubesOS__qubes-core-admin-linux__vmupdate-no-progress-lost-stderr/captures/fail_noprog_show_pipes__*.stdout, real_noprog_show_pipes__*.stdout |
| Exit codes: stand-in 24; real agent without network 23, except 24 on main without --no-progress (fails at the upgrade step) | logs/02-cli-stand-in.log, logs/03-cli-real.log, logs/real_show_pipes__main.sa_log |
| qubes-issues#9449 (R4.2.2, qubes-vmupdate 4.2.28): its pasted cfm-d12:err: block repeats the cfm-d12:out: block line for line; the issue is about a KeyError | GitHub, read 16 Dec |
| Escape runs, both branches, 5 modes: 0 ESC bytes, 0 bytes above 0x7E; 54 (terminal) and 56 (pipes) tagged probe lines, 18 per qube log, none with a non-printable byte; 12 spoof lines all under the standalone prefix | proofs/QubesOS__qubes-core-admin-linux__vmupdate-qube-output-filtering/results/cli_stand-in_results.json |
| qvm-run --filter-escape-chars: ESC, \302\233 and \377 became _; BEL, CR, BS, TAB passed; the red colour codes are qvm-run's own | logs/05-extra-checks.log, qubesadmin/tools/qvm_run.py |
| NotifyUpdates: 1 sets, 0 clears; abc, 1\033[31m and 4500 digits give rc=1 with features unchanged | logs/05-extra-checks.log |
| Tray: hash(vm)==hash(name), name in {vm} and vm in {name} True; steps 2, 4, 6 leave both sets empty, on 4.3.26 and main | proofs/QubesOS__qubes-desktop-linux-manager__updates-tray-vm-name-sets/logs/05-extra-checks.log |
| First run, 4.3.26 vs main: 100,021-byte line vs 65,557; 100,012 lines vs a cut after 100,000; 12,583,265-byte dom0 log vs 10,486,075 | first-run/cli_matrix_results.json |
| 32 leaked agent archive dirs removed at cleanup, one per qube update (20 + 4 + 8 updates) | logs/99-cleanup.log |
| Verdicts: no security issue; 64 KiB stall bug:low (main only); stderr bug:low; tray claim refuted; Finding 06(b) updater half downgraded (qvm-template-gui half and part a not re-checked); own-log note no security impact | the verification run's verdicts |

Models: finding and first run by Gemini 4 Neon (ai-gateway/gemini/gemini-4-neon:xhigh); verification run by Claude Opus 5.5; these pages by Claude Opus 5.5.
