# FINDINGS-UPSTREAM-STATUS-20261217 (resumed for round 4 of the script council)

**Done.** `docs.patch` is complete, and round 4 of the script's council came back clean. GPT 6.3 Astra found no blocking point, and its verdict is "ready after the non-blocking changes". The docs loop can publish docs.patch through the gate. The script part of docs.patch (the three files under `verification/maintainer-triage/`) is byte for byte what round 4 reviewed. The other pages are what the earlier prose rounds reviewed (table below), so nothing in docs.patch is unreviewed.

On this resume I checked docs.patch again on a fresh clone of the tracker's main, `6f1b22a7a2862cd248cd0ea121f13f6bff43e81d` (BASE.txt). That commit is also GitHub's main, by `git ls-remote` just before the replay at 23:44 UTC. The two commits since the earlier base `fb7159d6f` are a proof README for QubesOS/qubes-linux-kernel#1438 and a `work/` mirror. Neither touches the patch's ten files, `docs/submissions.md`, `tools/refresh_submissions.py` or `verification/`. `git apply --check` passes, and the file is unchanged: sha256 `0f6b67a1dab75a3f5cfe9001613da2fdf11da76375f8ca282140f9b3a3e8184c`. It does three things:

1. Fixes the push gate. `verification/maintainer-triage/check_index.py` now takes our QubesOS/qubes-issues numbers from the item links of the generated `docs/submissions.md`, and keeps a hand-kept set of 8 issues opened by other people. It fails on a linked issue in neither set, and on a hand-kept entry that no checked page links any more. The old 89-number set, the comparison with the 14 Dec snapshot and the two-pass inventory are gone. The tests run `check()` itself.
2. Brings `advisories/UPSTREAM-STATUS.md` to 17 Dec 23:05 UTC (from `date -u` after the last re-check). It adds #11423, the zfs report #11424, split-gpg#125, fwupd#11617 and the netback follow-up. It also names QSB-132 on #11351's advisory page, as ORCHESTRATOR-DECISIONS.md asked.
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
| ...-CHECK, 3 | patch | GPT 6.3 Astra | blocking: titles and labels on the submissions page could grant permission | fixed and tested; round-3/RESPONSES.md |
| ...-CHECK, 4 (granted by the orchestrator) | patch, the whole script change on base 6f1b22a7a | GPT 6.3 Astra (98 s) | **clean**: no blocking point; 4 suggested edits, 5 points to keep | round-4/RESPONSES.md |

The rounds are in `/srv/lanes/council/<item>/` on aws2, and copied with their RESPONSES.md to `COUNCIL/<item>/` on the lab host. The item IDs DELTA and CHECK exist because round 3 of the main item was its last, and the council rule says every edit after a last round needs its own review by another family. Each round's artifact was exactly the text or diff that changed.

## Round 4

Round 4 reviewed `check-index-r4.patch`, the whole change of the three files under `verification/maintainer-triage/` against 6f1b22a7a. Its context (`COUNCIL-CONTEXT-check-r4.md`) held the plan, the answers to rounds 1 to 3, the interdiff since round 3 (`delta-r4.patch`) and the replay on the new base (`check-demo-5.log`). The interdiff is round 3's fix: `submitted_issue_numbers()` counts only the first cell of the generated item rows, the new test renders a page with the real generator, and the README paragraph follows round 3's wording points.

The critic agreed to keep the first-cell parser and its test, the single scan, the eight hand-kept entries, the one-sided comparison, the module constant read at import, the test helper, and the placement of the dated note.

Its four suggested edits change neither the check's behaviour nor its result, and none is applied. Round 4 was the last round, and an edit made now would ship without a review by another family. They are follow-ups for the next change to the check (next section), with their wording in round-4/RESPONSES.md.

## The gate fix

The 17 Dec failure was `FAIL: linked issues: missing=[], unexpected=[11420]`: root README.md linked our own #11420, which the hand-kept set didn't list.

| Part | Change |
|---|---|
| `check_index.py` | `OTHERS = {1962, 3437, 9084, 9717, 10558, 11050, 11308, 11352}`. `EXPECTED` is `OTHERS` plus `submitted_issue_numbers()` of `docs/submissions.md`, which reads only the item link in the first cell of each generated row. That page stays out of the link scan (`SUBMISSIONS` replaces the one-entry `GENERATED` set). `linked_issue_numbers()` scans once and always skips proofs, audit notes and advisories (and `ops/`, `skills/`, `work/`), so `inventory_numbers()` and its `include_proofs` switch are gone. The check reports `missing=OTHERS - linked` and `unexpected=linked - EXPECTED` in the old message format. The comparison with `github-issues-2026-12-14.json` is gone; the file stays as that day's record, like the 10 and 12 Dec snapshots, which no check reads. Offline, standard library, 19 insertions and 19 deletions. |
| `test_index.py` | Five tests replace the inventory test. Three call `check()` with patched sets: an issue only the submissions page lists passes, a strict link to an issue in neither set fails with `unexpected=`, and a hand-kept entry nothing links fails with `missing=`. One renders a page with the real generator and checks that only item links count. One asserts that the scan finds the log-only #9084. The suite runs in about 8 s; it was 1 s, because three tests run the whole check. |
| `verification/maintainer-triage/README.md` | The rule now has its own paragraph after the one that introduces the check. The dated 14 December note keeps only a link to that day's snapshot. Its old sentence described the old check and called our own #11402 "a thread we commented on". |

