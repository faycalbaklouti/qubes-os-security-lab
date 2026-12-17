# FINDINGS-UPSTREAM-STATUS-20261217 (resumed after the push-gate failure)

**Held for one council round.** `docs.patch` is complete and passes the tracker gate on the current main. But round 3 of the script's council, the last that council.py allows, found one blocking point. I fixed and tested it, and no critic has reviewed the fix yet. To finish: write `GRANT-ROUND-4` in `/srv/lanes/council/FINDINGS-UPSTREAM-STATUS-20261217-CHECK/` on aws2 and resume this lane, which then runs round 4 on the three changed files under `verification/maintainer-triage/`. Every docs change has had a clean round. Don't publish docs.patch before round 4 is clean.

`docs.patch` is rebuilt on a fresh clone of the tracker's main, `fb7159d6f7081823ce07beb9ed0393a83dccfa47` (BASE.txt; GitHub main at 23:04 UTC). `git apply --check` passes there, and docs.patch sha256 is `0f6b67a1dab75a3f5cfe9001613da2fdf11da76375f8ca282140f9b3a3e8184c`. It does three things:

1. Fixes the push gate. `verification/maintainer-triage/check_index.py` now takes our QubesOS/qubes-issues numbers from the item links of the generated `docs/submissions.md`, and keeps a hand-kept set of 8 issues opened by other people. It fails on a linked issue in neither set, and on a hand-kept entry that no checked page links any more. The old 89-number set, the comparison with the 14 Dec snapshot and the two-pass inventory are gone. The tests run `check()` itself.
2. Brings `advisories/UPSTREAM-STATUS.md` to 17 Dec 23:05 UTC (from `date -u` after the last re-check), adding #11423, the zfs report #11424, split-gpg#125, fwupd#11617 and the netback follow-up. It also names QSB-132 on #11351's advisory page, as ORCHESTRATOR-DECISIONS.md asked.
3. Keeps everything the earlier version of this patch did: #11351 counted as fixed by QSB-132, the EXP-U71-F02 ruling in its four places, and the index fixes.

Ten files change (FILES.txt). Nothing is renamed or moved. Nothing was pushed, posted or mailed.

## Councils

| Item, round | Kind and artifact | Critic (actual model) | Result | Answers |
|---|---|---|---|---|
| FINDINGS-UPSTREAM-STATUS-20261217, 3 | prose, all docs | GPT 6.3 Astra (cut and reader) | clean; 11 cuts, all rejected (4 landed on removed lines); reader's three questions answered | round-3/RESPONSES.md |
| ...-DELTA, 1 | prose, the two docs edits after round 3 | GPT 6.3 Astra | clean; 4 cuts, 2 accepted | round-1/RESPONSES.md |
| ...-DELTA, 2 | prose, the same plus the fwupd move and the 23:05 time | GPT 6.3 Astra | clean; 8 cuts, all rejected | round-2/RESPONSES.md |
| ...-DELTA, 3 | prose, the rewritten check paragraph of the triage README | GPT 6.3 Astra | clean; 4 cuts, all rejected | round-3/RESPONSES.md |
| ...-CHECK, 1 | patch, script, test and README | GPT 6.3 Astra | blocking: the test repeated the set arithmetic instead of running `check()` | fixed; round-1/RESPONSES.md |
| ...-CHECK, 2 | patch | GPT 6.3 Astra failed (no output, counted as not done); Gemini 4 Neon | blocking: the leftover two-pass inventory let 6 of 8 hand-kept entries survive on proof links alone; the README overstated what the check skips | both fixed; round-2/RESPONSES.md |
| ...-CHECK, 3 | patch | GPT 6.3 Astra | blocking: titles and labels on the submissions page could grant permission | fixed and tested, **not reviewed**; round-3/RESPONSES.md |

The rounds are in `/srv/lanes/council/<item>/` on aws2, and copied with their RESPONSES.md to `COUNCIL/<item>/` on the lab host. The item IDs DELTA and CHECK exist because round 3 of the main item was its last, and the council rule says every edit after a last round needs its own review by another family. Each round's artifact was exactly the text or diff that changed.

