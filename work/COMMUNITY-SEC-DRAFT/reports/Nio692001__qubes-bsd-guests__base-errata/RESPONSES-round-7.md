# Responses to council round 7: EXP-U54-BSD-GUESTS-base-errata

Answered by Claude Opus 5.5 on 15 Dec 2026. Result: blocking (2 valid critiques, 6 blocking points). openai/gpt-6.3-astra: 3 blocking points; ai-gateway/gemini/gemini-4-neon: 3 blocking points, one the same as Astra's first. ai-gateway/gemini/gemini-4-carbon timed out after 900 s, so it gave no critique. The round-7 texts are kept as `advisory-round-7.md` and `contact-request-round-7.md`.

All five distinct blocking points are right and are fixed. Two of them came from my own build steps. The name map turned the mangled template name in a desktop file into an invented short name instead of the role name. The copy step for the drop 2 template check didn't replace the internal labels of our script. The other three are a missing command, a count that didn't add up, and an unconditional sentence on the proof index.

## Blocking points

1. D6 row 8, `_obsd_dtest` in fold 5 and in the bare-metal log (both critics). Fixed. The raw log has `org.qubes-os.vm._e2e_du54ver_dobsd_dt.qubes-start.desktop`: dom0 builds desktop file names from the qube name as `_` plus the name with `_` written `_u`, `-` written `_d` and `.` written `_p` (qubes-desktop-linux-common `qubesappmenus/__init__.py` lines 47-49 at `340edd2f`). The verifier's copy had replaced the plain unique name with `openbsd-8` but not this encoded form, and my map then wrote `_obsd_dtest`. The map now writes `_openbsd_d8`, the role name in the same encoding. Names and edits on the proof index says so. A scan of all three proof folders finds no other encoded qube name.
2. D2.6/D3.7, the drop 1 updater command was missing (openai/gpt-6.3-astra). Fixed: the fold-2 introduction now says "Then dom0 started the updater with `qvm-run -p -u root openbsd-8 /etc/qubes-rpc/qubes.InstallUpdatesGUI`.", copied from line 63 of `scripts/second-run-05-full-update.sh`.
3. T7, the proof index said "the template never reports updates to dom0" and that its feature "stays unset" (openai/gpt-6.3-astra). Fixed with the critic's wording: "With the default settings, the template doesn't report updates automatically. On drop 1, running the check by hand set `updates-available` to 1." The next sentence now reads "Without that feature, the update widget shows no notice for the template." The opening of the index no longer says "dom0 is never told". It says "so the template doesn't tell dom0 that the patches are waiting".
4. D6 row 8, internal vocabulary in the folds (ai-gateway/gemini/gemini-4-neon). Fixed in the log and the script, not only in the fold. The copy step now replaces "test-only prefs on our own template (memory for X in a nested lab, start timeout)" with "test settings for X and the startup timeout" (the wording of openai/gpt-6.3-astra), `guest-L2.sh` with `guest-checks.sh`, `GUEST-L2-END` with `GUEST-CHECKS-END` and `L2-DONE` with `CHECKS-DONE`. Names and edits records these replacements. Fold 5 now leaves out line 13 of the bare-metal log, the KSM setting, with a marker line. The KSM state stays in the log file and on the proof index, which the workspace rules require for every proof.
5. W8/T7, "the seven" listed six (ai-gateway/gemini/gemini-4-neon). Fixed: "Six fix the resolver, nsd, zlib, the X libraries, the X server and the X font libraries. The seventh, 005, adds the `dbupdate` tool and an updated CA certificate file." In `logs/openbsd-errata80.txt` the seven "SECURITY FIX" userland errata are 002, 005, 007, 010, 011, 015 and 020. The 005 entry reads "Add the dbupdate utility ... This erratum includes an updated /etc/ssl/cert.pem". The proof index now has the same clause about 005.

## openai/gpt-6.3-astra, non-blocking

