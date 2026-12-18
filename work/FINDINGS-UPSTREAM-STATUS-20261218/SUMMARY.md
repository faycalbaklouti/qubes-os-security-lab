# FINDINGS-UPSTREAM-STATUS-20261218

**Done.** `docs.patch` brings `advisories/UPSTREAM-STATUS.md` from its check of 17 Dec 23:05 UTC to a re-check that ended at 18 Dec 02:13 UTC (`date -u`). It is one file, the page itself, applied on base `ba67de83e1534a3b8255391350b2e03ff882e1f7` (BASE.txt). That commit was GitHub's main by `git ls-remote` at 02:00 UTC. No index page states a count that is now wrong, so none is edited. Nothing was pushed, posted or mailed.

## Councils

| Round | Kind and artifact | Critic (actual model) | Result | Answers |
|---|---|---|---|---|
| 1 | prose, docs.patch, with PLAN.md and the evidence table as context | GPT 6.3 Astra (cutter and reader) | clean; 22 cuts: 10 on unchanged wording rejected by the delta rule, 7 more rejected, 2 accepted, 3 accepted with changes or in part; the reader's question on the Codeberg link accepted | round-1/RESPONSES.md |
| 2 | prose, the whole patch with the interdiff since round 1 | GPT 6.3 Astra (cutter and reader) | clean; 5 cuts: 2 accepted (the plural "them" after a singular note, and "every issue ... GitHub API" next to the Codeberg issue), 3 rejected; the reader's question on the unsent report's priority accepted as one clause | round-2/RESPONSES.md |
| 3 | prose, the whole patch with the interdiff since round 2 | GPT 6.3 Astra (cutter and reader) | **clean**; 1 cut, rejected (same meaning, and no edit may follow the last round) | round-3/RESPONSES.md |

The rounds are in `/srv/lanes/council/FINDINGS-UPSTREAM-STATUS-20261218/` on aws2, and with their RESPONSES.md in `COUNCIL/FINDINGS-UPSTREAM-STATUS-20261218/` on the lab host. docs.patch (sha256 `4b789979e3231f744e661c4ab1381e1bafff6fc5989379fa8d45b83393ff18e5`) is byte for byte the text of round 3. `git apply --check` passes on the base, and the patch reapplies byte for byte.

## What changed on the page