Why 8 and not the 15 the orchestrator listed, checked against each issue's author on its public GitHub page (authors-20261217.txt):

- #11310 (29 Nov) and #11402 (11 Dec) were opened by our account, so they come from the submissions page.
- #5554 (marmarek), #8753 (UndeadDevel), #10618 and #10754 (GammaSQ) and #10896 (tetrahedras) are other people's, but only proofs, audit notes and advisories link them, and those pages may cite any related issue. In the hand-kept set they would make an advisory edit that drops such a link fail the gate.
- The other 8 are other people's issues linked from pages the check holds strictly: 1962 mfc, 3437 zander, 9084 shamrockDE (from .log files), 9717 adrelanos, 10558 Euwiiwueir, 11050 bickelj, 11308 and 11352 emanruse.

Exact equality for our own issues (every issue we opened must be linked somewhere) was rejected: it fails on the base already (#11422 was linked nowhere) and after every refresh that adds a new issue, which is the failure this change removes.

One limit stays, and the README says it: the submissions page is refreshed every few hours, so a strictly checked page can link a brand-new issue of ours only after the next refresh. That's why this patch links #11423 and #11424 only from `advisories/UPSTREAM-STATUS.md`. The page as of 22:01 UTC lists 82 issues, the newest #11422. Root README row 76-MEDIUM-OPTIN points to the status page instead of #11424; the link can be added once the page lists it.

Runs on the final tree, base 6f1b22a7a, at 23:44 UTC on aws2 (check-demo-5.log with the boot ID; earlier versions in check-demo.log to check-demo-4.log):

| Run | Result |
|---|---|
| `check_index.py` | `PASS: 85 linked issues (including log-only #9084), 6383 local review links present, GUI fix coverage truthful` |
| `pytest -q test_index.py` (the gate) and `unittest discover` (CI) | 14 passed, OK |
| mutants: old equality, unexpected side dropped, missing side dropped, every URL of a row counted | each fails its own test (the old equality two); the script was restored byte for byte |
| a PR title names #1 and a page links #1 | fixed parse: `FAIL: linked issues: missing=[], unexpected=[1]`; old parse: PASS |
| base `check_index.py` on the patched docs | `FAIL: linked issues: missing=[], unexpected=[11420]` (the gate failure) |
| planted link to #1 / to our #11414 | FAIL `unexpected=[1]` / PASS |
| simulated refresh adding #11423 to the submissions page | PASS, same count |

Every plant went into a file this patch doesn't touch and was restored with `git checkout --`. Afterwards `git status` showed only the patch's files, and `git diff` was byte for byte docs.patch.

## What changed on the status page since the earlier version

| Row | Change | Evidence I checked |
|---|---|---|
| #11423 [sec:low] | new, Low "no reaction yet", linked to its proof page (it has no advisory page) | issue page (open, template labels only, no activity after opening at 22:04:55); done/ENTRY-L1-WRITER-20261217.md; proof README ("Both are opt-in.") |
| zfs | Medium "not reported yet" to Medium "no reaction yet" with #11424 [sec:mid]. The empty "Medium: not reported yet" section goes. | issue page (opened 22:20:42); done/EXP-U49-02-FABLE-A2-issue.md |
| fwupd | Low "not reported yet" to Low "no reaction yet" with fwupd/fwupd#11617 [sec:low]. The empty "Low: not reported yet" section goes. | done/EXP-U48-01-FABLE.md (opened 22:50:39); PR page at 23:05: open, nothing from anyone but us |
| #11398 Split GPG | stays "maintainer reaction, no fix"; the row now says we sent the fix as split-gpg#125 on 17 December and no maintainer has reviewed it | PR page (open); done/SPLIT-GPG-11398-PR.md (22:21:02). The page classifies by what maintainers did, so an unreviewed PR of ours doesn't move a row to "fix under review" (#11321 with core-agent-linux#704 is "no reaction yet" for the same reason). |
| xen-netback zerocopy | adds the 6.12 follow-up: the race showed up only with bridged vifs, not with the routing a Qubes net qube does; links the 6.12 proof page | done/EXP-U69-netback-zc-addendum.md (sent 22:41:31 to security@xenproject.org, in the thread of the first report); proofs/torvalds__linux__xen-netback-zerocopy-teardown-6.12/README.md, first paragraph |
| "How this was checked" | said a bot check blocked the Windows PV driver repositories; now says the xenbits web pages showed a bot check, so the repositories were read over git | git-http fetch: xenvbd master's newest commit is df4cd2c of 11 November, xenvif master's c042e3b of 29 October. Both rows hold ("no xenvbd commit since November"; Tu Dinh's series of 11 December isn't applied). I didn't get around the bot check. |
| counts | 12 / 3 / 18 / 14 / 53 / 1 = 101; High 4, Medium 30, Low 37, Not rated 18, Fixed 12 | counts script: every heading equals its bullets, every priority its sections, the table the sections |
| intro | 23:05 UTC | `date -u` after the fwupd check, the last one |

Re-checked and unchanged since 21:48 UTC: the GitHub snapshot of 22:18 UTC shows no comment, review or label by anyone else on our items since 21:40 (only #11423 and core-admin#1045 changed). heads#2295 is still an unreviewed draft last updated 15 Dec (API), mirage#243 and #244 and anaconda-addon#31 are open, and heads#1600 is unchanged since 2024. updates-status#7078 is closed with host-stable (4.3.20 is stable). #7107 (kernel 6.18.68-1) has host-cur-test only. #7112 (Xen 4.19.6-9) and #7116 (gui-daemon 4.3.21) have host-cur-test and host-sec-test. The igb lore thread holds only our 3 messages of 14:41 UTC, the SeaBIOS thread only ours, and win-pv-devel ends at our msg00083.

Not on the page, with the reason: QubesOS/qubes-core-admin#1045 [bug:mid] (opened 22:11) isn't a security finding. The #1042 revision is queued, not posted.

## Follow-ups for the orchestrator

Posted after the page's check time of 23:05, so not on it. The states and counts don't change; the next update should add them. From the queue's done records, checked during this resume at about 23:52 UTC:

- QubesOS/qubes-zfs#5 [sec:mid], "Skip qube volumes in zpool import", opened 23:14:04 (done/EXP-U49-02-FABLE-A2-pr.md): a link for the zfs row.
- The QubesOS/qubes-core-admin#1044 revision, pushed 23:13:44 (done/RESUBMIT-V3-core-admin-1029-ben3-pr1044.md), and its reply, posted 23:20:14 (done/RESUBMIT-V3-core-admin-1029-ben3-reply-1044.md), both answering ben-grande's comment of 21:15. The #6829 row still ends with his comment.
- A reply to marmarek on QubesOS/qubes-linux-kernel#1438, posted 23:29:57 (done/REV-1438-MARMAREK-reply.md). The page has no row for #1438, before or after this patch, so the next update should decide whether it belongs there.

The four edits round 4 suggested, for the next change to the check, with wording in round-4/RESPONSES.md:

- `check_index.py`: name `missing = OTHERS - actual` and `unexpected = actual - EXPECTED` once, and use the names in the condition and the message.
- `check_index.py`: split the docstring of `submitted_issue_numbers()` into two sentences.
- Triage README: say that the scan skips the submissions page itself and reads tracked Markdown, log and text files.
- Triage README: "Each issue on the short list must also have a link from a scanned file."

From the earlier prose round: the status page's state definitions could say that an unreviewed PR of ours doesn't move a row to "fix under review".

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
- These checks ran in the earlier attempt. docs.patch hasn't changed since, and the two new base commits touch none of its files, so their results stand.
- The added lines name no lab host, IP or instance. One moved line keeps the README's existing check_series.py instruction, which already names the lab path.

## Models per step

| Step | Model |
|---|---|
| Evidence re-check, page edits, the check_index.py and test_index.py change, PLAN, the check runs, RESPONSES, SUMMARY | Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`; the writer gate found Fable unavailable; no refusal fallback answered any turn) |
| This resume: fresh clone, replay on 6f1b22a7a, round-4 context, RESPONSES for rounds 3 and 4, this SUMMARY | Claude Opus 5.5 (all 175 assistant messages of the session transcript, provider anthropic) |
| Prose reviews: main item round 3, DELTA rounds 1 to 3 (cut critic and reader) | GPT 6.3 Astra |
| Patch reviews: CHECK rounds 1, 3 and 4 | GPT 6.3 Astra |
| Patch review: CHECK round 2 | Gemini 4 Neon (GPT 6.3 Astra failed with no output) |
| Earlier version of this patch: prose rounds 1 and 2 | GPT 6.3 Astra |
| render_md.py, style-check, check_index.py, pytest | tools, no model |

Lane notes: skills loaded (qubes-description-quality, clear-human-communication, qubes-code-quality, qubes-submission-council) at 23:33 UTC after this resume, as at 22:16 after the last one. No repository guide exists for the tracker. Files in the lab lane dir: docs.patch, BASE.txt, FILES.txt, this SUMMARY, STATUS, PLAN-check-index.md, authors-20261217.txt, check-demo.log to check-demo-5.log, the COUNCIL-CONTEXT files (round 4: COUNCIL-CONTEXT-check-r4.md), check-index-r4.patch and delta-r4.patch. The scratch clone on aws2 is deleted.
