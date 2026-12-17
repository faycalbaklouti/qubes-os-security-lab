# FINDINGS-UPSTREAM-STATUS-20261217

`docs.patch` brings `advisories/UPSTREAM-STATUS.md` up to the upstream state at 17 Dec 21:48 UTC. It records the Xen security team's answer on EXP-U71-F02 where the report appears, and fixes the index rows that today's changes made wrong. Base: `b49619ae89073b897e0990d3a03cc3fa2e8e30bf` (BASE.txt). Six files change (FILES.txt); nothing is renamed or moved. Nothing was pushed, posted or mailed.

## First: a maintainer comment on our code needs an answer (priority: maintainer)

ben-grande commented on our draft QubesOS/qubes-core-admin#1044 at 21:15 UTC: https://github.com/QubesOS/qubes-core-admin/pull/1044#issuecomment-7821201640

> Ok, I don't like how it was and neither how it is now. It also doesn't fix the original issue: https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4947852989, because `detach_network` failure can break the loop also.

This lane has no credentials and owns neither #1029 nor #1044, so it didn't answer. The lane behind them (RESUBMIT-V3-core-admin-1029-ben2) should get it at maintainer priority.

## Where the page now differs from the 20:43 UTC pin

The orchestrator may want to align the pin:

1. **#11351 counts as fixed upstream.** qubes-secpack has QSB-132, drafted on 16 Dec and signed on 17 Dec at 13:42 and 13:59 UTC: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-132-2026.txt. It references QubesOS/qubes-issues#11351 and names qubes-gui-daemon 4.3.21, which is in security-testing (labels `r4.3-*-sec-test` on https://github.com/QubesOS/updates-status/issues/7116). The page's rule counts a fix as fixed upstream once "a testing repository named by a Qubes security bulletin" has it. The change list's claim that qubes-secpack had "no commit since 16 Dec" was wrong. Result: 12 fixed upstream and 3 merged but not released (the pin says 11 and 4).
2. **#11420 stays "No reaction yet".** andrewdavidwong only added labels at 13:36 UTC (`C: windows-tools`, `C: windows-vm`, `affects-4.3`; issue timeline). The page has always counted labels and triage as no answer (#11374 and #11387 with P: minor, #1042 and #6733 with a reopen), and its table now says so. Result: 14 answered and 50 with no reaction (the pin says 15 and 49). The pin's own notes already listed this inconsistency.
3. **New since the pin:** ben-grande's #1044 comment above, and andrewdavidwong's `C: other` label on #11422 at 21:11 UTC. The label is no answer, so #11422 stays "No reaction yet".

In the pin's form, the totals read: of 100 confirmed findings, 12 are fixed upstream and 3 have merged fixes awaiting a release; of the other 85, 18 have a fix under review, 14 got a maintainer answer but no fix, 50 have no reaction yet and 3 are unreported.

## What changed, page by page

### advisories/UPSTREAM-STATUS.md

The structure and file name are unchanged. The check time is 21:48 UTC, from `date -u` after the last re-check. Counts: High 4, Medium 30, Low 36, Not rated 18, Fixed 12; by state 12 / 3 / 18 / 14 / 50 / 3 = 100. A script checked every heading count against its bullets and the table against the sections.