| Row or part | Verdict and change | Source files and evidence |
|---|---|---|
| Counts | 12 fixed, 3 merged not released, 18 under review, 14 maintainer reaction, 53 no reaction, 4 not reported: 104 (was 101). High 4, Medium 31 (was 30), Low 37, Not rated 20 (was 18), Fixed 12. A script checked that every heading equals its rows, every priority the sum of its sub-sections, and the state table the sections. | the page |
| Why 104 | The findings table behind the page (R/SUBMISSION-GAP-20261217/TABLE.md, the source of the page's first 98 rows) counts 105 since 18 Dec 02:00 UTC. The page leaves out the FRED report by the Xen team's ruling, so 104. The three new rows are the table's held items that the page didn't count. | TABLE.md, sections Held and Fixed |
| zfs (#11424, Medium: no reaction yet) | Adds QubesOS/qubes-zfs#5 and two sentences: its first CI run failed on a DNS error while pulling a container image, and outside CI the packages from that run install without errors (proof link). No comment, review or label from anyone. | GitHub data (snapshot 01:29 UTC, search 02:04 UTC); GitLab pipeline 3215604896 (install job 19099541445: `dial tcp: lookup cdn.registry.gitlab-static.net: no such host`); proofs/QubesOS__qubes-zfs__zpool-import-qube-volumes/README.md at 44ca6ae3 |
| #6829 (Medium: fix under review) | Adds that we revised #1044 that night, so an error on one qube no longer stops the loop, and asked ben-grande whether a failed detach should block that qube's traffic through the old net qube. The row stays under review. | #1044 comment of 23:20:13 UTC (issuecomment-7824336521), push of 23:13 UTC (ACTIONS.md) |
| Xen grant-table report (new, Medium: not reported yet) | "An x86 PV guest can crash Xen with a grant-table cache flush that runs past the end of its page. For Qubes OS this is a denial of service." Then "We're rewriting the report for the Xen security team." and the published proof. Its Medium rating is the planned tag (Xen sec:mid), and the intro's priority sentence now says so. | proofs/xenproject__xen__gnttab-cache-flush-page-overrun/README.md (a4961130); TABLE.md Held row EXP-U67-01; R/EXP-U67-ver/STATUS |
| Forum guides #3354 and #13749 (new, Not rated: not reported yet) | One paragraph under the heading: "The audit's agents never post on the Qubes Forum. Each guide below has a draft courtesy note. On 17 December the audit's owner decided to post the notes there." The page calls the person running the audit "the audit's owner", as docs/pr-999-duplication-root-cause.md does, because "the user" could be read as a Qubes user. Each row has the finding and the thread's state. The #35168 row loses its old sentence about who posts, which the paragraph now says once. | TABLE.md Held rows; R/FORUM-GUIDE-ADVISORIES/NOTES.md; advisory 03/02; forum JSON at 02:12 UTC (first posts last edited 2023-09-07 for #3354 and #13749, 2025-07-31 for #35168; no new posts) |
| Intro | The check time; "Priority is the `[kind:priority]` tag of the report, or its planned tag when the report isn't sent yet." (round 2's reader asked where an unsent report's rating comes from); and one sentence that the forum guides are not rated because they get courtesy notes instead of tagged reports. | `date -u` after the last re-check |
| #11423 (Low: no reaction yet) | Links its advisory page 92-LOW-OPTIN, published at 00:04 UTC, instead of the proof, which that page links. | commit 986d19c36 |
| Wyng (#311, Not rated: fix merged) | The link went to github.com/tasket/wyng-backup/issues/311, which returns 404. It now goes to Codeberg, where the issue is (closed 13 Dec, updated 15 Dec; newest tag v0.8.1). | Codeberg API |
| "How this was checked" | "Every linked GitHub issue and pull request was read through the GitHub API", then "The Wyng issue was read through Codeberg's API." (round 1's reader noticed the Codeberg link), and "The Qubes Forum threads were checked for edits and new replies." | |

Re-checked and unchanged since 23:05 UTC:

- A last GitHub search at 02:27 UTC (the same four queries, updated since 02:00 UTC) found nothing, so the page's check time stays 02:13 UTC.
- GitHub search, anonymous: `involves:faycalbaklouti`, `org:QubesOS`, `repo:linuxboot/heads` and `repo:mirage/qubes-mirage-firewall`, all `updated:>=2026-12-17T23:05:00Z`. The only page items with activity are #1044 (ours) and qubes-zfs#5 (new). The other hits are our QubesOS/qubes-linux-kernel#1438 ([bug:mid]), #1046 and #1047 ([perf:low]), ben-grande's core-admin#855, and two unrelated items. The GitHub snapshot of 01:29 UTC holds 87 of the page's 119 GitHub items; of those only #1044 changed after 23:05. The other 32 are closed items or other people's, and the org and repository searches cover them.
- No new package in updates-status, no new secpack commit (newest 17 Dec 13:59 UTC), no new Xen advisory (xen-announce ends at XSA-552 of 15 Dec).
- Lists: every lore thread of ours ends on or before 17 Dec 14:41 UTC (11 thread feeds). win-pv-devel December still ends at our msg00083, the SeaBIOS thread has 0 replies, and virglrenderer-devel's newest month is September. xenvif and xenvbd master are still c042e3b and df4cd2c (git-http).
- Upstream commits: Xen staging's newest commit is from 17 Dec 21:59 UTC. Linux master has one merge after 23:05 (vfs fixes), and QEMU master nothing after 12:43 UTC. None touches the reported code.
- Not checked: the audit's private inbox, which this lane can't read. Mail rows rest on the orchestrator's verified facts, and the action log shows no mail of ours after 22:41 UTC. lore.kernel.org's search pages show a bot check, which I didn't get around. So replies to us outside our own threads would not show; the thread feeds above were readable.

Not on the page, with the reason: QubesOS/qubes-linux-kernel#1438 is [bug:mid] (the previous lane asked whether it belongs; it doesn't, because the page lists security findings). QubesOS/qubes-core-admin#1045, #1046 and #1047 aren't security findings, and neither is the R4.4 `@releaseDomain` note (bug:low). The AMD lazy-FPU results added to advisory 77 add no finding (the findings table says so).

## Follow-ups for the orchestrator

- The pinned list in the status room says 102 findings with 2 unreported. The page now counts 104 with 4 unreported, because the findings table added the forum guides #3354 and #13749 at 02:00 UTC, after the pin's edit at 23:48 UTC.
- README.md's index row for the page says "Checked on 17 December 2026". It is a date, not a count, so it stays, as the brief asks. The next README change can make it 18 December.
- The pending revision item RESUBMIT-V3-core-admin-1029-qdb-pr1044 (queued 01:57 UTC) is not posted, so the #6829 row doesn't mention it.

## Checks

- render_md.py `--check`: 0 errors and 0 warnings on the patched page, the same as the base. The changed rows were looked at on the desktop light screenshot and the phone dark tiles (top table, #6829, zfs, the new Medium section, #11423, the forum section and "How this was checked"). The phone table is as narrow as on the base.
- style-check `--kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 failures, 1 warning, the same as the base. The warning is W11 on the unchanged `qubes-open` row, whose identifiers are what a reader types. The first run of the patched page also had W12 (two possessives) in the forum paragraph and two heavy subjects in the new forum rows; all three were reworded. The remaining `[low]` prompts on changed lines are passives whose subject is the topic ("is being rewritten", "is drafted", "is set to none").
- The added lines name no lab host, IP address or instance, and no internal lane or item ID.

## Models per step

| Step | Model |
|---|---|
| Evidence re-check, counting, page edits, PLAN.md, council context, RESPONSES, this SUMMARY | Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`; all 88 assistant messages of the session transcript, provider anthropic; the writer gate found Fable unavailable, and no refusal fallback answered any turn) |
| Prose review | GPT 6.3 Astra (`openai/gpt-6.3-astra`): cutter and reader in rounds 1 to 3 |
| render_md.py, style-check, the count script | tools, no model |

Lane notes: skills loaded (qubes-description-quality, clear-human-communication, qubes-code-quality, qubes-submission-council) at 01:54 UTC; no context compaction happened. No repository guide exists for the tracker. Files in the lab lane dir: docs.patch, BASE.txt, FILES.txt, PLAN.md, COUNCIL-CONTEXT-r1.md to -r3.md (the context of each round), interdiff-r1-r2.patch and interdiff-r2-r3.patch, this SUMMARY and STATUS. The scratch clone on aws2 is deleted.
