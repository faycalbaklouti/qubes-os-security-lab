# Round 1 (prose): responses

Author: Claude Opus 5.5. Result: clean (reader Gemini 4 Neon, 0 open points; cut pass Gemini 4 Neon, 18 cuts). The round judged docs.patch as it was at 10:35 UTC. Two of my own corrections to the notes page and the qubes-task README were made while the round ran, so round 2 judges the exact final patch.

Size: before 25 files, 4143 added lines; after 25 files, 4166. The 23 extra lines are the qualifications listed under "Points from the moved lane's council" (stand-in image, possible overlap, label notes, permalinks for claims read from code) and the list of first-pass reads turned from a paragraph into a list.

## Cuts

1. "The agent still applies its own lists." Accepted.
2. "It only lets a caller name any RemoteVM and any service itself." Accepted; the lead already says what the caller names.
3. "The form of the lines comes from the rendered policy." Accepted; the rendered policy is linked just above.
4. ", which is line 68 of the shipped file" Accepted; the lead names line 68.
5. ", and the comments that explain it if you like" Accepted.
6. " (Linux memory deduplication)" Rejected. The notes page is read by people outside the project, and it defines the abbreviation on first use as the earlier notes page docs/audits/exp-u43-2026-12-14.md does.
7. "It ran the tests of qubes-salt-config again." Accepted; the test result is on Advisory 06 and in the proof folder.
8. "It split the security finding in two and set both ratings." Accepted; the lead and the findings table show the split.
9. "For this page, " Accepted, with the next word capitalized ("The RF Swift guide ..."). This is the lowercase start the reader saw in the cut text.
10. "Rated medium by the first two passes, lowered by the review." Accepted; "Claims that were corrected" keeps the rating change.
11. The bullet about the first pass's patches. Rejected in part. The patches are public in this repository's copy of the lab working files, so "They are not published here" was wrong and is gone. The bullet stays, shorter, because a reader who finds those patches needs to know that no one reviewed them and that the tested fix is the removal of the direct allow rules.
12. The UnlockData and RekeyData row of the clean-checks table. Accepted; the findings table and "The three claims" already carry it. The row is removed with its line, so the table stays whole (the split table the reader saw was this cut leaving a blank line; the source never had one).
13. "and on Qubes OS the qube is the security boundary. RF Swift's own Qubes check prints the same rule" Accepted. The sentence now reads "The test showed no effect outside the RF Swift template and its AppVM.", which also narrows "all of this stays inside the RF Swift qube" to what was observed. The log quote below still shows RF Swift's own statement.
14. "This run tested the default, which isn't privileged." Accepted; the results table (`privileged = false`) and "Not shown" carry it.
15. "Log 2 is the run that worked." Accepted.
16. "They are suggestions for readers." Accepted.
17. ", Linux memory deduplication," Accepted. The sentence is now "KSM was on at its host. An offline evaluation doesn't depend on memory or timing, so KSM can't change it.", consistent with the other proof READMEs.
18. The "dom0 changes" row of the qubes-task setup table. Accepted; the log shows the cleanup.

## Reader

Answers 1 to 3: no action; they summarize the patch correctly.

Answer 4, not stated: why the shared proof folder is not in the patch, why no index page changes, why one patch. Out of scope for the public pages, recorded in SUMMARY.md. The brief forbids index edits (the documentation lanes add the links), the brief asks for one docs.patch per audit, and the shared folder is published from the lane's proof-for-publish directory before docs.patch is applied.

Answer 5:
- Links to the missing proof folder: rejected as a defect. `proofs/slchris__qubes-air__direct-transport-calls/` is the writer lane's council-clean folder, copied unchanged into this lane's proof-for-publish; the publisher publishes it before applying docs.patch, or finds it already published under the same name. The link check passes with the folder in place.
- Split table and extra blank lines: not in the source, which has neither; the cut text produced them (see cuts 9, 12 and 18). Checked with `render_md.py --check` on the final pages: 0 errors.
- Index pages: rejected, the brief forbids editing them.
- Truncated file lists in `2-task-rpm-scriptlets.txt`: accepted. The capture made them so; the README now says that the two lists end in the middle of a path in the original capture.
- Reporting status of the advisories: out of scope. The writer lane's issue texts are queued for posting; the fix-state paragraphs say what was true on 16 December, and SUMMARY.md asks for the issue links once they are posted.
- `summarize.py` can't be re-run and `remote-secret2` is undefined: accepted. The README now says that the full output is in the repository's copy of the lab working files, in the `work` folder (byte-identical to the lab copy; `summarize.py` on it prints `summary.txt` exactly, checked), and explains the two RemoteVM names in the service names. A path with the audit ID can't be linked from a public page (the style check refuses it), so the location is named in words.
- Terraform policy and checkout: already disclosed in the README ("isn't in the log", "the logs don't record which checkout ran"); no change.
- `grep` and Ping commands not run as written: already disclosed on both advisories; "should print" now marks the expected results.
- Boot IDs: kept. They are random per boot, and the published proofs/alex-schose__qubes-mcp__audit-runs already carry the bare-metal one.

Answer 6, skimmed sentences: the non-QSB statements, the moved head of qubes-salt-config, the model lines, the definition of "the review", "It ran no new test on a Qubes OS system", the KSM sentence and the list of first-pass reads stay, because each holds a required fact (non-QSB status, freshness of the audited code, disclosure, evidence tier, KSM state, the clean checks with their tier). The first-pass reads are now a list. On the proof READMEs, "The machine was shared, so the run used unique names." is folded into the next sentence, the Docker Hub and `admin.vm.tag.Get` notes are one sentence each, and the PulseAudio note is one sentence. "Nothing else was changed." stays: it tells readers the logs are otherwise verbatim.

Answer 7: not applicable; these are tracker pages, not a PR. The checks are recorded in SUMMARY.md.

## Points from the moved lane's council

FINDINGS-EXP-U52 wrote pages for the same audit, ran rounds 1 to 3 (COUNCIL/FINDINGS-EXP-U52) and stopped at a blocking round 3 when its host went down. Its critics judged the same facts, so their points that apply to these pages were checked here and fixed:

- The default RF Swift container ran a stand-in Alpine image: the README lead, the results table and the notes page now say so, and "ran as root" is the default user of that image because RF Swift set none.
- Four of the five task packages that were inspected run Salt (not "each task package"); the reason the key controls dom0 is that dom0 runs every package's scriptlets as root.
- The older shaker packages are a possible overlap, not a duplicate: the audit kept only file lists.
- "ran each finding live" is now "tested parts of each live".
- The review read the bare-metal journal and the stock repository files, so "ran nothing new" is now "ran no new test on a Qubes OS system".
- Kali: the 17 removals are quoted from the Remv lines (log lines 84-122, with `dnf`), the title no longer credits one package, and the firewall chain "refuses" rather than "drops".
- The older 3isec builds were not checked for signatures; the qubes-task README says so.
- The `Exec on remote-dev2` cell says what the test showed (Ping refused) instead of implying a refused Exec.
- The parser bullet on Advisory 06 says what the parser decided instead of "the same decisions".
- The RPM checksum check, the rule renderer, `--nogpgcheck` and the GUI crash now link the source lines at the audited commits; the claim about step 10 of topic 43654 links `verify_rpm` of qvm-template at upstream `main`.
- PR #1032 is open, so the Terraform README says a fix "is proposed", not that it is fixed.
- Lines printed by the test scripts are marked as labels in each proof README, and the two escape bytes of RF Swift log 2 are shown as `^[`.
