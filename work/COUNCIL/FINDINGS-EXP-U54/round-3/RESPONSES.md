# Responses to round 3 (prose), FINDINGS-EXP-U54

Author of this round's changes: Claude Opus 5.5 (Claude Fable 5.2 was unavailable when the session started). Critics: GPT 6.3 Astra (14 blocking), Gemini 4 Neon (6 blocking), and the Anthropic slot (1 blocking). The Anthropic slot was configured as Claude Fable 5.2 but ran on Claude Opus 5.5, the same model as the author, so it is not an independent review. The two independent families are OpenAI and Google.

Size: `git diff --shortstat` was "68 files changed, 8611 insertions(+)" before this round and "71 files changed, 8924 insertions(+)" after it. The diff grew by one script and one log (the errata comparison) and one tools log, because two critics asked for evidence behind the drop 2 claims. The prose of the pages grew by a few sentences of scope per page.

## New evidence for the drop 2 claims

All three critics found drop 2 claims that rest on drop 1 runs or on unlogged text. Two changes answer most of them:

- `check-drop2-errata.py` downloads the nine patch archives of OpenBSD for the errata outside the kernel, verifies the signed list of their hashes with `openbsd-80-syspatch.pub` from the image (Ed25519, `signature: OK`), checks each archive against that list, and compares every file they install with the drop 2 image. Result: 66 files, 0 the same, 48 different, 18 not in the image. That makes "drop 2 lacks the nine patches" an observation for all nine errata, not only for the four whose hashes were known.
- `check-drop2-source.sh` now logs the publication time and asset sizes from the GitHub API, the release-note lines about errata, upgrades and the two security findings, lines 63 to 66 and 85 of the drop 2 tester guide, the full header comment of the drop 2 firewall agent on IPv6, every changed line of the four update scripts between the tags (comment lines only), and the build line of the drop 2 `SERIES` file with the kernel hash. `drop2-00-tools.log` lists the tool versions.

## GPT 6.3 Astra, blocking

1. Drop 2 "still lacks the nine". **Fixed with evidence.** The errata comparison above covers all nine errata. The pages give its numbers. The sentence about 785 files now says "The drop 1 image showed the same count and date".
2. "The template's update service installs the nine patches" for both drops. **Fixed.** The advisory lead, the Fix row, the Shown row and the folder README now say that the update installed the nine in both tests of drop 1 and that drop 2 was not updated. The Workaround opens with "These steps ran on drop 1", says that the update scripts of drop 2 differ only in comment lines (logged), and says "probably" and "not tested" for drop 2.
3. "dom0 holds no update notice". **Fixed.** Precondition: "With the default settings of dom0 the automatic update check of drop 1 did not start, and drop 2 tests the same service key." The follow-on sentence says "of drop 1 did not start ... so dom0 showed no update notice". The update-check page says "probably" for drop 2, with the reason.
4. "The shipped template has no OpenBSD patch installed". **Fixed.** "records no installed OpenBSD patch". "Am I affected?" says "`syspatch` records no installed patch", and Verify says "`syspatch` reports no outstanding patch". The limit about the booted kernel stays.
5. "If it prints nothing, the first start timed out". **Fixed.** "the start during the install failed and dom0 removed the feature. In the first run that start had timed out, as the `qubesd` error above shows."
6. "the user still gets no root shell". **Fixed.** "`doas` refused the tested root shell in both runs", then the command and the answer.
7. The update-check sketch accepts failed reads and mishandles disposables. **Fixed.** The diff is gone. The page states the intended reading and points at the one drop 2 already uses for the user calls through `doas` (lines 51 to 55: on when the key is `1` or missing, off when it is `0` or cannot be read), and says that disposables need the opposite default. The audit notes no longer say that two changes would close the gap.
8. "The scripts read files only". **Fixed.** The reproduce section now says what the scripts download, delete and fetch, before the commands, with the tools and the space they need.
9. "All 54 files ... match". **Fixed.** "All 53 recovered files ... match", and the 54th, empty file is shown through the listing.
10. "The drop 1 image has the same 785 files". **Fixed** as under point 1.
11. "right after its firewall agent was stopped". **Fixed** on the net qube page lead, in its table (the row names `pkill -f qubes-firewall-pf`) and in the audit notes.
12. IPv6 claim from comment fragments. **Fixed.** The pages say that the header comment of the drop 2 firewall agent says so, link lines 14 to 21, and the log prints the whole comment. "None of this was tested." The audit notes row 6 now says "Changed in part".
13. "The template configuration is unchanged, so the start ... still runs with the default limit". **Fixed.** The import code of dom0 takes no start-up limit from a template package (linked, lines 352 to 404, read and not tested), so an install of drop 2 "probably meets the same limit". The configuration cannot set one, so "still specifies no timeout" would have implied that it can.
14. "found nothing wrong". **Fixed.** Both pages say "passed under the conditions shown". The possible crash in patch 0029 and the pre-adoption script moved to a section "Two concerns from the source reading". The five things the audit did not look into keep their own section.

## GPT 6.3 Astra, non-blocking

