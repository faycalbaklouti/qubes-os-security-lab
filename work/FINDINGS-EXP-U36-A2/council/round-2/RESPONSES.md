# FINDINGS-EXP-U36-A2 round 2 (prose): answers

Critics that answered: Gemini 4 Neon for the cut step and the reader step. The GPT 6.3 Astra cut critic returned an empty file (1 byte), so it doesn't count. Author: Claude Opus 5.5. Result: clean, 0 open reader points. The revision below goes to round 3, because it takes the cuts and also fixes the accuracy problems that the reader's answer 5 found.

## Cuts (23)

Accepted and taken as cut (22):

1. "The other checks worked as designed." Taken.
2. Finding 3 bullet in "Where the second run changed the first". Taken: the second run didn't change finding 3.
3. "Both runs used Qubes OS in a KVM virtual machine." Taken.
4. ", and neither run measured a rate". Taken: "How often findings 3 and 6 occur" stays under Not covered.
5. ", for example while installing software in it". Taken.
6. "A fix probably keeps `active_template` out of the copy." Taken: no fix was tested, and the cause now shows where the value comes from.
7. "No patch was written or tested." (finding 2). Taken: "A fix." stays under Not covered.
8. ", as the first run did,". Taken.
9. ", which refuses the template change while the qube runs" (finding 2, Not covered). Taken.
10. Lab record, sentence listing the folder's content. Taken.
11. "Qubes OS 4.4 lets an administrator change the template...". Taken.
12. Finding 3, how it was hit in each run. Taken: the result table carries it.
13. "No patch was written or tested here." Taken.
14. ", which doesn't have the power-state cache". Taken.
15. "No patch was written or tested." (finding 5). Taken.
16. Finding 5, Not covered, second sentence. Taken.
17. ", which qubesd writes to the qube's QubesDB when it starts". Taken.
18. Finding 4 fix hint. Taken.
19. "No patch was written or tested." (finding 4). Taken.
21. "No patch was written or tested." (finding 6). Taken.
22. ", and the counts differ (40 of 150 against 1 of 400)". Taken.
23. ", because none is shipped yet". Taken.

Shortened instead (1):

20. "It didn't reproduce the third row ... Those two rows rest on the first run only." Replaced by "The other two rows rest on the first run only." It's the verdict of the page: rows 3 and 4 are first-run observations, not findings. The round-1 critic asked for that split to be stated, so one short sentence stays.

## Reader, answer 5 (what to check before merging)

1. Linked files missing from the patch. Rejected: the reader saw only the seven pages. The full docs.patch adds the 29 logs. `render_md.py --check` reports 0 broken links and 0 missing anchors on all seven pages, and the publisher dry run applied the patch on the base and on the current head. The upstream permalinks and the ArrayBolt3 comment link come from the source reads and the GitHub snapshot (FACTS.md). Linking the audit page from the indexes is the documentation lanes' job, because this lane may not edit index pages.
2. File name `exp-u36`, cross-folder logs, finding 5 split. File name rejected: the brief prescribes it, and the tracker's 25 audit pages use the same pattern (answered in round 1). Cross-folder logs rejected: each log is published once and linked from every page that uses it, and each page says why the log sits where it does. Finding 5 split rejected: the audit tracked both bugs as one item, the second run tested them in one log (f05.log), and the title names both.
3. "Each log prints every command" contradicts the pages' own notes. Accepted, fixed on all six proof pages. The sentence now says that the scripts did some steps directly, and that those show only as a result line or not at all. The pages name the places where this matters: the power-off of finding 3, the system-info call of finding 5, and the policy files of finding 6 and of the Admin API rows.
4. Finding 2: how the bad value reached `qubes.xml`, and the restart scope. Both accepted. The cause now says that the copy stores the value directly, without the property's setter (qubes/__init__.py line 785, `_property_init`), and that the setter runs only when qubesd loads `qubes.xml`. Not covered now reads "the refill path alone across a restart". The first run's restart had only direct-request entries, which the first-run section now says, and the first run removed its refill entry before any restart.
5. Finding 3 control described as "ordinary timing". Accepted: the audit page now says "in a control with early power-offs", and the proof page gives the facts. The qube powered off 0.2 to 1.4 seconds after `qvm-shutdown --wait --timeout=1`, with `shutdown_timeout` not set. The first-run row now gives that qube's `shutdown_timeout` of 60 s from the log.
6. Finding 4: the 46/52 message, the limit, and 4.3. The message was tested (f04 lines 18-20). It's now also listed under "Other observations" on the audit page. The limit is now from the source, not only from the sizes tested: `QDB_MAX_DATA` is 3,072 (qubesdb.h line 93), and the daemon refuses data of that length or more (db-cmds.c line 127). On 4.3, the audit page now says which findings need 4.4 code. The size check of finding 4 and the code of finding 5 are also on `release4.3` (vm_config.py identical, same count check, same cache event list), but no 4.3 system was run. The finding 5 page says the same.
7. Finding 6: truncated hash and the ` ... ` in the sample. Accepted: the full sha256 is on the page. The ` ... ` comes from the check, which printed `s[:40] + ' ... ' + s[-70:]` (decoded from the base64 in followup line 61), and the page now says so.
8. Reproduction steps not run as written. Accepted for finding 4: the page now lists the second run's own commands with their log line numbers, and says what ran in between. Accepted in part for finding 6: the full-disk commands are now the second run's own (f06 lines 62-70). The mixed-line steps stay a sketch, because the scripts sent those lines, and the page says so. Finding 3 stays a sketch, because the log doesn't show how the power-off was started. The page says it wasn't run as written.
9. Structure and model line. Accepted: "Where the second run changed the first" now has only findings 4, 5 and 6, in order. The finding 1 re-tag is in the findings table and under "Reports to the project". The finding 2 restart scope is under Not covered. "d2" is now a link to the log. No leading or double spaces were found in the prose outside code blocks. The model lines are corrected: GPT 6.3 Astra reviewed the plan, and Gemini 4 Neon reviewed the pages (round 2). Round 3's critics will be added after it.

Also changed after my own re-check of the Admin API rows, which the reader didn't raise. The first probe (d5, 19:15) got exit code 127 for every call to the other qube, so only the second probe (d5b, 19:28) shows the refusals. The rows now cite d5b for those and d5 only for the two calls that policy refused. The "narrow policy" refusal is called the probe's own label, and a sentence under the table says that the test policy files aren't printed.

## Reader, answer 6 (sentences skimmed)

Kept: the log-handling sentences (what was changed in the logs is a required fact, and the wrong one is fixed), "Nothing on this page was checked by hand." (a required disclosure fact), the setup sentences on each proof page (the brief requires versions and KSM state on every proof README, now shortened to two or three sentences), the security paragraphs on each proof page (round 1 asked for the reason on each proof), and the "Models used:" lines (required). Also kept are the navigation sentences that explain why a log sits in a folder, because the reader's answer 5 asked exactly that.

Deleted: "The [lab record][p-lab] has the hashes." and "The proof pages list the model for each step." (audit page), and the sentence pointing to the tag and disposable proofs in the lab record, with its two link definitions. Rewritten: the three failed-check sentences of the qubes.Log page now open with "Two checks in that log didn't run as meant.", give each check with its line numbers, and end with "The follow-up log repeats both." They stay, because a reader who opens f06.log sees those errors.

## Reader, answer 7

No fold on these tracker pages, so nothing to answer.

## Size

Prose patch before the round: 64,700 bytes. After the cuts and fixes: see round 3 inputs.