The open point in detail. tools/refresh_submissions.py writes titles and labels into the page, so a title naming another person's issue URL would have let any page link that issue (the critic reproduced it with the real generator). `submitted_issue_numbers()` now counts only the first cell of the generated item rows. On today's page it finds the same 82 numbers. A new test renders a page with the real generator and checks that only the issue row's link counts. check-demo-4.log has the replay: a page linking #1 while a PR title names #1 fails with `unexpected=[1]`, and with the old parse it passes. The same round's README suggestions are applied too (the rule in its own paragraph, a per-issue failure sentence, and a note that a new issue can be linked once the page lists it). They are part of the round-4 artifact.

## The gate fix

The 17 Dec failure was `FAIL: linked issues: missing=[], unexpected=[11420]`: root README.md linked our own #11420, which the hand-kept set didn't list.

| Part | Change |
|---|---|
| `check_index.py` | `OTHERS = {1962, 3437, 9084, 9717, 10558, 11050, 11308, 11352}`. `EXPECTED` is `OTHERS` plus `submitted_issue_numbers()` of `docs/submissions.md`. That page stays out of the link scan (`SUBMISSIONS` replaces the one-entry `GENERATED` set). `linked_issue_numbers()` scans once and always skips proofs, audit notes and advisories (and `ops/`, `skills/`, `work/`), so `inventory_numbers()` and its `include_proofs` switch are gone. The check reports `missing=OTHERS - linked` and `unexpected=linked - EXPECTED` in the old message format. The comparison with `github-issues-2026-12-14.json` is gone; the file stays as that day's record, like the 10 and 12 Dec snapshots, which no check reads. Offline, standard library, 19 insertions and 19 deletions. |
| `test_index.py` | Five tests replace the inventory test. Three call `check()` with patched sets: an issue only the submissions page lists passes, a strict link to an issue in neither set fails with `unexpected=`, and a hand-kept entry nothing links fails with `missing=`. One renders a page with the real generator and checks that only item links count. One asserts that the scan finds the log-only #9084. The suite runs in about 8 s; it was 1 s, because three tests run the whole check. |
| `verification/maintainer-triage/README.md` | The rule now has its own paragraph after the one that introduces the check. The dated 14 December note keeps only a link to that day's snapshot. Its old sentence described the old check and called our own #11402 "a thread we commented on". |

Why 8 and not the 15 the orchestrator listed, checked against each issue's author on its public GitHub page (authors-20261217.txt):

- #11310 (29 Nov) and #11402 (11 Dec) were opened by our account, so they come from the submissions page.
- #5554 (marmarek), #8753 (UndeadDevel), #10618 and #10754 (GammaSQ) and #10896 (tetrahedras) are other people's, but only proofs, audit notes and advisories link them, and those pages may cite any related issue. In the hand-kept set they would make an advisory edit that drops such a link fail the gate.
- The other 8 are other people's issues linked from pages the check holds strictly: 1962 mfc, 3437 zander, 9084 shamrockDE (from .log files), 9717 adrelanos, 10558 Euwiiwueir, 11050 bickelj, 11308 and 11352 emanruse.

