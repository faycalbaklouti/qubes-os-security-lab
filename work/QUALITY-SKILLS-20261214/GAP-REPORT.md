# Gap report: 12 open PRs and 8 open issues against the new checklists

Every sampled PR fails the description filter (`qubes-description-quality` D6), mostly on length and folds. The code itself is mostly small and on target. The commit messages run longer than the repositories' own, and three PRs bundle a second change. Lab qube names carrying lane IDs appear in 10 of the 20 items. The 8 issues are in better shape: each has a filtered rewrite under `gap/issues/`, 225-296 visible words instead of 319-616. No public action was taken.

Sample: our most recent open items, mixed repositories (13-14 Dec 2026, read through the public API on 14 Dec). No sampled issue has a comment, so none has text a human quoted. Counts use the D6 counter: words outside `<details>` and code blocks, with links counted by path segment, the same method as FEEDBACK-ANALYSIS.md.

## 1. Results across the sample

| Check | PRs failing (of 12) | Issues failing (of 8) |
|---|---|---|
| D6.1 visible words within limit (PR 250, issue 300) | 12 (370-853 words) | 8 (319-616) |
| D6.8 folds: PR at most 2 and issue at most 1, 40 lines each | 12 (3-6 folds, longest 23-269 lines) | 4 (#11413: 4 folds; #11414, #4, #128: one fold of 41-73 lines) |
| D6.9 no internal vocabulary, folds included | 11 (nested lab, KSM, lab qube names, lane release tags) | 2 (#11414, #11412: lab qube names in the visible output) |
| D6.5 at most one limitation and one untested item visible | 7 | 2 |
| D6.7 no headings or bullets in a PR body | 4 (#50, #201, #685 headings or bullets; #1029 trade-off bullets) | 0 |
| D6.11 security grounds stated (sec items) | 1 of 5 (#1029). #26 shows only a denial of service and may not be `sec` at all | 0 of 4. #11413 shows only a denial of service and may not be `sec` |
| C5.1 commit subject at most about 60 characters | 6 of 13 commits (61-68 chars) | n/a |
| C5.1 commit body 2-8 lines | 9 of 13 commits (10-27 lines) | n/a |
| C1.5 one change per PR | 3 (#50, #26, #487 arguably) | 1 (mirage-net-xen#128: five problems) |
| C5.3 no internal tool identity in commits | 4 of 13 commits carry `Co-authored-by: sisyphus-dev-ai` | n/a |

The code-side picture is better than the text. Nine of the 12 PRs change 3-28 non-test lines. #254 follows the design marmarek asked for. The largest non-test diffs (#254 with 91 lines, #1029 with 54) have a reason the description can give in one clause.

## 2. The 12 PRs

Each entry lists the measurements, what falls short (with rule IDs), and the concrete improvement.

### [QubesOS/qubes-core-admin#1029](https://github.com/QubesOS/qubes-core-admin/pull/1029) vm/net: refuse netvm change while an HVM's emulated NIC is in use [sec:mid]
853 visible words, 4 folds (92-161 lines), 37 KB. Commit: subject 65 characters, body 16 lines, 54 non-test lines changed.
- Short of: D2.2 (more than three times the limit). D2.5 (version strings, KSM, four build variants, a seven-item "Not tested" list, a four-item trade-off list). D1.3 (a four-column table with three scenarios). D2.6 (4 long folds). D4.1 (no explicit grounds: the attacker and boundary are left to the reader). C5.1 (subject and body too long).
- Improve: use the 225-word version in FEEDBACK-ANALYSIS.md 6.1. Fold one before/after excerpt and one unit-test excerpt, and link the record. Subject: `vm/net: refuse netvm change while the emulated NIC is in use` (57). Body: 4-6 lines saying why the stubdomain's vif is the signal.

### [QubesOS/qubes-mgmt-salt#50](https://github.com/QubesOS/qubes-mgmt-salt/pull/50) Always create a new management DispVM [sec:mid]
826 visible words, 6 folds (76-250 lines), 51 KB, `### Tested` headings, two visible code blocks. Commit: 37 characters (good), body 27 lines.
- Short of: D2.2, D2.1 (headings), D2.6 (6 folds), D6.9 (lab qube names `e2e-u17r2-victim` and `u17r2_root_proof` in the visible text and about 300 times in folds). C1.5: the cleanup change for QubesOS/qubes-issues#10243 (remove a DispVM that never started, ignore `QubesVMNotFoundError`) and the shared-prefix naming fix are a second and third change in the same commit. C5.1 (body).
- Improve: split the #10243 cleanup into its own commit, or its own PR if it doesn't depend on this one. Description of about 200 words: what qubesctl does wrong, the grounds paragraph from the #11412 rewrite, the fix (a new DispVM per call, and qubesd refuses a name clash), and one result line each for stock, PR and reverted. Re-run the proof with role-named qubes (`work`, `victim-backup`) so the excerpt can be shown verbatim.

### [QubesOS/qubes-dist-upgrade#26](https://github.com/QubesOS/qubes-dist-upgrade/pull/26) Build the LVM devices file only from devices R4.2 used [sec:mid]
565 visible words, 4 folds (94-258 lines), 41 KB. Commit: 54 characters, body 11 lines, 28 non-test lines changed, no issue reference.
- Short of: D2.2, D2.6, D2.5 (the "Not tested" list includes an unrelated kernel observation, "not looked into", which raises a question the PR doesn't answer). D2.1 (no `Fixes` or `Related to` line). D4.1/D4.2: the effect shown is dom0 failing to start or create qubes, a denial of service. EXP-RULES.md treats DoS-only findings as non-security, so the priority judge should confirm `sec` or change it to `bug`. C1.5: the extra stage-3 import, which needs the new package in the R4.2 repository, is a second change.
- Improve: about 200 words. Keep the one-line "am I affected" check (`sudo grep -E "@crypt|IDTYPE=loop_file" /etc/lvm/devices/system.devices`), which helps users and maintainers. Drop the kernel remark. Add the issue reference. Ask in one sentence whether the stage-3 part is wanted, or move it to a second commit.

### [QubesOS/qubes-manager#487](https://github.com/QubesOS/qubes-manager/pull/487) settings: show and clear the PCI no-strict-reset option [bug:low]
469 visible words, 3 folds (53-91 lines), 17 KB. Commit: 55 characters, body 10 lines, 17 non-test lines, tests included.
- Short of: D2.2, D2.6, D6.9 ("nested lab"). D1.3: the 3-row table and the screenshot pair show the same thing, so one is enough for a GUI change (keep the screenshots). The testing paragraph lists counts on two branches ("291 to 293 ... 280 to 282").
- Improve: about 170 words. Paragraph 1 is already good. Keep the screenshots and drop the table. Verification: "the two new tests fail without the fix; the dialog shows and clears the option on 4.3.2 (screenshots)". Keep the cherry-pick clause and drop the test counts.

### [QubesOS/qubes-core-qrexec#263](https://github.com/QubesOS/qubes-core-qrexec/pull/263) policy: pass the resolved target to the RemoteVM transport [sec:mid]
528 visible words, 4 folds (43-143 lines), 21 KB. Commit: 58 characters, 3 non-test lines (a model small fix), tests included.
- Short of: D2.2, D2.6, D6.9 (lab qube names `a20-work`, `a20-vault-remote` and others in the visible table). D2.5 (the release4.3 offer and the explanation of why it doesn't cherry-pick take a paragraph).
- Improve: about 200 words. Lead with the symptom (QubesOS/qubes-issues#10914). Rename the grounds paragraph "Security grounds:" and keep it to three sentences. Use one 2-row table. The release4.3 offer becomes one clause. Re-run with role names (`work`, `vault-remote`, `drop-remote`).

### [QubesOS/qubes-core-agent-linux#716](https://github.com/QubesOS/qubes-core-agent-linux/pull/716) qvm-copy-to-vm.gnome: show qubes-fs-tree-check errors in a dialog [bug:mid]
370 visible words, 3 folds (28-52 lines), 8 KB. Commit: 65 characters, body 8 lines, 21 non-test lines.
- Short of: D2.2, D2.6, D6.9 (KSM), D2.5. "Not driven" lists three items, and one sentence about "a separate one-line qrexec-lib change installed" in the lab template raises a question the PR doesn't answer. C5.1 (subject length).
- Improve: about 170 words. Symptom, fix ("shows the error in a zenity dialog, as qfile-agent already does"), then one verification sentence and the screenshot. Subject: `qvm-copy-to-vm.gnome: show fs-tree-check errors in a dialog` (57). Rebuild the test template without the unrelated qrexec-lib change, or leave it out of the text.

### [QubesOS/qubes-core-admin-client#548](https://github.com/QubesOS/qubes-core-admin-client/pull/548) qvm-device: list only the selected qubes' assignments [bug:low]
372 visible words, 3 folds (25-104 lines), 13 KB. Commit: 53 characters, body 7 lines, 10 non-test lines, `Co-authored-by: sisyphus-dev-ai`.
- Short of: D2.2, D2.6, D6.9 (nested lab, KSM, `e2e-if1-pci`, and the release tag `4.3.36-1.if1lss`). D2.5 ("Not covered" list). C5.3 (internal tool identity in the commit).
- Improve: about 150 words. Keep paragraphs 1-2 nearly as they are. They are good: the symptom, then why `list_devices()` loads everything. Use a 2-row table (`-s work` before and after, `-s dom0` unchanged). Drop the trailer.

### [QubesOS/qubes-gui-daemon#201](https://github.com/QubesOS/qubes-gui-daemon/pull/201) Keep VM popups below the xfce4-screensaver lock screen [bug:mid]
540 visible words, 4 folds (23-57 lines), 12 KB, 2 bullets. Two commits, 55 and 63 characters, 6 and 28 non-test lines.
- Short of: D2.2, D2.1 (bullets narrating each commit), D1.3 (a 4-column, 3-row frame table plus a screenshot), D2.6, D6.9 (nested lab, KSM). The paragraph on QubesOS/qubes-issues#10465 is needed but runs to five sentences.
- Improve: about 220 words. One sentence per commit, saying why both are needed ("with the first alone the popup still showed in fewer frames"). A 2-row table (stock vs both commits, locked with the animated saver). The #10465 relation in two sentences.

### [QubesOS/qubes-desktop-linux-manager#368](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/368) qui-updater: refresh details pane on selection changes [bug:low]
494 visible words, 5 folds (12-34 lines), 10 KB. Commit: 54 characters, body 11 lines, 9 non-test lines, `Co-authored-by: sisyphus-dev-ai`.
- Short of: D2.2, D2.6 (5 folds), D6.9 (nested lab, KSM), D2.5 ("touches the same files as #363 and #365, and git merge-tree shows no conflicts"). C5.3.
- Improve: about 170 words. The two causes stay, one sentence each, and they are well explained. Keep one screenshot pair or one before/after line. Drop the merge-tree note and the trailer.

### [Whonix/whonix-firewall#23](https://github.com/Whonix/whonix-firewall/pull/23) enable-firewall: apply the lockdown in one transaction when possible [bug:low]
591 visible words, 3 folds (41-78 lines), 14 KB, one visible reproduction script. Commit: 68 characters, `Co-authored-by: sisyphus-dev-ai`.
- Short of: D2.2, D6.2 (sentence 1 opens with `systemctl restart whonix-firewall` and `firewall_lockdown()`), D1.3 (a 4-row table and a script), D2.6. C5.1 (subject). C5.3.
- Improve: about 200 words. Lead with the user effect: "When a whonix-firewall restart fails on a running gateway, the gateway's own traffic leaves unfiltered for a few hundred milliseconds." Then the forum report link, the one-transaction fix with its fallback, and one result line (59-95 test packets on stock, 0 with the PR). The reproduction script goes into the record. Subject: `enable-firewall: apply the lockdown in one nft transaction` (58).

### [QubesOS/qubes-core-admin-linux#254](https://github.com/QubesOS/qubes-core-admin-linux/pull/254) dom0-update: verify packages with the enabled repos' keys only [sec:mid]
675 visible words, 4 folds (164-269 lines), 60 KB, a 6-row table. Commit: 62 characters, body 21 lines, 91 non-test lines in 5 files, `Co-authored-by: sisyphus-dev-ai`.
- Good: it now implements the design marmarek proposed in his review (C6.3), and sentence 1 states the grounds.
- Short of: D2.2, D1.5 (the third paragraph restates the diff: every dnf option the helper forwards and why), D1.3 (6-row table), D2.6 (folds up to 269 lines, 60 KB of the 65 KB GitHub limit), D6.9 (KSM). C5.1 (body), C5.3.
- Improve: about 230 words. Say what breaks, that it follows the review's design, and what each part does in behaviour terms. Use a 3-row table (no update running, devel-signed package during an update, four parallel transfers). Move the option list and the dist-upgrade STAGE 2 case into the record. A 6-line commit body.

### [v4l2loopback/v4l2loopback#685](https://github.com/v4l2loopback/v4l2loopback/pull/685) Clamp bytesused of queued output buffers to the buffer length [bug:mid]
429 visible words, 3 folds (32-36 lines), 2 headings. Commit: 61 characters, 3 non-test lines.
- Good: a short reproducer, verbatim dmesg lines, and a 3-line fix. The closest of the 12 to an upstream kernel-style description.
- Short of: D2.2, D2.1 (headings), D2.6 (3 folds).
- Improve: about 200 words. Drop the headings and merge the before/after folds into one. Subject: `Clamp bytesused of queued output buffers to buffer.length` (57).

## 3. The 8 issues

| Issue | Visible words, now → proposed | Main shortfalls | Rewrite |
|---|---|---|---|
| [QubesOS/qubes-issues#11414](https://github.com/QubesOS/qubes-issues/issues/11414) [sec:low] | 328 → 296 | Grounds paragraph explains the policy mechanism instead of the attacker's gain (D4.1). Lab qube names in the only verbatim output (D6.9). | `gap/issues/QubesOS__qubes-issues__11414.md` |
| [QubesOS/qubes-issues#11413](https://github.com/QubesOS/qubes-issues/issues/11413) [sec:low] | 616 → 293 | Over the limit, 4 folds, repair and upgrade notes in full (D3.4, D3.7). DoS-only, so EXP-RULES.md says `bug`, not `sec` (D4.1). The judge must confirm. | `gap/issues/QubesOS__qubes-issues__11413.md` |
| [QubesOS/qubes-issues#11412](https://github.com/QubesOS/qubes-issues/issues/11412) [sec:mid] | 319 → 275 | Mechanism paragraph inside the summary (D3.4). Lab qube names in the visible output (D6.9). The title is fine as it is. | `gap/issues/QubesOS__qubes-issues__11412.md` |
| [QubesOS/qubes-issues#11408](https://github.com/QubesOS/qubes-issues/issues/11408) [sec:mid] | 440 → 279 | Extra log block and side notes (YubiKey, text mode, Salt pillar) in Additional information (D3.7). | `gap/issues/QubesOS__qubes-issues__11408.md` |
| [mirage/mirage-qubes#85](https://github.com/mirage/mirage-qubes/issues/85) [feat:low] | 326 → 225 | Questions carry their full investigation. Long title (D3.3). Item 4 mixes a dom0-only case with a peer case. | `gap/issues/mirage__mirage-qubes__85.md` |
| [mirage/mirage-net-xen#128](https://github.com/mirage/mirage-net-xen/issues/128) [bug:mid] | 543 → 242 | Five problems in one issue (D3.8). The rewrite keeps the one the text itself ranked first and offers the rest separately. | `gap/issues/mirage__mirage-net-xen__128.md` |
| [Kicksecure/sdwdate#60](https://github.com/Kicksecure/sdwdate/issues/60) [bug:low] | 388 → 266 | Two output blocks where one proves the point (D1.3), and template-version detail (D2.5). | `gap/issues/Kicksecure__sdwdate__60.md` |
| [Whonix/Whonix-Installer#4](https://github.com/Whonix/Whonix-Installer/issues/4) [bug:low] | 400 → 241 | A "Correction (12 Dec)" paragraph, the editing diary ryrona2 objected to on #11331 (D3.8), cut to one retraction sentence. Extra problems that #5 fixes. | `gap/issues/Whonix__Whonix-Installer__4.md` |

Each rewrite file starts with three lines for the judge (target and comment check, word counts, what changed and why). The proposed title and body follow, exactly as they should read. The rewrites use only facts already in the posted text. Where every verbatim line carried a lab qube name, the rewrite states the observed result in one sentence and links the record. A re-run with role-named qubes would allow a verbatim excerpt again.

## 4. What the judge should decide before any edit

1. Labels: #11413 and qubes-dist-upgrade#26 claim `sec` for a denial of service. EXP-RULES.md says DoS-only is non-security. The priority judge confirms or changes the tag, and the issue template follows from it.
2. Lab qube names in published traces (10 of 20 items): re-run with role names, or accept them in folds only. The skills now ask for role names when the qubes are created (C4.4).
3. `Co-authored-by: sisyphus-dev-ai` in upstream commits (4 of 13): it names an internal tool, not a person. The disclosure line already covers AI use. The recommendation is to drop it from upstream commits. That needs the workspace rule that asks for it on the tracker's fix branch to say "tracker only".
4. Edits in place follow AGENTS.md: re-read the live body first, never rewrite quoted text, and edit once per item.
