# Round 2 responses (FINDINGS-EXP-U33, prose, author anthropic/claude-opus-5-5)

`git diff --shortstat` before the revision: 28 files changed, 4156 insertions(+). After: 28 files changed, 4182 insertions(+). The diff grew by 26 lines, all in the five pages, because the critics asked for disclosures that were missing: the live attempts for other findings in the first-run log, where the stock driver hash comes from, the second prototype set, the reproduction prerequisites, the timing of the relay log, and the tier of the F02, F03 and F05 evidence. The logs and scripts did not change.

Checks done for this revision: every critic claim below was checked against the published logs and scripts. `run_all.sh` was run again on the build host, and only the H5 wrapper case differs from `models.log` (65,536 bytes instead of 4,096). `SUPPORT.md` was fetched at `xen.git` master `8deb1ca947a0` (lines 559-563 hold the Windows block frontend caveat), and QSB-082 was fetched for its Impact wording. The JUDGE-QUEUE and `docs/submissions.md` were re-read: nothing from this audit has been sent.

GPT 6.3 Astra returned no critique in this round (`failed or refused`, 157-byte file), so round 3 runs it again.

## ai-gateway/gemini/gemini-4-neon

### Blocking

1. Relay proof contradicts the log on the allowlisted Windows Update row and on "restoring" the stock relay. **Accepted, changed.** The client waits 10 s, and the relay logs `CHAN` after 20 s. `How the test works` now says so, says that a `CHAN` line shows up later than its request and that the following `CLOSE` line names the request, and says that the last request of each relay never got a `CHAN` line. The table now has a row for the pipelined case (the allowed `GET` passed in both stock runs, nothing logged for the second request, the fixed relay didn't deny it within 10 s). The allowlisted Windows Update row now says "not denied within 10 seconds" for all three relays. "Restoring the stock relay" is now "Running the stock relay again showed the bypass again".
2. Bugcheck trigger misstated. **Accepted, changed.** The advisory, the proof table and the audit corrections now say that the stock driver was restored, the disk passed its 512-byte check, and Windows crashed when the change to 4096 was repeated (log: `arm3_reverted_before ... match=True`, then the mutation, then `SECTOR_MUTATION_IO_RC rc=255`).
3. Exposure limited to Qubes Windows Tools. **Accepted, changed.** The precondition, "Am I affected?" and the workaround now name the Xen PV storage driver `xenvbd.sys`, which Qubes Windows Tools, QWT-NG and the upstream packages install. The page says that the QWT-NG driver version wasn't checked, and that the QWT-NG log shows the `Xen PV Storage Host Adapter` device.
4. Undefined "independent test". **Accepted, changed.** The advisory now says "a live test", "the leak test" and "an earlier test", and the audit page calls the passes first pass, second pass and final review.
5. Incomplete model lines. **Accepted, changed.** All five lines now read `verification by Claude Opus 5.5 and Gemini 4 Neon` and `review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Carbon, Gemini 4 Neon and Claude Fable 5.2`. The finding clause also names the prototype fixes, and on the relay and harness pages the live test and the harness runs.

### Non-blocking

1. `W2SECT_E00` is not mid-page. **Accepted.** The pages now say "the last 512 bytes of a page" and give the offset `0xE00`.
2. The opening sentence of the xenvbd proof overgeneralizes. **Accepted.** It now names the 4 KiB write and the end-of-page write, and the page-start write keeps its own sentence under the table.
3. The earlier run used eight drivers and another hash. **Accepted.** The earlier-run section now gives the eight drivers, the other certificate, the other hash and the reason (the signature is part of the file), and says the logs don't show whether both sets came from one build.
4. The runner needs `fedora-44-xfce`. **Accepted.**
5. `run_all.sh` uses a 65,536-byte H5 buffer. **Accepted, confirmed by a rerun.** `How to reproduce` says so.
6. "A final review by a different model family". **Accepted.** The phrase is gone.
7. Two QWT-NG commits; F08b evidence link. **Accepted.** The relay proof and the audit page now say that the second pass read both code paths at `fb242b3c` and that the final review read the helper again at `f30bc100` (cross-family verdicts file, F08b row). The F08b evidence cell links the relay proof.
8. Bounce-buffer copy on unaligned reads. **Accepted.** Step 4 of "What goes wrong" now covers both directions.
9. American English. **Accepted.** "behaviour" and "uninitialised" are gone.
10. W12 possessives. **Accepted.** Every listed case was rephrased. The remaining `'s` are on qubes, the attacker, a process and a person.
11. W11 in the advisory table. **Accepted.** The sentence is split.
12. W9 driver names. **Accepted.** They are in backticks throughout the audit page.
13. S11 in the bugcheck row. **Accepted.** The row has no parentheses now.
14. S2 subjects. **Accepted.** The listed subjects were rewritten.

## anthropic/claude-fable-5-2

### Blocking

1. F02 labelled source-bound although the fault is in the harness `main`. **Accepted, option 1.** The audit table labels F02 "model". The harness table says "model, see below", and a sentence explains that the division happens in `main` at line 620 of the harness, not in a copied driver function.
2. Undisclosed live tests in the first-run log. **Accepted, changed.** The xenvbd proof has a paragraph on the qrexec stderr test (all three arms, `QCLIENT_EXIT=0`, `NEW_WRAPPER_LOGS=0`) and on the 32 crafted frames that each of the first two arms sent, followed by a working ping. The audit page says the same in "How", and the F07a evidence cell adds "Live attempt: no effect seen". The advisory says "For this issue, it checked only ...".
3. Driver origin vs `package qubes-windows-tools is not installed`. **Accepted, changed.** Setup now says that the line comes from `rpm -q` in dom0, that the stock hash matches the driver the ISO in `qubes-windows-tools-4.3.0-1.fc41` installs but these logs don't show that install, and gives the `Get-FileHash` check.

### Non-blocking

1. Two prototype sets presented as one. **Accepted** (same change as Neon non-blocking 3). The page doesn't claim the same build.
2. "independent" and "a different model family". **Accepted** (same change as Neon blocking 4 and non-blocking 6).
3. Model line incomplete, and why Opus wrote the text. **Accepted.** The lines name every critic. The lane notes record each Fable decline and that the refusal fallback wrote the text.
4. "stale scatter-gather entries" is an inference. **Accepted.** It now reads "the entries past the end of its scatter-gather list" in both places.
5. The threat-model sentence has no source. **Accepted.** It now cites the QSB-082 Impact sentence ("can be attacked by that backend").
6. The worse outcome in the project's phrase. **Accepted.** "Corruption of Windows memory through reads cannot be ruled out, but no run observed a change."
7. Classification row. **Accepted.** It now reads "Security issue under the Qubes OS threat model, `sec:mid`: the leak crosses a qube boundary. This tracker keeps folder `01` for issues in common installations, so this opt-in setup goes in folder `02`."
8. A missing `xenvbd.sys` in step 2. **Accepted.** A missing file means the issue doesn't apply, and `Get-Disk` shows PV disks as `XENSRC PVDISK` (first-run log).
9. Relay details. **Accepted.** "no uplink" is gone ("No channel connected in this setup"). The two commits are explained. The `Windows 10 Enterprise Evaluation` product name is explained as the registry name that Windows 11 keeps. The display and services sentence is cut.
10. Reproduction gaps. **Accepted.** The proof now names the template, the dom0 root shell and `/root/proof/logs`, says the runner is the record "with qube and host names replaced", and says the scripts of runs 3, 5 and 6 and of the earlier run aren't published.
11. Harness README wording. **Accepted.** "This folder doesn't publish the prototype patches to the real driver sources ... Each model carries its own fixed branch in `run_all.sh`." A paragraph says that the `DPC_WATCHDOG_VIOLATION` and spinlock messages are labels written into the models, not observations.
12. Links. **Accepted.** `SUPPORT.md` is now a commit permalink, `.../8deb1ca947a01c1c2117a6a5736efb4e29046ac7/SUPPORT.md?plain=1#L559-L563` on the GitHub mirror (the same commit as xenbits master). The denial-of-service reason on the audit page links the XSA page.
13. Wording. **Accepted.** "immediately" replaces "at once", "The QWT-NG updates relay" replaces the possessive, the crash sentence names the repeated change, "Qubes OS" is the subject where the project acts, and "Those need at most" replaces the number at the sentence start.
14. Audit trims. **Accepted.** The F06 correction row is gone, a sentence explains the `U33-F..` IDs, and the run list moved from the advisory table cell into "What the tests showed".

## ai-gateway/gemini/gemini-4-carbon

### Non-blocking

1. F03 and F05 tiers. **Accepted.** The evidence cells now split "response loop: model. State wait: code only." and "controller wait: model. The other waits: code only.". The harness row is singular ("controller wait"), with a sentence that the other waits rest on reading the code.
2. Relay control row. **Accepted** (same change as Neon blocking 1).
3. Model lines and prototype authorship. **Accepted** (same change as Neon blocking 5). The finding clause names "prototype fixes".
4. Exposure scope and the detach sentence. **Accepted.** The scope covers every `xenvbd.sys` install. The workaround now tells the reader to detach an attached device with `qvm-block detach <windows-qube> <backend-qube>:<device>`, and the sentence that the attack only works while the disk is attached is gone.
5. Reproduction gaps. **Accepted.** The xenvbd proof names the template. The relay proof gives the command, says that without `-PatchedRelayCs` the fixed relay is skipped, and says that the script overwrites and deletes `UpdaterPids` under `HKLM\SOFTWARE\Qubes\UpdatesProxy` and leaves `C:\u33-qwtng` behind.
6. Lane IDs in the file name and the table. **Rejected, with the reason.** The brief fixes the path `docs/audits/exp-u33-2026-12-14.md`, and the documentation lanes will link that path. The `U33-F..` IDs stay because the published logs carry them, for example `LIVE QREXEC-WRAPPER STDERR TEST (U33-F07a)` and `TESTING SYSTEM-ONLY STAGING FOR guest_run_ps (U33-F08b)`. Without them a reader can't match a table row to its log section. The page now says what the IDs are, and other tracker pages use IDs the same way (`F7`, `PV-F3` in `40-MEDIUM-OPTIN`).
7. Opening sentence of the xenvbd proof. **Accepted** (same change as Neon non-blocking 2).
8. D0 W11, W12, S2 and S6. **Accepted.** The F06 cell now reads "code and a model", without the semicolon.

## Mechanical checks after the revision

`style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 FAIL on all five pages. Each page has one WARN, S6 on its `Models used:` line. It stays as one sentence in the format the description skill defines and judges copy, and it has to list every model of every step. `render_md.py --check`: 0 errors. The remaining warnings are the kinds accepted in round 1: link markup in table cells counted as an unbreakable run, and long prose rows in the source. The desktop and phone renders of the advisory and the audit page were looked at. `check_index.py` passes, `test_index.py` passes 10 tests, `secret_scan.py` passes on all 28 paths, and `git apply --cached --check` passes against the base tree `9ea40829`.

CHOICE: agreed with all three critics: one `sec:mid` advisory in folder `02`, nine `bug:low`, one refuted, and no prototype patches published.