1. "This is the default state". **Fixed:** the lead names both images and the update result per drop.
2. The grounds table repeats the lead. **Kept.** The brief asks for the four grounds first and then the impact. The table has to stand alone for readers who jump to it.
3. "The update installs the nine". **Fixed:** "In drop 1 the update installed the nine."
4. "By the template's source", "By the tester guide". **Fixed:** "The source of both drops shows", "The tester guide says". The wrapper link points at drop 2, whose script differs only in a comment line.
5. "A fix would have to do three things". **Fixed:** "Three separate changes would address this."
6. Folder README sentence. **Fixed:** it now opens with the community scope.
7. "The first run is the audit itself", "with the task of refuting them". **Fixed:** "The first run checked ...", "A second run tried to refute the findings".
8. "Five of the seven ... unchanged". **Fixed:** "Its image and source still show the other seven findings, and three of them changed in part".
9. "did not reproduce". **Fixed:** "could not repeat ... under comparable conditions".
10. Advisory title in the base-errata link. **Fixed.**
11. "Every row ends with the kind of observation". **Fixed:** cut.
12. "the new files in dom0". **Fixed:** "files in dom0 that are newer than a marker set before the install".
13. "only the signatures were checked again". **Fixed:** the page names what was repeated and what was not.
14. Image hygiene heading. **Fixed:** "Three scripts differ from the source".
15. SSH sentence. **Fixed.**
16. Repository page lead. **Fixed:** it leads with the observed case and then gives the generalization from dom0's code.
17. "The template meets it only because". **Fixed.**
18. "The next commands of the tester guide then fail". **Fixed:** "The template then starts, but `qvm-run` fails".
19. Net qube "How to reproduce". **Fixed:** "Set up the test qubes".
20. USB "settles", "The window is". **Fixed:** "supports", "By the source, the possible window is".
21. "The last table says". **Fixed:** cut.
22. "no kernel". **Fixed:** "no kernel from dom0", here and on the checks page.
23. Unlogged size, versions and time. **Fixed:** logged as described above. The page gives about 670 MB of downloads, the package and the patch archives together.
24. Drop 2 model line. **Fixed.**
25. Evidence placement. **Kept**, as recommended.

## Gemini 4 Neon, blocking

1. Kernel hash attributed to the series. **Fixed.** The hash is in the build record of the kernel package (image check), and the `SERIES` file of drop 2 names the same hash (now logged). The page says both.
2. "Four of the patched files". **Fixed:** "Four files that the patches replace still have the hashes they have in drop 1 as shipped".
3. IPv6 and release-note claims beyond the logs. **Fixed** as under Astra 12. The release-note lines are logged now, and the pages link the release page.
4. Drop 1 results in drop 2 claims. **Fixed** as under Astra 2 and 3. Precondition now says "No numbered step of the tester guide runs `syspatch`". The `vmupdate-python3` link points at drop 2, and the log shows that only a comment line changed.
5. Drop 2 signature claim on the checks page. **Fixed:** checksum list and package signature were repeated; repository metadata, the check without the key and the key comparisons with the site and the source tree were not.
6. Drop 2 model line. **Fixed.** The model lines name every reviewer that ran: GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5.

## Gemini 4 Neon, non-blocking

1. Stale advisory title. **Fixed.**
2. Unlinked drop 2 details. **Fixed:** release page and guide lines 63 to 66 linked, the lines logged, sizes and versions logged.
3. `qubes-set-monitor-layout` in drop 2. **Fixed:** the advisory says that it has a new hash and still has the old bound.
4. Scope of the user-calls default. **Fixed:** "app qubes and disposables with a GUI", read in the image and the source, because the image copy of the script matches the source.
5. "Qubes system". **Fixed:** "Qubes OS system".
6. Possessives. **Fixed** in the three places named.
7. Heavy subjects. **Fixed** in the five places named.
8. "two tests", "made both changes". **Fixed:** "both scripts still need the key to be `1`", "applied both changes before it probed".
9. Pronoun links. **Fixed** in both places.

## Anthropic slot (ran on Claude Opus 5.5), blocking

1. The update service stated as a fix for drop 2. **Fixed** as under Astra 2, including the optional check: the update scripts of drop 2 differ from drop 1 only in comment lines, and the log shows every changed line.

## Anthropic slot, non-blocking

1. Row 6 says "Unchanged" but reports a change. **Fixed:** "Changed in part", and the lead says three changed in part.
2. Release-note and guide text not in any log. **Fixed:** logged.
3. "Not covered" names one finding of the project. **Fixed:** both.
4. Kernel hash. **Fixed** as under Gemini 1.
5. Base-errata link title. **Fixed.**
6. "the release notes say the errata are in". **Fixed:** they "list OpenBSD as "8.0, errata up to 035"".
7. "probably" for the drop 2 update check. **Fixed.**
8. "By the template code of dom0" and other `of` chains. **Fixed** for the advisory ("By dom0's code for template installs") and on the drop 2 page ("OpenBSD's patch archive", "the project's tester guide"). The `of` phrases that Gemini asked for in round 2 stay elsewhere. Both forms pass W12, which allows one possessive on a noun that is not a program.
9. "The next section says why", "The last table says". **Fixed:** both cut.
10. "the original image". **Fixed:** "based on tester drop 1 or 2 whose template has not been updated".
11. Open a public issue on the project. **Rejected for this lane.** The lane has no credentials and may not post. Another lane prepares the report through the channel that the project's `SECURITY.md` names. The advisory keeps a dated line about the report state, and SUMMARY.md lists the link as an open point for the publisher.

## Where the critics disagree

- Possessive against `of` phrase: settled by W12 as above.
- Astra would cut the grounds table's overlap with the lead, and the brief requires both. The brief wins.
