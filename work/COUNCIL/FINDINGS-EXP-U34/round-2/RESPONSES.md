# Round 2 responses (FINDINGS-EXP-U34, prose)

Written by Claude Opus 5.5 on 15 December 2026. The pages were revised by Claude Fable 5.1 (15 Dec, 09:50 to 09:57 UTC) and then by Claude Opus 5.5 (15 Dec, from 10:29 UTC), and every number below was checked again against the published log. Each point has one outcome: fixed (and where), or not changed (and why).

Size: round 2 reviewed 132 new files with the pages at lines 1-616 of docs.patch. Round 3 has 133 files with the pages at lines 1-668. The pages grew because rows now carry the test conditions and limits that round 2 asked for. The one new file is `user-report-search.txt` in the initial-setup folder, the two searches that the page cites. The tracker base moved to `078ae753`, and docs.patch still adds only new files.

## GPT 6.3 Astra, blocking

1. 49 packages from the testing repository. Fixed. The update log has two transactions: `openssh-server` alone for the lab's SSH access (log lines 11-44), then the update itself (summary at line 143: 11 installed, 37 upgraded). Both pages now say: the update changed or added 48 packages, 41 from the development testing repository and 7 from the Fedora repositories. The install record lists the `openssh-server` install under the lab-only settings.
2. "every package on that ISO verifies against a key from the security pack". Fixed. The install record now says that all 1,378 RPMs have a valid signature by one of three expected keys. It says where the package check took each key from: the devel host key from the security pack, and the Fedora 41 and community-templates keys from `qubes-qubes-release` at `f5da609`, the latter equal to the security pack's key (`key-source-checks.log`, sections 3 and 4). The weekly-key section says the audit did not establish a trusted chain to that key. The "no documented way" sentence is gone.
3. "No package was built for this audit". Fixed. Both pages say that the Qubes components under test were the unmodified packages from the repositories. The regression record has a "Test inputs" section naming what the lab built (the test programs of 193, 198 and 200, the template packages of 546, the stand-in download of 254).
4. Timing and memory figures, and "That load, not Qubes, explains". Fixed. The 198 and 200 rows give no milliseconds or RSS figures ("for several seconds", "made the memory of that process grow"). Every KSM sentence now reads "KSM was on at the outer host, so these runs do not establish timing or memory figures". The causal sentence is now "Their cause was not isolated."
5. Template repositories: per-repository key checks, the self-check, the 404s. Fixed. The page says each definition names its own key file, which the log shows, and claims no enforcement. The Fedora self-check needs both repository names. The Debian self-check is added. The 404s are stated as observations, and the page says no maintainer has said whether the entries are meant to stay and that it does not claim they are wrong.
6. "A patch that applies cleanly shows that the fix is absent". Fixed. The Xen record now says the patch sets still apply to the prepared source of both builds, that this does not rule out an equivalent change under another name, and that it does not show the flaw can be reached. The title, the findings row and the self-check are narrowed to "the patch sets still apply". The independent check is named as covering build 1.18.
7. Missing test conditions in rows. Fixed: 705 names the virtual interfaces standing in for the uplink, VPN, second network card and container bridge. 710 names both IPv6 forward chains. 262 says "in a sandboxed copy". 198 says the test played a marker pattern into dom0's sound server. 546 says signature checking was off and the first install failed after it had cut the file. The rows say "reproduced", not "in full".
8. "a normal update uses two", "the backup and restore step did not run", "All runs used one boot". Fixed: the 254 row says the one enabled Qubes repository names one key. The 1000 note says the backup exited 0 and the restore exited 2. The setup section says the regression cases ran in one boot between 13:32 and 16:32 UTC, and the independent check used a fresh copy booted from 17:43 UTC.
9. Internal labels in prose and log headings. Fixed. The pages say "R4.4 development audit of 14 December 2026" and "the independent check", with no "pass" and no lab-instance glossary. The three section headings of the independent check's live log carry descriptive names, and the substitutions paragraph says so. The only remaining `exp-u34` is the notes page's file name, which the brief prescribes.
10. Instructions that promise more than the records. Fixed. The setup workaround first checks `qvm-ls default-dvm` and says what to do if it is missing. The ISO commands are both signature checks and both sums, with their prerequisites named. The RPM part points to the script. The regression record says the scripts record how each case ran and need the test inputs and helper files, and that the compiled test programs are not in the folder (their SHA-256 is in the logs).

## GPT 6.3 Astra, non-blocking

