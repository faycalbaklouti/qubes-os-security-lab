# DOCS-UPSTREAM-STATUS-20261217-1430: plan

Problem: the tracker's status pages show the upstream state of 17 December 02:36 UTC. Since then the S09 fix was merged, 13 waiting findings were reported (GitHub issues, a comment on qubes-issues#6768, mails to the Xen and SecureDrop security teams and to the SeaBIOS, xen-devel and netdev lists), maintainers answered on three threads, and a non-security kernel race was reported with a fix PR. The EXP-U36 live-run proof also waits for publication.

## Options

1. Edit in place. advisories/UPSTREAM-STATUS.md: move each changed row to its new priority and state, recount every heading and the summary table, and note the 14:50 update in the opening paragraph and in "How this was checked". Update the one upstream line of each affected advisory and audit page. README: rank 9, the opening count of fixes, the stale section 1b intro, and a "17 December 2026" entry under "Recent changes". Carry the unpublished DOCS-README-STATUS-20261217 changes byte for byte, so the pages are current whichever patch lands first.
2. As 1, but leave out the other lane's changes and rely on its patch being published too.
3. Regenerate UPSTREAM-STATUS.md from an updated STATUS JSON.

Trade-offs: 1 is the smallest change that leaves every page correct by itself, and identical hunks merge cleanly in both orders; its cost is that the other lane's patch becomes empty once this one lands. 2 keeps each lane's scope but leaves three README rows and the Wyng entry stale until someone publishes that patch. 3 rewrites every row's wording, which the earlier lanes' councils already cleared, and makes the diff unreadable.

Preference of this tracker's own rules (DOCS template and the earlier status lanes): keep every fact and file name, change only what is out of date, cite the source of each change. Choice: option 1.

## Decisions inside option 1

- Priority stays the tag of the report. A report without a tag takes its advisory's rating, except that untagged reports to a security team are "not rated", as the 16 December Xen reports already are. So FRED (Xen security team) and SecureDrop (<email>) move to "not rated"; the SeaBIOS mail and three Xen mails carry `[sec:low]`/`[sec:mid]`; igb (untagged public RFC) keeps its advisory's LOW; the #6768 comment keeps MEDIUM. The page's rule sentence says this.
- S09 is "fix merged, not released": merged and in the R4.3 testing repositories (bot labels 14:04 to 14:32 UTC), but no QSB names that repository and no stable package has it, which the page's definition of "fixed upstream" needs.
- EXP-U50-01 is "maintainer reaction, no fix": marmarek proposed the approach, and our fix isn't posted.
- qubes-salt-config#98 was filed `[sec:low]`: the row moves to Low, and advisory 06 states the low rating while keeping its file name.
- docs/submissions.md is generated ("edit the script, not this page"). A hand edit would be overwritten, and the 4-hourly job would conflict with docs.patch. So it stays out of the patch, and the orchestrator runs ops/tools/refresh_submissions_job.py after publishing.
- The grant-table race: the tracker has no list of reliability findings. Its proof is already published and indexed, so the README's 17 December entry carries it, marked as no security claim, with PR #1438 and the xen-devel report (archive msg01346).
- EXP-U36: stage a byte-identical copy in this lane's proof-for-publish/ and link it from docs/audits/exp-u36-2026-12-14.md, whose "no 4.3 system was run" is now stale. The judge publishes it first with publish_and_push.py and the index row from EXP-U36-LIVE-RUN/SUMMARY.md; docs_publish.py then skips the folder. If the judge doesn't, docs_publish.py still publishes it, with its generic row.
- Facts after 14:30 that the brief didn't list but the check found are included with their times: the xen-devel report at 14:35, PR #1438 at 14:37, the igb RFC at 14:41, ben-grande's 09:03 and 09:07 answers, our 04:34 and 04:40 replies on #1029, builderv2#277 and the #15 switch to sqv at 02:13 to 02:28, and #11397 closed at 13:40.

## Decision after round 1

Round 1 (GPT 6.3 Astra): clean, 0 blocking, 9 non-blocking points, answered in round-1/RESPONSES.md. Option 1 stands. Changes: the rating rule is rewritten (tag, then advisory, then the two not-rated groups); S09 cites its labels as the evidence for "testing only"; the #6768 row links marmarek's answer and says no fix is posted; the grant-table entry names the failure and says no security impact was demonstrated; the EXP-U36 audit page keeps its 14 December limitation and adds a dated sentence; totals are reconciled by script; both patch orders are tested. #11397 drops out of the list of later facts: it closed on 16 December.

## Checks

render_md.py --check and screenshots (desktop and phone, light and dark) of every changed page; style-check --kind issue on each; a prose council on docs.patch; git apply --3way of both patches in both orders on a clean tree; .gitignore check of the staged proof folder.
