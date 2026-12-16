# FINDINGS-EXP-U48-A2 lane notes

skills loaded: qubes-description-quality clear-human-communication qubes-submission-council qubes-code-quality(section C4/C5 proof parts; no code is written in this lane) 2026-12-16T13:51:19Z
writer model: this session runs as Claude Fable 5.2 per the brief (checked against the transcript at the end; see SUMMARY.md)
continues: FINDINGS-EXP-U48 (stranded on lanes4; it had only written NOTES.md and BASE.txt, no pages)

skills loaded: qubes-description-quality clear-human-communication qubes-submission-council (plus rules PROOF-RULES, CLARITY-RULES) 2026-12-16T13:57:05Z
writer model correction: anthropic/claude-fable-5-1 declined this turn at about 13:53Z (while reading the sources and the tracker format); the refusal fallback runs it on anthropic/claude-opus-5-5, which writes every page from here on. The line above that says Fable 5.2 is wrong.

## Work log (Claude Opus 5.5)
- Proof folders built in the clone from the finder's staged material: Heads, fwupd, and a separate AEM folder (the AEM run used its own VM). Left out: make_cpio_usb.py (proofs/linuxboot__heads__2280 has that reproduction), tamper-table.md (Gemini wrote row 9; the table is rewritten in the README), README-TODO.txt, shots 006/013 (secrets), aem-000 (adds nothing).
- Scrub mapping in SUMMARY.md. The staged logs were not scrubbed despite the finder's note (lab paths with run and lane names).
- Correction found against the raw log: the forged ROM went to a scratch folder standing in for /boot/updates (run_case.py lines 6, 34-35; matrix-run4.log line 195), not to /boot/updates as both summaries said.
- Fix states on 16 Dec: fwupd main 585094d5 (all three points unchanged), Heads master 159aefd6 (unchanged), qubes-doc 43dfee9c, LVFS stable 4547 / testing 959 components with no heads. component, heads#1600 and qubes-doc#1774 open.
- style-check --kind issue on all six pages: first run 2-3 FAIL each (link definitions after the trailer; KSM sentence without timing or memory) plus W11/S6/S11 WARNs; all fixed by moving the definitions above the models line, rewording KSM lines, splitting sentences and dropping backticks from non-essential names. Final: 0 failures, 0 warnings on all six. render_md.py --check: 0 errors, 0 warnings (two long table cells fixed with reference links).
- Council round 1 first attempt stopped: three artifacts named README.md collided in the council inputs; rerun with distinct names (proof-heads/fwupd/aem-README.md).
- Council rounds 1 and 2 clean (GPT 6.3 Astra critic and reader); responses in the round folders. Final checks after round 2: style 0/0, render 0/0, check_index PASS. Proof folders (72 files) and READMEs synced to proof-for-publish on the lab host, hashes compared.

## Session 3 (resume of 16 Dec, started 17:03Z)

skills loaded: qubes-description-quality clear-human-communication qubes-submission-council 2026-12-16T17:21:51Z
writer model: anthropic/claude-fable-5-1 (writer gate), moved by the retry engine to ai-gateway-anthropic/claude-fable-5-1 (same model, other route) at about 17:15Z; no Gemini turn.
state found: the lab host rebooted at 16:39Z and 16:45Z and its /srv/qubes-lab/runs tree was restored at 16:54Z from the tracker's work/ mirror (commit 28c8ea2cf of 15 Dec). Everything .gitignore drops is gone from the lab host: the raw *.log files, the screenshots, the .pem certificates, and this lane's deliverables (docs.patch, SUMMARY.md, FILES.txt, BASE.txt, STATUS, proof-for-publish/, not-published/). The three pages themselves survive in this host's docs.patch (checked byte for byte against the write/edit calls of the first run), the final fwupd README in work/fwupd-README.md, the heads and AEM READMEs are rebuilt from the recorded write/edit calls of the first run.

## Work log, session 3 (Claude Fable 5.1)
- Searched aws, aws2 and e2e1 for the serial logs: made on aws3 (W4 evid/), tarred to the lab host, never copied to aws2; aws3 and e2e1 time out. Lost for now.
- Rebuilt the three proof folders in a fresh clone on 2b00268b9 from the lab-host restore (text), the finder's scratch on aws2 (screenshots, matrix logs, certificates) and the first session's transcript (README texts by replay of the recorded write/edit calls; roms.sha256 and the serial windows from its prints).
- Checks: 31 screenshots equal the staged listing by name and size; matrix logs match every cited line number; fingerprints equal openssl's; no private key.
- Pages: references to the two logs now point at logs/heads-serial-excerpts.txt and logs/aem-serial-excerpts.txt, with one note per page on the loss; models lines name Claude Fable 5.1 for the notes.
- style-check 0/0 on all six after four fixes; render --check 0/0 after one reference link in the AEM table; desktop and phone renders looked at.
- Council FINDINGS-EXP-U48-A2-lostlogs round 1 clean (GPT 6.3 Astra); delta cuts adopted, two approved-fact cuts rejected, audit page names both runs. RESPONSES.md written and synced.
- docs.patch (3 pages, base 2b00268b9), FILES.txt, BASE.txt, SUMMARY.md, proof-for-publish (68 files, hashes equal) and not-published certs synced to the lab host at 2026-12-16T18:04:42Z.