| Row | Change | Evidence I checked |
|---|---|---|
| #11351 | from High "fix under review" to Fixed upstream (QSB-132, 4.3.21 in testing, merged by marmarek, P: critical set by andrewdavidwong) | https://github.com/QubesOS/qubes-gui-daemon/pull/193 (merged 13:55 UTC), #11351 timeline (P: major to P: critical at 13:46, closed 13:55), QSB-132, updates-status#7116 |
| #6829 | fix PRs sent but unreviewed; ben-grande asked for regression tests and for the pre-set handler to stop detaching; #1029 became the tests; draft #1044; his 21:15 answer | #1029 review threads (r4959664519, r4959710479, r4968407367, r4968934472), #1044 comment above, vmm-xen#231 and stubdom-linux#78 with no review in the snapshot |
| #6768 | from Medium "not reported yet" to "maintainer reaction, no fix": our 03:03 UTC comment, marmarek's 10:18 UTC answer | https://github.com/QubesOS/qubes-issues/issues/6768#issuecomment-7802721912 |
| SecureDrop, MSI-X race | from Medium "not reported yet" to "no reaction yet" (private reports of 17 Dec, no reply) | our action log (03:02 and 14:19 UTC) and the orchestrator's mail check |
| zfs | still not reported; the reason is now "written and wait for their final check" | JUDGE-QUEUE items EXP-U49-02-FABLE-A2-issue and -pr (queued 15:30 UTC) |
| qubes-salt-config#98 | from Medium "not reported" to Low "no reaction yet": it was filed tagged `[sec:low]`, and the page sorts by the report's tag | https://github.com/slchris/qubes-salt-config/issues/98 (snapshot: no comment by others) |
| qubes-mcp#2, #3, #4, qubes-air#123 | from Low "not reported" to "no reaction yet" | the issues (snapshot: no comment by others) |
| #11422 | new, Low "no reaction yet" | https://github.com/QubesOS/qubes-issues/issues/11422 (no comments; labels only) |
| SeaBIOS | from not reported to "no reaction yet" | list thread with only our message: https://mail.coreboot.org/archives/list/<email>/thread/A4KWOTDXN5VUJDGE5O27YZUI6IXYJWBJ/ |
| igb | from not reported to "no reaction yet" | lore Atom feed of the thread: our 3 messages only; patchwork state "new" |
| MSI enable, MSI-X mask, FRED page-fault address | from not reported to "no reaction yet" (Xen security team, 17 Dec, no reply) | our action log (14:19 and 14:20 UTC) and the orchestrator's mail check |
| xen-netback zerocopy teardown | new, Low "no reaction yet", linked to its proof; says the crash needed a test delay | proof README ("Unmodified code did not crash in any run."), action log 19:42 UTC, fact 2 |
| fwupd | still not reported; the reason is now "written and waits for its final check" | JUDGE-QUEUE item EXP-U48-01-FABLE (queued 15:30 UTC) |
| intro and table | 21:48 UTC; the "No reaction yet" definition now says labels and triage don't count as an answer; one sentence says the FRED IBPB report isn't counted, with the Xen security team's answer and a link to the retracted index | as above |
| How this was checked | adds mail.coreboot.org; says xenbits.xen.org showed a bot check, so the Windows PV driver rows rest on the win-pv-devel archive | xenbits and lore web pages answer with a proof-of-work bot page. I didn't get around it: lore's Atom feeds answer normally, and xenbits wasn't used. |
| disclosure | adds "GPT 6.3 Astra reviewed this update" | council rounds |

Rows re-checked and left unchanged: heads#2295 (draft, last update 15 Dec), mirage#243 and #244, anaconda-addon#31, #6733, the QSB-129 kernels (6.18.68-1 still only in current-testing, updates-status#7107), Xen 4.19.6-9 (updates-status#7112 still open), Wyng tags (newest still v0.8.1), win-pv-devel (newest message still msg00083), gentoo#15, split-ssh#3 and every other snapshot item (no activity by others since 02:36 UTC). The two openQA rows (mgmt-salt#50, core-admin-client#546) keep their base text, which is still exact: both PRs still have the `openqa-pending` label.

### EXP-U71-F02: the Xen security team's answer (fact 4)

It has no advisory page, so no page moved. It appears in these tracker places:

| Place | Change |
|---|---|
| `proofs/xen__x86-fred-pv-ibpb-entry/README.md` | A bold first sentence says the Xen security team answered on 17 Dec 2026 that this is intended behaviour of the FRED work, not a security issue, and that the description and runs below stay unchanged as the record of the report. The model line names who wrote and reviewed the note. This follows the tracker's #11367 practice for trace records ("kept as an observation, not as a bug fix"). The rest of the body is left as the Xen team saw it. |
| `proofs/README.md`, row of the report | The first column now ends "(answered 17 Dec: intended behaviour, not a security issue)", like the existing "(closed 13 Dec in favour of ...)" rows. |
| `advisories/retracted/README.md` | One paragraph after the #11367 one, in the same form: the answer, and that the report never had an advisory page, so the answer is at the top of its proof page. |
| `advisories/UPSTREAM-STATUS.md` | One sentence: the report isn't counted, because the Xen team answered that it's intended behaviour, with a link to the retracted index. |
| `ops/` and `work/` (ACTIONS.md, STATUS.md, lane_hosts.map, work/COUNCIL/EXP-U71-*, work/EXP-U71*, the coverage-map lanes) | Not edited: internal records mirrored from the lab, not user-facing pages. |

The mail isn't quoted and its author isn't named anywhere.

### Index pages (edited only where they now state something wrong)

