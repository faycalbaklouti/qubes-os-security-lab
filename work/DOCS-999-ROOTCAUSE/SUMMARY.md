# DOCS-999-ROOTCAUSE: new tracker page on the #999 duplication

The lane adds one new file to the public tracker, `docs/pr-999-duplication-root-cause.md`, written from the read-only study of 14 December (`DUP-999-ROOTCAUSE`: REPORT.md, SUMMARY.md, INSTRUCTIONS.md, data/). Nothing was pushed, posted or published; the orchestrator's publisher applies `docs.patch`.

| Item | Value |
|---|---|
| Base commit | `dc221b980162c92b1720940f0d8a458684624e33` (tracker head at 13:29 UTC, 15 Dec; the earlier attempt of this lane used `14dd354b`) |
| Changed files | `docs/pr-999-duplication-root-cause.md` (new, 392 lines); docs.patch sha256 `2fdf3a56568e88e8e180ef65235fe2816b31164357e398b4a7ea89edcb3cd205`, byte-identical to the round 5 council input, and `git apply --check` passes on the tracker head `5f068104` of 16:04 UTC |
| README | not changed: its index (section 3) is a bullet list and no docs or methodology table fits the page, so the front-page lane keeps the README. Follow-up for that lane: link the page from the README index. |
| Render check | `render_md.py --check`: 0 errors, 0 warnings |
| Style check | `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 failures, 0 warnings |
| Authorship check | `gemini_text_check.py` on docs.patch: OK |
| Council | five rounds; round 5 (the arbiter round) `RESULT: clean`, 3 valid critiques, 0 blocking points |

## What the page says

One page for Qubes maintainers and outside readers, in this order:

1. A five-paragraph lead: what Marek found and how big the PR got (589 added lines against the 44 of his 2018 timer), the cause (our review process; the coordinating sessions wrote and pushed the code; the two cross-family reviews were lost to provider errors), v8 with its public numbers and the reply that asks Marek about his design, the rules since 14 December, and where the facts come from.
2. What Marek flagged: his two review comments verbatim and his Matrix remark.
3. What v5 and v7 duplicated: two line tables (linked to the file at each version), the growth of the PR version by version, the detector figures in a fold, and the comparison with his own 2018 change.
4. Who wrote and who checked each version: a two-column table by role, then one fold, "Models and checks by step", with a who-and-model table and the 15-step timeline.
5. The seven ranked causes, with the tested alternatives folded.
6. Whether the sessions forgot their rules, with the step-by-step rule record folded.
7. The comparison with 15 size-matched maintainer PRs and the 54 comments on our PRs, with the 30-PR table folded.
8. What changed in our rules, each with a link to the published text, plus the two rules on Gemini models and the council, and the two proposals that were not adopted.
9. Limits of the study.

Layout decisions after looking at the renders: the provenance table went from three columns to two, because the third column wrapped to a word per line at phone width; model names moved out of the visible text into the provenance fold (council round 1), so no table carries long lists of model names; the line tables stay visible because they are the direct answer to the page title.

## Facts corrected or brought up to date, with sources

- v8 was pushed to #999 on 15 Dec at 13:26 UTC, after the study and after the earlier attempt of this lane had written "#999 still showed v7". Sources: JUDGE-QUEUE/done/REV-999-DEDUP.md (posted 2026-12-15T13:26:22Z, head 31f2251218f7, tree 66e8a93b8dc2, reply issuecomment-7736512086) and the anonymous GitHub API (head 31f2251218f70cd5e64e65e17a3a05890d726e6f, +111/-14, 4 files, 1 commit, updated 2026-12-15T13:26:21Z, title "firewall: schedule rule expiry on load and clone [sec:mid]"). The hourly snapshot (13:08:50Z) predates the push. The page now states v8 with its public numbers and links the commit and the reply; the v5 and v7 sections are in the past tense; Limits says none of the study's numbers describe v8.
- v8's design is stated from its commit message and reply only: the timer now only calls the save method, which drops expired rules; one helper finds the next expiry; saving still walks the rules twice; the reply asks Marek whether he prefers his design. The page no longer says v8 follows the study's one-sentence fix, and no longer says v8 was "written and reviewed under the new rules" (C6.3 asks to implement a maintainer's proposed design or withdraw).
- v8's provenance in the fold is the posted PR body's model line (finding, verification, patch from an Opus 5.5 draft with three unattributed test lines, code review, text, text review) plus the rewrite sessions' record (Opus 5.5 until 12:08 on 14 Dec, analysis and an uncommitted draft; Fable 5.2 for every committed edit) and their review record (COUNCIL/REV-999-SHAPE: round 1 blocking on an earlier tree, rounds 2 and 3 clean on tree 66e8a93b, the pushed tree).
- The study's step 12 said the rewrite ran on Fable 5.2 only; the rewrite lane's own record shows Opus 5.5 until 12:08, then Fable 5.2.
- The study said the maintainer PRs came "from the same repositories"; its own table shows 13 of 15 from the same repository as our PR (rust-vmm#1 matched core-qrexec#138, core-agent-linux#704 matched gui-daemon#180). The page says 13, and that some pairs still differ a lot in size.
- The cross-family claim is scoped as the study scopes it (REPORT section 3.3): every finished review ran on the two Gemini models, and from 3 December on no version got a finished review from another family. The 2 December patch, written by Claude Opus 5.5, did get a finished Carbon review, and the Fable review that failed was the author's own family (council round 2, Gemini 4 Neon).
- The review counts are given with their scope from data/review_briefs_vocabulary.json: eight briefs on the fix (the 2 December audit of the withdrawn 1 December patch is recorded apart), six finished, four break-only, seven of eight defect-only.
- The study's 24-hour wait and 250-word limit are not in today's rules (C6.2; D0 and D2.2 in the published skills); the page lists them as proposals the audit's owner turned down, with their words.
- Removed claims the data did not carry: "Across all 141 of our Qubes OS PRs" (the 141 is in data/README.md but nowhere the page links); "A clone detector would not have caught #999, and it would flag most maintainer PRs" (replaced with what the detector did and didn't find).

## Checked and unchanged

Marek's two comments and their times (GitHub snapshot: review 2026-12-11T19:15:58Z, inline 19:11:46Z on firewall.py 533; second comment 19:37:26Z on net.py 795); his 2018 commits 5e89b232 (+22/-10) and 340b8dbf (+22), both 2018-02-07; `_expire_rules()` on main (reload, then `save()`) against v5 lines 520-545 (the fragment twice, one branch calling `save()`); the Matrix remark (ops/tools/STYLE-SYNTH.prompt.md, 14 Dec 11:42 UTC); the Qube Settings label "Allow full access for " before a minutes field (qubes-manager ui/settingsdlg.ui); tracker commit 49edce32 (3 Dec 05:13 UTC); the v5 and v7 blob links and the v8 commit link (HTTP 200); every number in the line tables, the growth table, the copied-lines fold (v7 blocks from data/pr999_heads.json), the comparison tables and the comment categories (data/maintainer_comment_categories.json); the skills reloaded at 19:29:08 (data/provenance.json: qubes-maintainer-review and clear-human-communication); the rule texts the page links, at base dc221b98.

## Not verified

- Which model ran the 14 December study itself: its lane folder records none, and it did not run on aws2, aws3, aws4 or e2e1. The page says so in Limits, and its model line names only this page's writer and critics. If the orchestrator can read the study's transcript, it can add "study by <model>" to the model line.
- The model of the 12-13 December review sweep (step 13): the study didn't look it up; the page says so.
- "finding by Gemini 4 Carbon" and "verification by Kimi K3" for v8 are taken from the posted PR body, attributed to it on the page, and were not traced to transcripts here.

## Style check and render check

style-check (`--kind issue`) on the final page: 0 failures, 0 warnings; the 27 model-name failures of the first draft are gone because model names now sit only in the provenance fold, in a verbatim quote of the published rule, and in the model line. The remaining INFO lines are low-level prompts (agentless passives whose subject is the topic, a few long subjects in table-heavy sentences), re-read and left as they are. render_md.py --check: 0 errors, 0 warnings. Renders were checked at desktop and phone width, light and dark, folds closed and open.

## Council

Council item `DOCS-999-ROOTCAUSE`, author `anthropic/claude-opus-5-5`, kind `prose`, repo `faycalbaklouti/qubes-os-security-lab`. Every round has its SUMMARY.md and RESPONSES.md in `/srv/lanes/council/DOCS-999-ROOTCAUSE/round-N/` and in the lab host's `COUNCIL/DOCS-999-ROOTCAUSE/round-N/`.

| Round | Result | GPT 6.3 Astra | Gemini 4 Neon | Gemini 4 Carbon | Main changes after it |
|---|---|---|---|---|---|
| 1 | incomplete (1 valid) | 7 blocking | failed: gateway ECONNRESET | failed: gateway ECONNRESET | model names moved into one labelled fold (27 checker FAILs gone), counts scoped, v8 attribution and design from the public PR, comparison and detector wording, rules stated as requirements |
| 2 | blocking (2 valid) | 4 blocking | 2 blocking | failed: 900 s limit | 2 Dec cross-family wording corrected, "141" removed, v8's full public model record, detector conclusion narrowed, quoted rule trimmed to its prohibition |
| 3 | blocking (3 valid) | 3 blocking | 3 blocking (same three) | ready after non-blocking | pre-push wording, cross-family sentence limited to 3 Dec through v7, "in 3 minutes"; non-blocking notes of all three |
| 4 | blocking (3 valid) | ready after non-blocking | 2 blocking | ready | cause 5 chronology ("wrote v6"), cause 6 wording ("matching the pre-check described in cause 2"); non-blocking notes |
| 5 (arbiter) | clean (3 valid, 0 blocking) | ready | ready | ready | none: the page is published as cleared |

The Gemini critics of round 1 failed on "502 gateway upstream error: ECONNRESET" once their context passed about 1.8 MB, after reading four full-size screenshots (their transcripts show it; the same failure showed in 13 of the 14 most recent council rounds on aws2). From round 2 on, the lane sent two small palette-reduced screenshots (about 50 and 110 KB) and dropped study-INSTRUCTIONS.md from the context, and the Gemini critics completed. The earlier attempt of this lane had started a round 1 at 13:06 that never finished (its session ended at 13:10); that unfinished round had no SUMMARY.md and was removed before the rerun.

The round 2 and round 4 `git diff --shortstat` records are in the RESPONSES.md files: the page grew from 371 to 392 lines in round 1 and 2 (the model fold table, its source note and the v8 sentences) and stayed at 392 lines after.

Optional notes from round 5, not applied so that the published text is exactly what the council cleared, and left for the next documentation refresh of this page: (1) "every finished review" could say "every completed internal review"; (2) "It also needed the firewall to load ..." could start "The fix also had to load ..."; (3) the v8 cell "Two implementation sessions" could drop the count, because the rewrite ran three attempts (step 15 in the fold has the sequence); (4) "It said nothing about code quality" could start "The summary"; (5) the first December date could carry the year 2026.

## Which model did what

| Step | Model | Source |
|---|---|---|
| Page text, attempt 2 of this lane (10:57-13:10 UTC) | Claude Opus 5.5 (103 assistant messages, no other model) | attempt-2/out.jsonl |
| Page text, this session (from 13:20 UTC): fact refresh, v8 update, layout and prose fixes, renders, checks, council answers | Claude Opus 5.5 (no other model in out.jsonl) | out.jsonl |
| Attempt 1 (10:50-10:53 UTC) | 21 turns that all ended in provider errors (18 on Claude Fable 5.1, 3 on Claude Opus 5.5), with no tool calls and no text | attempt-1/out.jsonl |
| Critique | GPT 6.3 Astra (valid in rounds 1 to 5), Gemini 4 Neon (valid in rounds 2 to 5), Gemini 4 Carbon (valid in rounds 3 to 5); each answered on its own model (the "actual" column of every round SUMMARY.md) | council SUMMARY.md files |
| The study the page reports | not recorded (see Not verified) | |

The writer gate chose Claude Opus 5.5 because Fable 5.2 access is constrained (family.note). No Gemini model wrote any line of the page (authorship check OK).

## Renders

`renders/` on the lab host: `pr-999-duplication-root-cause.after-desktop-light.png`, `.after-phone-light.png` (16,000 px cut of a 20,000 px page; the render tool tiles the rest), `.after-desktop-dark.png` and `.after-desktop-light-folds-open.png` of the final page, and `.before-desktop-light.png`. The page is a new file, so the "before" shot is the study's REPORT.md rendered as it would look if it were published unchanged (nine-column tables, internal lane names). I looked at every render of the final page and of each council round: desktop and phone, light and dark, folds closed and open; the two-column tables fit the phone width.

## Follow-ups for other lanes

- The README has no link to the page: the front-page lane can add it to the index in section 3 if it wants one.
- The five optional round 5 notes above, for the next documentation refresh.
- If the orchestrator can read the transcript of the 14 December study, the model line can name that model instead of "study by an unrecorded model".

## Lane state

No lab VMs, builds or jobs were started. The council runs and render runs are finished; their monitors ended with them. The tracker clone on aws2 was removed at the end (`/srv/lanes/DOCS-999-ROOTCAUSE/tracker`), together with the intermediate render folders.
