# FINDINGS-UPSTREAM-STATUS-20261218-B

**Done.** `docs.patch` brings `advisories/UPSTREAM-STATUS.md` from its check of 18 Dec 02:13 UTC to a re-check that ended at 18 Dec 05:57 UTC (`date -u` after the last sweep). It is one file, the page itself, on base `bc5aeab6b73fb74adeb00d3b1b9321ad2e3a4b53` (BASE.txt, the lab tracker's HEAD when cloned at 05:41 UTC). `git apply --cached --check` passes on that base. docs.patch (sha256 `0ae6420d61957e620a11b03fbaaa865985cff14a7857384da38106126093b4c4`) is byte for byte the text of council round 3. No index page states a count that is now wrong, so none is edited. Nothing was pushed, posted or mailed.

## Councils

| Round | Kind and artifact | Critic (actual model) | Result | Answers |
|---|---|---|---|---|
| 1 | prose, docs.patch, with PLAN.md and the evidence table as context (COUNCIL-CONTEXT-r1.md) | GPT 6.3 Astra (cutter and reader) | clean; 2 cuts, both rejected (reasons in the answers); the reader's question whether ben-grande's #1044 comment was about #1042 accepted: "on our draft" | round-1/RESPONSES.md |
| 2 | prose, the whole patch with the interdiff since round 1 (COUNCIL-CONTEXT-r2.md, interdiff-r1-r2.patch) | GPT 6.3 Astra (cutter and reader) | clean; 1 cut, rejected; the reader's question which pull request was revised accepted: "the fix in [QubesOS/qubes-core-admin#1042]" | round-2/RESPONSES.md |
| 3 | prose, the whole patch with the interdiff since round 2 (COUNCIL-CONTEXT-r3.md, interdiff-r2-r3.patch) | GPT 6.3 Astra (cutter and reader) | **clean**; 1 cut, rejected (same meaning, and no edit may follow the last round); the reader's question whether ben-grande's feedback counts as a maintainer reaction answered from the page's definitions, no change | round-3/RESPONSES.md |

The rounds are in `/srv/lanes/council/FINDINGS-UPSTREAM-STATUS-20261218-B/` on aws2, and with their RESPONSES.md in `COUNCIL/FINDINGS-UPSTREAM-STATUS-20261218-B/` on the lab host. `git diff --shortstat` stayed "1 file changed, 6 insertions(+), 9 deletions(-)" through all rounds.

## What changed on the page

| Row or part | Verdict and change | Source files and evidence |
|---|---|---|
| Xen grant-table cache flush (EXP-U67-01) | Moved from "Medium: not reported yet" to "Medium: no reaction yet", after the other private Xen report of that section. The state text "We're rewriting the report for the Xen security team." becomes "No reply yet. Private report to the Xen security team, 18 December", the wording of the 17 December private Xen reports. The description sentence and the proof link stay. The emptied "Medium: not reported yet (1)" sub-section is removed, as the page has no empty sub-sections. | R/JUDGE-QUEUE/done/EXP-U67-gnttab-cache-flush-mail.md (sent 05:28 UTC to security@xenproject.org, no Cc, no patch or Signed-off-by, no-embargo line in the body); R/SUBMISSION-GAP-20261217/TABLE.md row EXP-U67-01 (Xen sec:mid, Qubes OS bug:low, 4.17 to 4.20); proof README unchanged since a4961130 (`git diff a4961130 HEAD` on its folder is empty) |
| QubesOS/qubes-core-admin#1042 (Low: no reaction yet) | Adds: "On 18 December we revised the fix in [QubesOS/qubes-core-admin#1042] so that an error on one qube no longer stops a change of the default net qube for the other qubes. ben-grande raised that problem on our draft [QubesOS/qubes-core-admin#1044]." The row stays under "no reaction yet": no review and no human comment on #1042. | GitHub API 05:50 UTC: force-push 03:30:07 UTC (commits 8fea635cc0 and 1f027d2fa1, committed 03:30:04 UTC); the fix commit's message ("Log QubesDB and libvirt errors instead of interrupting the shutdown or the netvm change ... a default_netvm change must still reach the other qubes"); the PR body (ben-grande "pointed out that problem for detaching the old net qube on #1044") and testing fold; reviews empty; the only comment is codecov's, edited 03:50:04 UTC; #1044 is our open draft (API 06:06 UTC) |
| linuxboot/heads#2280 (High: fix under review) | Unchanged. Our issue body (updated 03:26:53 UTC, 0 comments) now says "Heads maintainer tlaurion is working on a fix in draft PR #2295". The row already says his draft is set to close our issue, has no review and is not merged, and #2295 is unchanged (open, draft, no reviews, updated 15 Dec 16:10 UTC). | GitHub API 05:50 UTC: issues/2280 and its timeline, pulls/2295 and its reviews |
| Counts | State table: "No reaction yet" 53 to 54, "Not reported yet" 4 to 3, total 104. Sections: High 4, Medium 31 (no reaction yet 14 to 15), Low 37, Not rated 20, Fixed 12. A script checked every heading against its rows, every priority against its sub-sections and the state table against the sections. | the page |
| Intro | Only the check time: 02:13 to 05:57 UTC. The priority sentence keeps "or its planned tag when the report isn't sent yet": it is the page's rule and still true, though no rated report is unsent now (PLAN.md). | `date -u` 2026-12-18 05:57:28 UTC |

Re-checked since 02:00 UTC and unchanged (raw responses in the lane's work/recheck/ on aws2):

- GitHub search, anonymous, 05:49 UTC: `involves:faycalbaklouti`, `org:QubesOS`, `repo:linuxboot/heads` and `repo:mirage/qubes-mirage-firewall`, all `updated:>=2026-12-18T02:00:00Z`. The page's items with activity are #1042 and heads#2280 only. The other hits are QubesOS/qubes-issues#6621 and QubesOS/qubes-attachment#81, which aren't on the page. A last sweep at 05:57 UTC (updated since 05:45) found nothing. The QubesOS commit search (committer date since 02:00) found no commit.
- No new package in updates-status (#7078, #7112 and #7116 not updated), no new secpack commit (newest 17 Dec 13:59 UTC, QSB-132), no new Xen advisory (xen-announce December ends at XSA-552).
- Lists: all 11 lore thread feeds of ours end on or before 17 Dec 14:41 UTC. win-pv-devel December still ends at our msg00083, the SeaBIOS thread has 0 replies (active 17 Dec 02:40 UTC), and virglrenderer-devel's newest month is September.
- Forum: #35168 (first post last edited 2025-07-31, last post 2026-11-21), #3354 (2023-09-07, 2024-03-14) and #13749 (2023-09-07, 2026-05-20): no new posts or edits. Codeberg: Wyng #311 closed 13 Dec, updated 15 Dec, newest tag v0.8.1.
- Upstream code: xenvif and xenvbd master still c042e3b and df4cd2c, Xen staging and master both at abfac67ced (17 Dec 21:59 UTC). Linux master has one merge since 02:00 (LoongArch fixes) and QEMU master none; neither touches the reported code.
- Not checked: the audit's private inbox, which this lane can't read, so "No reply yet" on the new row rests on the send record and the orchestrator's brief of 05:41 UTC. virglrenderer's GitLab API answered with a bot check, so its commits and merge requests weren't re-read; that row's text is unchanged.

Left out, with the reason: the grant-table row doesn't state the affected range. No Xen row on the page states versions, and the linked proof page gives "Xen 4.20 and earlier" (it booted only 4.19 and read the 4.18 and 4.20 code), which agrees with the report's 4.17 to 4.20.

## Follow-ups for the orchestrator

- README.md's index row for the page gives a date, not a count, so it stays, as the brief asks.
- The findings table notes that the tracker's ACTIONS.md (commit 2c6e76279, 05:24 UTC) doesn't list the EXP-U67 mail yet; that log is the orchestrator's.

## Checks

- render_md.py `--check`: 0 errors and 0 warnings on the final page, the same as the base. I looked at the top table, the end of Medium "no reaction yet" with the new row and the Low heading, and the #1042 row in desktop light (1280 px) and phone dark (390 px) shots of the tool's page.html (work/render/ on aws2); the phone table is as narrow as on the base.
- style-check `--kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 failures and 1 warning, the same as the base. The warning is W11 on the unchanged `qubes-open` row, whose identifiers are what a reader types. One new `[low]` INFO (S2 on "Private report to the Xen security team, 17 December,") comes from the detector joining the MSI-X row with the new row below it, since list rows end without a period; no change.
- The added lines name no lab host, IP address or instance, and no internal lane or item ID. They link only references the page already defines.

## Models per step

| Step | Model |
|---|---|
| Evidence re-check, counting, page edits, PLAN.md, council contexts, RESPONSES, this SUMMARY | Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`; all 59 assistant messages of the session transcript at 06:14 UTC, after this SUMMARY was written, are provider anthropic, model claude-opus-5-5; the writer gate found Fable unavailable at start, family.note; no refusal fallback answered any turn) |
| Prose review | GPT 6.3 Astra (`openai/gpt-6.3-astra`): cutter and reader in rounds 1 to 3 |
| render_md.py, style-check, the count script | tools, no model |

Lane notes: skills loaded (qubes-description-quality, clear-human-communication about 05:43 UTC, qubes-submission-council 06:01 UTC). The clone's checkout first failed on an LFS smudge error (evidence/screenshots/dlm-363-after.png) and was restored with `GIT_LFS_SKIP_SMUDGE=1 git reset --hard HEAD`; the page has no LFS content. Files in the lab lane dir: docs.patch, BASE.txt, FILES.txt, PLAN.md, COUNCIL-CONTEXT-r1.md to -r3.md, interdiff-r1-r2.patch and interdiff-r2-r3.patch, this SUMMARY and STATUS. The scratch clone on aws2 is deleted.