| File | Change | Why |
|---|---|---|
| `README.md` row 9 | "Fix proposed, not merged" becomes "Fixed by Qubes: QSB-132", P: major becomes P: critical, "There is no official Qubes bulletin." becomes a dated sentence that 4.3.21 was still in testing on 17 Dec, and "(open)" becomes "(closed)" for #11351 and "(merged)" for gui-daemon#193; adds the `[qsb-132]` reference | merged, QSB-132, timeline |
| `README.md`, 67-MEDIUM-OPTIN (xenvbd) row | "Not reported upstream yet." becomes "Reported upstream on 16 December 2026, on win-pv-devel and in #11420."; adds the `[i11420]` reference | this was already wrong at 02:36: #11420 was opened on 16 Dec 21:13 UTC, and win-pv-devel msg00083 |
| `README.md`, 69-LOW-OPTIN (igb) row | "No fix has been sent upstream." becomes "An RFC patch series went to the igb maintainers on 17 December 2026." | lore feed, action log 14:41 UTC |
| `advisories/01-in-qubes-threat-model-qsb/README.md`, row 20 and the bulletin paragraph | P: critical; "no official Qubes bulletin" becomes fixed by QSB-132 in 4.3.21; "no bulletin exists for `08`" becomes QSB-132 as the bulletin for `08`, dated 17 Dec | QSB-132 (it has no credits line, so none is claimed) |
| `proofs/README.md`, the row before the FRED row | Repaired. The row added in 6e15b725f (17 Dec 03:27 UTC) had `xl debug-keys` usage output pasted in, with a blank line that ended the table. The FRED row and the 15 rows after it, the netback proof among them, rendered as loose text (checked in the rendered HTML, base against head). The row keeps its label and result; its lost description is replaced by the title of its proof page. | rendered page.html, base and head |

Not edited, follow-ups for the docs refresh: advisory pages that still describe the earlier upstream state (08-MEDIUM, 67-MEDIUM-OPTIN, 69-LOW-OPTIN, 79-LOW, 85-MEDIUM, 86-LOW, 87-LOW, folder 04 pages 05 to 10, 91-MEDIUM), dated "unsent when written" wording in README row 79-LOW, and folder 04's README, which lists only 01 to 04 although 05 to 10 exist.

## Checks

- **render_md.py --check** (new against base): no new error or warning anywhere. The only ERROR is the old 1353 px proofs table, also on base. Screenshots I looked at: status page desktop light and dark, phone light (tiles), crops of every changed region; FRED proof page desktop light and phone dark; retracted index bottom.
- **style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab** on every changed file:
  - UPSTREAM-STATUS.md: 0 FAIL, 1 WARN (W11 on the unchanged `qubes-open` row; its identifiers are the command, file type and service a reader types).
  - FRED proof README: 0 FAIL, 1 WARN (models-line, on base too; this page is the proof page, which is where the per-step list belongs).
  - retracted README: clean.
  - README.md: 0 FAIL, 5 W11 WARNs, all on lines this patch doesn't touch and identical on base.
  - folder-01 README and proofs README: their FAIL and WARN sets are identical on base and head (52 and 67 lines, `diff` empty). None comes from this patch: they are older em dashes, lane IDs, "nested lab", bold-label lists and a missing disclosure line in rows written by other lanes. Clearing them means rewriting two whole index pages, which this brief rules out, so they are a docs-refresh follow-up.
- **Council:** round 1 clean (reader: 0 open points). All 20 cuts and every reader point are answered in round-1/RESPONSES.md: 8 accepted (3 in variants), 10 rejected with reasons, 2 moot. The reader's three inconsistencies were fixed. Round 2 is clean too (reader: 0 open points). Its 16 cuts are all rejected with reasons in round-2/RESPONSES.md, so docs.patch is byte-identical to the round-2 input.

## Models per step

| Step | Model |
|---|---|
| Evidence re-check (GitHub API and snapshot, list archives, queue, QSB), page edits, ruling notes, index fixes, row repair, SUMMARY | Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`, this session; no refusal fallback answered any turn) |
| Council round 1, cut and reader critics | GPT 6.3 Astra (`openai/gpt-6.3-astra`) |
| Council round 2, cut and reader critics | GPT 6.3 Astra (`openai/gpt-6.3-astra`) |
| render_md.py, style-check | tools, no model |

Council files: `/srv/qubes-lab/runs/completion-20261212/COUNCIL/FINDINGS-UPSTREAM-STATUS-20261217/`.

## Applying the patch

The lab tracker moved from the base `b49619ae8` to `477f53b4d` while this lane ran. The only overlap with this patch is two proof rows that commits `8ad86e9aa` and `477f53b4d` appended to the end of `proofs/README.md`. `git apply --check` passes on `477f53b4d`, and with the row repair those two rows also render inside the table. docs.patch sha256: `0043a481429da209b6f411eeba07e209200f9848e6459adb9fe9576f1f22d8d6`.

Lane notes: skills loaded: qubes-description-quality clear-human-communication qubes-code-quality qubes-submission-council 2026-12-17T21:19Z; model claude-opus-5-5 (PI_MODEL). The scratch clone on aws2 was deleted at the end.

