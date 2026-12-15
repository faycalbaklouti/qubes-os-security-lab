# COMMUNITY-SEC-DRAFT: reports of six security findings in three community projects

This lane wrote the reports of the six confirmed security findings, ran each through the submission council until a round was clean, and updated the six judge-queue items in place. Nothing was posted, pushed or mailed. A judge publishes the three proof folders first and then posts the texts, following each report's `POSTING.md`.

## Reports

@@REPORT-TABLE@@

No finding was already reported or fixed. The searches ran on 14 Dec (14:17, 19:30 and 20:14 UTC) and again on 15 Dec (10:37 and 11:06 UTC): no issue, PR, advisory or comment by us or anyone covers any of them, nothing for these repositories is in `tracker/docs/submissions.md` or in the judge queue apart from the six held items, and the heads are the tested commits, apart from qubes-salt-config, whose head `44d565d` only bumps a CLI pin and leaves the cited files unchanged (`DUPLICATE-SEARCH.md`, `reports/Nio692001__qubes-bsd-guests__base-errata/DUPLICATE-SEARCH-20261215.md`).

Not written, by design: qubes-mcp 01b, 03 and 05, qubes-bsd-guests U54-02 to U54-08 and the other drop 2 findings (U66-02 to U66-06) are not security issues and stay tracker notes (user decision of 14 Dec). slchris 01c (that the bypass runs `qubesair.UnlockData` or `qubesair.RekeyData`) and 01e are refuted and appear in no text; the gRPC report says the agent refused UnlockData and RekeyData on direct calls.

The OpenBSD report covers drop 1 and drop 2 in one text, as the orchestrator asked. The project's documented update path is the tester guide's (errata "come from OpenBSD as usual", through `syspatch` in the template), so the text keeps the missing resolver fix as the security grounds and reports what keeps that path from working: the template's update check is off unless dom0 turns it on, which dom0 never does by default, and an update leaves the static Qubes programs with the old resolver code. No repository file, forum post or lab record has other words of the maintainer on this.

## What the judge publishes first

| Proof folder (lane dir on the lab host) | Linked from |
|---|---|
| `proof-for-publish/alex-schose__qubes-mcp__v1.2.0-review/` | the three qubes-mcp reports (`lead-clone.md`, `menu-items.md`, `name-probes.md`) |
| `proof-for-publish/slchris__qubes-air__direct-transport-calls/` | the gRPC report (`grpc.md`) and the SSH report (`ssh.md`) |
| `proof-for-publish/Nio692001__qubes-bsd-guests__openbsd-base-errata/` | the OpenBSD advisory (`README.md`) |

Every text links its page as `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs/<folder>/<page>`. The folders use role names; the leftover scan finds no lab identifier. The OpenBSD folder replaces `Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata` of earlier drafts (moved to `work/superseded/`) and holds the role-named drop 2 logs of EXP-U66-ver, so that lane's own drop 2 folder is not needed for this report. The older proof folders of the finder and verifier lanes are not to be published for these reports: they keep lab names and sections of findings that aren't security issues.

The qubes-mcp proof index differs by one clause from the copy that lead-clone round 10 saw ("KSM was off (`ksm_run=0`), and no claim on these pages depends on memory or timing."); the published index is the one that menu-items round 9 and name-probes round 12 reviewed.

## Council record

Each report folder has `COUNCIL.md` with every round, its result and the record path, plus `PLAN.md` and every round's `RESPONSES-round-<n>.md`. The plan rounds (round 1) were joint per project: `COMMUNITY-SEC-DRAFT-qubes-mcp`, `COMMUNITY-SEC-DRAFT-slchris`, `COMMUNITY-SEC-DRAFT-qubes-bsd-guests`. Rounds that stalled, ran during a critic outage or were cut off when a session ended are kept as `round-<n>-stalled`, `-incomplete` or `-killed` and don't count.

@@COUNCIL-NOTES@@

## Model record

From the transcripts (assistant `message_end` events per model):