Exact equality for our own issues (every issue we opened must be linked somewhere) was rejected: it fails on the base already (#11422 was linked nowhere) and after every refresh that adds a new issue, which is the failure this change removes.

One limit stays, and the README says it: the submissions page is refreshed every few hours, so a strictly checked page can link a brand-new issue of ours only after the next refresh. That's why this patch links #11423 and #11424 only from `advisories/UPSTREAM-STATUS.md`. Root README row 76-MEDIUM-OPTIN points to the status page instead of #11424; the link can be added once the page lists it.

Runs on the final tree (check-demo-4.log; earlier versions in check-demo.log, -2 and -3):

| Run | Result |
|---|---|
| `check_index.py` | `PASS: 85 linked issues (including log-only #9084), 6383 local review links present, GUI fix coverage truthful` (on fb7159d6f) |
| `pytest -q test_index.py` (the gate) and `unittest discover` (CI) | 14 passed, OK |
| mutants: old equality, unexpected side dropped, missing side dropped, every URL of a row counted | each fails its own test (the old equality two); the script was restored byte for byte |
| a PR title names #1 and a page links #1 | fixed parse: `FAIL: linked issues: missing=[], unexpected=[1]`; old parse: PASS |
| base `check_index.py` on the patched docs | `FAIL: linked issues: missing=[], unexpected=[11420]` (the gate failure) |
| planted link to #1 / to our #11414 | FAIL `unexpected=[1]` / PASS |
| simulated refresh adding #11423 to the submissions page | PASS, same count |

Every plant went into a file this patch doesn't touch and was restored with `git checkout --`. Afterwards `git status` showed only the patch's files.

## What changed on the status page since the earlier version

| Row | Change | Evidence I checked |
|---|---|---|
| #11423 [sec:low] | new, Low "no reaction yet", linked to its proof page (it has no advisory page) | issue page (open, template labels only, no activity after opening at 22:04:55); done/ENTRY-L1-WRITER-20261217.md; proof README ("Both are opt-in.") |
| zfs | Medium "not reported yet" to Medium "no reaction yet" with #11424 [sec:mid]. The empty "Medium: not reported yet" section goes. | issue page (opened 22:20:42); done/EXP-U49-02-FABLE-A2-issue.md |
| fwupd | Low "not reported yet" to Low "no reaction yet" with fwupd/fwupd#11617 [sec:low]. The empty "Low: not reported yet" section goes. | done/EXP-U48-01-FABLE.md (opened 22:50:39); PR page at 23:05: open, nothing from anyone but us |
| #11398 Split GPG | stays "maintainer reaction, no fix"; the row now says we sent the fix as split-gpg#125 on 17 December and no maintainer has reviewed it | PR page (open); done/SPLIT-GPG-11398-PR.md (22:21:02). The page classifies by what maintainers did, so an unreviewed PR of ours doesn't move a row to "fix under review" (#11321 with core-agent-linux#704 is "no reaction yet" for the same reason). The prose reader asked about this; a follow-up for the docs refresh could say it in the state definitions. |
| xen-netback zerocopy | adds the 6.12 follow-up: the race showed up only with bridged vifs, not with the routing a Qubes net qube does; links the 6.12 proof page | done/EXP-U69-netback-zc-addendum.md (sent 22:41:31 to security@xenproject.org, in the thread of the first report); proofs/torvalds__linux__xen-netback-zerocopy-teardown-6.12/README.md, first paragraph |
| "How this was checked" | said a bot check blocked the Windows PV driver repositories; now says the xenbits web pages showed a bot check, so the repositories were read over git | git-http fetch: xenvbd master's newest commit is df4cd2c of 11 November, xenvif master's c042e3b of 29 October. Both rows hold ("no xenvbd commit since November"; Tu Dinh's series of 11 December isn't applied). I didn't get around the bot check. |
| counts | 12 / 3 / 18 / 14 / 53 / 1 = 101; High 4, Medium 30, Low 37, Not rated 18, Fixed 12 | counts script: every heading equals its bullets, every priority its sections, the table the sections |
| intro | 23:05 UTC | `date -u` after the fwupd check, the last one |

Re-checked and unchanged since 21:48 UTC: the GitHub snapshot of 22:18 UTC shows no comment, review or label by anyone else on our items since 21:40 (only #11423 and core-admin#1045 changed). heads#2295 is still an unreviewed draft last updated 15 Dec (API), mirage#243 and #244 and anaconda-addon#31 are open, and heads#1600 is unchanged since 2024. updates-status#7078 is closed with host-stable (4.3.20 is stable). #7107 (kernel 6.18.68-1) has host-cur-test only. #7112 (Xen 4.19.6-9) and #7116 (gui-daemon 4.3.21) have host-cur-test and host-sec-test. The igb lore thread holds only our 3 messages of 14:41 UTC, the SeaBIOS thread only ours, and win-pv-devel ends at our msg00083.

Posted after the page's check time of 23:05, so not on it (the states and counts don't change; the next update should add them):
- QubesOS/qubes-zfs#5 [sec:mid], "Skip qube volumes in zpool import", opened 23:14:04 (done/EXP-U49-02-FABLE-A2-pr.md): a link for the zfs row.
- The #1044 revision, pushed 23:13:44 (done/RESUBMIT-V3-core-admin-1029-ben3-pr1044.md), answering ben-grande's comment of 21:15. Its reply (items/RESUBMIT-V3-core-admin-1029-ben3-reply-1044.json) wasn't posted at 23:14. The #6829 row still ends with his comment.

Not on the page, with the reason: QubesOS/qubes-core-admin#1045 [bug:mid] (opened 22:11) isn't a security finding. The #1042 revision is queued, not posted.

## Other pages

| File | Change | Why |
|---|---|---|
| `advisories/01-in-qubes-threat-model-qsb/08-MEDIUM-...md` (#11351) | an "Upstream (checked 17 December 2026)" line under the title, in the form of the QSB-128 page (02-HIGH); the Classification row names QSB-132; the Upstream row says marmarek merged #193 on 17 December and 4.3.21 is in the R4.3 testing repositories, not yet stable | ORCHESTRATOR-DECISIONS.md (22:09Z). The page said no bulletin exists and no released package has a fix. QSB-132 (the raw file on GitHub) is dated 2026-12-17, cites #11351 and names qubes-gui-daemon 4.3.21; updates-status#7116 has only the host testing labels. |
| `README.md`, row 76-MEDIUM-OPTIN | "Not reported upstream yet." becomes "Reported upstream on 17 December 2026 ([upstream status][upstream-status])." | #11424 |
| `README.md` rows 9, 67-MEDIUM-OPTIN, 69-LOW-OPTIN; folder-01 README; `proofs/README.md`; FRED proof page; retracted index | as in the earlier version of this patch | #11351 merged and QSB-132; #11420 and the win-pv-devel report of 16 Dec; the igb RFC of 17 Dec; the repaired proofs index row; the ruling |

The EXP-U71-F02 ruling appears in all four user-facing places that name the report: its proof page (bold first sentence, then "The original description and runs below remain unchanged as the record of the report."), the proofs index row, the retracted index paragraph and one sentence of the status page. The other `ibpb-entry` hits in the tracker are about the #11369 mitigations, not this report. The mail isn't quoted and its author isn't named.

## Checks

- render_md.py --check, head against base on every changed page: no new error. Two existing row-length warnings grew by about 90 characters (README row 9 to 1450, folder-01 row 20 to 1818). The proofs index ERROR (a 1353 px table) is on the base too. Screenshots looked at: status page desktop light (top, the end of Medium, Low with #11398, #11423 and netback) and phone dark top (the state table is narrow, as on the base); the 08-MEDIUM top on desktop.
- style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab, head against base on every changed page: no new FAIL or WARN. UPSTREAM-STATUS.md: 0 FAIL, 1 WARN (W11 on the unchanged `qubes-open` row, whose identifiers are what a reader types). FRED proof README: 0 FAIL, 1 WARN (models-line; this is the proof page, where the per-step list belongs). Retracted index: clean. README.md: 0 FAIL and 5 W11 WARNs on lines this patch doesn't touch. The 08-MEDIUM page (43 FAIL), folder-01 README (16), proofs README (66) and maintainer-triage README (54) carry the same findings on the base. Clearing them means rewriting those pages, which is outside this brief.
- The added lines name no lab host, IP or instance. One moved line keeps the README's existing check_series.py instruction, which already names the lab path.

## Models per step

| Step | Model |
|---|---|
| Evidence re-check, page edits, the check_index.py and test_index.py change, PLAN, the check runs, RESPONSES, SUMMARY | Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`; the writer gate found Fable unavailable; no refusal fallback answered any turn) |
| Prose reviews: main item round 3, DELTA rounds 1 to 3 (cut critic and reader) | GPT 6.3 Astra |
| Patch reviews: CHECK rounds 1 and 3 | GPT 6.3 Astra |
| Patch review: CHECK round 2 | Gemini 4 Neon (GPT 6.3 Astra failed with no output) |
| Earlier version of this patch: prose rounds 1 and 2 | GPT 6.3 Astra |
| render_md.py, style-check, check_index.py, pytest | tools, no model |

Lane notes: skills loaded (qubes-description-quality, clear-human-communication, qubes-code-quality, qubes-submission-council) at 22:16 UTC after the resume. Files in the lab lane dir: docs.patch, BASE.txt, FILES.txt, this SUMMARY, STATUS, PLAN-check-index.md, authors-20261217.txt, check-demo.log to check-demo-4.log, and the COUNCIL-CONTEXT files. The scratch clone on aws2 is deleted.