1. Lead and link narration. Fixed: the notes page opens with the result and the two exceptions follow at once. "Each finding links to its record" is gone.
2. Lead sentences, the gateway case, the metaphor. Fixed: the setup record opens "Initial setup stops when a system qube fails to start". It says a Whonix-Gateway failure skips only the last task. The key record opens with the compromised UpdateVM. "Mirror image" is replaced by the two trust directions.
3. "The same log shows". Fixed: the sentence names `source-checks.log` and says "at the last fetch of each clone, between 15:47 and 20:26 UTC". The notes page links both the installed side and the source side.
4. Second step and images. Fixed: the widget capture keeps its own time (15:27 UTC) apart from the unknown failure time. The four PNGs are in this round's inputs. I viewed all four: none shows a lab qube name, and each matches its alt text.
5. The 704 window and the 711 phases. Fixed: "In the 23 s from 5 s after that change to the reset of the rules" and "25 after the server was changed, and 13 more after DNS was set to drop". The 11 later probes are 3 in the audit and 8 in the independent check, and the failed try is excluded and named.
6. The candidate list. Fixed: "The candidate list covered eight repositories". The 25 exclusions and the 13 that were not on the list are two separate folded lists, grouped by reason and by repository.
7. Layout and disclosure. Kept as recommended.

## Claude Opus 5.5, blocking

1. The ISO key claim. Fixed, as GPT point 2.
2. The 254 key count. Fixed: both pages say the one enabled Qubes repository names one key (live log lines 52-68).

## Claude Opus 5.5, non-blocking

1. KSM sentences against rows 198 and 200. Fixed, as GPT point 4.
2. "pass". Fixed: "the first bring-up run", "the second bring-up run".
3. "in mirror image". Fixed: "the other way round" (notes) and "the reverse of the parent record" with both directions spelled out (key record).
4. "A second model family". Fixed: "A different AI model".
5. The new-connection row. Fixed: it left the findings table and is a paragraph and a regression note.
6. GUI commits. Fixed: the notes page names both `fba5824` and `b729c6e`.
7. "USB working". Fixed: "with the USB qube running, its controller attached".
8. The default disposable template. Fixed: "by the lab's note at the time" in the first paragraph. The page says the empty setting rests on that note and on the source.
9. Intended design of the template repositories. Partly fixed. The page says it may be the normal state until R4.4 gets its own repository, and it has the Debian self-check. Not done: the comparison with R4.3 development templates and the R4.2 repository. No record of such a template exists in this audit, so the page makes no claim about it. The rating is `bug:low`, the independent check's verdict, which the brief says wins.
10. The Xen fix path. Fixed: the record cites QubesOS/qubes-vmm-xen#229 and says 4.22.1 carries three of the fixes and `stable-4.22` all four, as the parent record states.
11. The 545 restore. Fixed: "The restored qube had the drop-ICMP rule, and the hash of the marker file matched."
12. "22 s". Fixed: "23 s" with the window named.
13. T6 constructions. Fixed: "Here the reproducers of the pull requests run..." and "Here the same build is seen installed and running."
14. Internal labels in the live log and the title. Fixed, as GPT point 9. Title: "Qubes OS R4.4 development version: audit of 14 December 2026".
15. "Whonix gateway". Fixed: "the Whonix-Gateway qube `sys-whonix`".
16. Bare "#255" and "#712". Fixed: `qubes-core-admin-linux#255` and `qubes-core-agent-linux#712`.
17. The second step. Fixed: the Whonix sentence sits under "Seen during bring-up", the bookkeeping sentence is gone, and the four captures show no lab qube name.
18. Links from the parent records. Not changed here: the brief forbids edits to existing pages, because one failing hunk drops the whole patch. SUMMARY.md hands it to the documentation pass.

## Found in my own check before round 3 (not raised by a critic)

- qubes-core-agent-linux#715 was retagged `[sec:mid]` on 14 December at 21:05 UTC. Its row and the count of security-tagged reproductions (eight, not seven) are updated.
- The initial-setup record said four searches found no user report. Two of the four searches were about initial setup, and the other two were about the template repositories. The page says two and links them.
- The templates record had dropped the rating to "none". It is back to `bug:low`, the independent check's verdict.
- Two pages named Claude Fable 5.2 as a reviewer. No council round had it as a critic, so it is removed from "review by".
- States: all nineteen pull requests and the four items of the key finding were still open in the snapshot of 15 December, 09:56 UTC. qubes-core-admin#1033, one of the 13 that were not on the candidate list, has since been closed without merging, and the folded list says so.