| Step | Model | Source |
|---|---|---|
| qubes-mcp finding | Gemini 4 Neon (117 messages); Claude Fable 5.2 (34, lane setup and dom0 reads) | EXP-U43 |
| qubes-mcp verification, live runs, prototype changes | Gemini 4 Neon (42) | EXP-U43-ver |
| qubes-mcp kind and priority review | Claude Opus 5.5 (41) | EXP-U43-XFAM |
| slchris finding | Gemini 4 Neon (96) | EXP-U52 |
| slchris verification and live runs | Gemini 4 Neon (37) and Claude Fable 5.2 (28) | EXP-U52-ver |
| slchris kind and priority review | Claude Opus 5.5 (59) | EXP-U52-XFAM |
| qubes-bsd-guests drop 1 finding and first live run | Claude Fable 5.2 (271) | EXP-U54-BSD-GUESTS |
| qubes-bsd-guests drop 1 verification and second run | Gemini 4 Neon (59) | EXP-U54-BSD-GUESTS-ver |
| qubes-bsd-guests drop 2 finding | Gemini 4 Neon (94) | EXP-U66 |
| qubes-bsd-guests drop 2 verification and live runs | Claude Opus 5.5 (176) | EXP-U66-ver |
| Texts, proof pages, plans, answers to the council (this lane) | 14 Dec: Claude Fable 5.2 until 18:47 UTC, then Claude Opus 5.5; 15 Dec until 10:08 UTC: Claude Fable 5.2 (three sessions, 143 messages); from 10:16 UTC: Claude Opus 5.5 | COMMUNITY-SEC-DRAFT (attempt 1: Fable 589, Opus 474; attempts 2 to 4: Fable 37, 21, 85; this session: Opus only) |
| Parser checks and offline policy tests (this lane) | Claude Fable 5.2 | COMMUNITY-SEC-DRAFT |
| dom0 and agent source reading for the OpenBSD update path (this lane) | Claude Opus 5.5 | COMMUNITY-SEC-DRAFT |
| Council critics | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (stand-in when another critic failed), Claude Opus 5.5 (while Fable wrote, and in the Anthropic slot on 15 Dec, where the slot named Claude Fable 5.2 was answered by Claude Opus 5.5), Claude Fable 5.2 (while Opus wrote, on 14 Dec) | council records |

No refusal-fallback model answered in this lane: every message is Claude Fable 5.2 or Claude Opus 5.5 (anthropic and ai-gateway-anthropic routes). Gemini wrote no submitted text and no user-facing page. On 15 Dec the council's Anthropic slot was answered by Claude Opus 5.5, the model that made that day's edits, so for those rounds the independent critiques are the GPT 6.3 Astra and Gemini ones; every counted round had at least two. The `Models used:` lines list each model that delivered at least one valid review of the item. The qubes-mcp lines credit Claude Fable 5.2 in the finding step for its setup and dom0 reads in the finder lane.

## Style-check warnings, one sentence each

- Every text and proof page keeps the one-line `Models used:` trailer, which trips S6 (long sentence); the disclosure rule requires it on one line.
- The qubes-air title keeps the `Security:` prefix (the checker's qubes-issues rule), because the repository's outside security reports #2 to #5 use it.
- The OpenBSD proof index has one W11 warning on the sentence that names the three static programs, which the maintainer needs together to rebuild them.
- The other proof-page warnings (W11, S11, W12 and one S6) are on sentences that quote rule lines, commands, file names or accepted characters a reader compares with the source; the lane notes list them. All texts and pages have 0 failures.

## Follow-ups for other lanes or the orchestrator

1. The style checker matches the qubes-mcp design document's file name with its model-name rule (a false positive on a file name). Proposed fix for the tool's owner: skip that rule inside link targets and code spans.
2. Kind dissent for the judge: GPT 6.3 Astra held `[bug:mid]` for the OpenBSD report in rounds 4 to 6; the arbiter round (round 5) kept `[sec:mid]` two to one, on the maintainer's own SECURITY.md. Astra held `[bug:low]` for lead-clone in its arbiter round against the two other critics. The texts keep the tags the reviews set.
3. qubes-bsd-guests: check private vulnerability reporting right before posting. If it is on, submit `advisory.md` through the form (severity "Moderate", package `qubes-template-openbsd-8`, versions 8.0.1-1 and 8.0.2-1) and drop the contact request; if it is off, post only `contact-request.md`.
4. Pull requests, written by the patch writer when the time comes: qubes-salt-config (remove lines 160-162, keep 165, add a negative case to the existing policy tests; check first that no client calls `qubesair.GrpcProxy` on the relay by name, which a critic suggested and this lane didn't verify) can be prepared now; qubes-mcp and qubes-air after the maintainers answer the questions in the issues.
5. Verification follow-ups: the drop 2 updater run was not repeated (the drop 2 template offers 17 patches; installing them wasn't tried), and what the update widget and the Qubes Update tool show for the OpenBSD template was read from code, not seen on a screen. EXP-U66-ver's drop 2 README says `qgui-xwin` is byte-identical to drop 1, but no saved log hashes it; no text here claims it.
6. Optional evidence nobody asked for: a traffic run through the lead's gateway for the lead-clone report, and a screenshot of the "Denied" notice for the name-probes report.