1. Keep `[sec:mid]`. Kept.
2. Title. Declined, as for ai-gateway/gemini/gemini-4-neon point 6: one critic asks for a longer title (83 characters before the tag) and one for a shorter one. The current title has both facts in 77 characters, and the skill judges titles by content, not length.
3. S6/W7, the attacker sentence. Fixed. The first sentence is the critic's wording: "A malicious net qube or an attacker on the network path can forge DNS answers." The second keeps the phrase QSBs use for a plausible path (SECURITY-WRITING section 4), not "may then be vulnerable": "Either can attempt to exploit that overflow when a program in an OpenBSD qube looks up a name." ai-gateway/gemini/gemini-4-neon asked for the split too.
4. Versions, tester-only note, nine and seven, README row, drop 1 kernel scope. Kept.
5. "and dom0 doesn't with its default settings". Fixed: "and by default dom0 doesn't". I didn't take "leaves the service key unset" here, because the text introduces that key only two paragraphs later.
6. The widget and updater sentence. Fixed with the critic's modality: "From the dom0 code, I'd expect no notice in the update widget and no preselection in the Qubes Update tool." I kept both tools, because the proof page cites separate code for each.
7. Table and static programs. Kept.
8. "The static programs should be built against the patched libraries". Declined: D0 W4 gives advice with "should". The two suggestions around it use the same form ("The agent should start", "A new drop could also ship").
9. "So the tester guide is wrong". Fixed in the critic's form: "The tester guide says that X is only updated with a new template package (lines 67-68, 85), but on drop 1 `syspatch` installed the three X errata 007, 010 and 020." The drop 1 update log lists 007_xlibs, 010_xserver and 020_xfontlibs as installed.
10. The reinstall sentence. Fixed with the critic's wording in fold 1: "The first installation timed out during startup, so I reinstalled the template with `qvm-template install --skip-start`." The drop 2 row of the index now says the same.
11. "memory for X in a nested lab". Fixed, see blocking point 4.
12. `TRACKER_SHA`. Kept; POSTING.md item 1.
13. The contact request's question. Fixed with the critic's wording: "Could you enable private vulnerability reporting or tell me where to send a report privately?" The sentence "I'd like to send a security report." is gone.
14. Model lines. Kept.
15. Repository precedent. Agreed; no change.

Choice (one private advisory; while reporting stays off, only the contact request): kept. At 13:25 UTC `GET /repos/Nio692001/qubes-bsd-guests/private-vulnerability-reporting` still answered `{"enabled": false}`.

## ai-gateway/gemini/gemini-4-neon, non-blocking

1. W7/T2, "the manual check". Fixed: "On drop 1, running the check by hand set `updates-available` to 1."
2. The summary sentence "I verified that the shipped resolver lacks the fix in drop 1 and in drop 2." Removed. Its "what was shown" ground now sits in the observation that followed it: "I tested both templates as shipped on Qubes OS 4.3.2, and `syspatch -l` listed no patch in either." The checker looks for that ground in the first paragraph.
3. S6, the attacker sentence. Fixed, see Astra point 3.
4. T7, the drop scope of `qgui-xwin`. Fixed: the sentence now comes before the drop 2 sentence and is scoped: "In drop 1 the third, `qgui-xwin`, is stripped, so I couldn't check it by symbol name." The static section of the index now says "In drop 1, `qgui-xwin` is stripped".
5. W7, "for it". Fixed: "dom0 showed no `updates-available` feature for the template".
6. Title length. Declined, see Astra point 2.
7. Fold 4 source and the libc hash in fold 5. Fixed. Fold 4 now starts "Lines 14-17 and 40-61 of `logs/second-run-02-file-comparison.log` on the proof page:". Fold 5's introduction says that the libc hash there was taken in the running template, "probably because OpenBSD relinks libc at every boot", linking `reorder_libs` in OpenBSD's `/etc/rc` (lines 177-262 at `455d0c23`). It's marked "probably" because our logs don't record the relink at boot.
8. The limitation sentences. Kept apart from the removed summary sentence: each bounds a different claim (no exploit; the bound read from image files; the screen not checked; the drop 2 updater not run; no change built or tested).
9. The contact request. Partly fixed: the body now opens with the setting, "Private vulnerability reporting is switched off for this repository, so its Security tab has no "Report a vulnerability" button." The version fields stay, because the repository's Bug form requires Guest, the template version, Area, Kind of qube and the Qubes OS version (`.github/ISSUE_TEMPLATE/bug.yml` at `7824c4d`).
10. Posting checks. Kept; POSTING.md items 1 and 9.

## Checks

`style-check.txt`: advisory 0 failures, 1 warning (the `Models used:` line); contact request 0 failures, 0 warnings. Proof index: 0 failures, 2 warnings (line 69, the three static program names, and the `Models used:` line). Leftover scan of the three proof folders, with the extra pattern `obsd_dtest|guest-L2|nested lab|L2-DONE`: 0.
