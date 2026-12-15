# COMMUNITY-SEC-DRAFT: reports of six security findings in three community projects

This lane wrote the reports of the six confirmed security findings, ran each through the submission council until a round was clean, and updated the six judge-queue items in place. Nothing was posted, pushed or mailed. A judge publishes the three proof folders first and then posts the texts, following each report's `POSTING.md`. The six queue items (`JUDGE-QUEUE/items/`) now point to the texts in `reports/`. Their earlier values are kept under `previous`. The items still carry their held notes of 14 Dec (`held/<id>.md`: superseded by this lane's texts, which judge JQ-COMMUNITY-SEC posts after its duplicate and channel checks). This lane didn't touch those notes.

## Reports

| Finding | Project | Channel | Report or reason for none |
|---|---|---|---|
| EXP-U43 01a: a hub clone of a lead lands on the lead's gateway | alex-schose/qubes-mcp | public GitHub issue (no SECURITY.md, private reporting off) | `reports/alex-schose__qubes-mcp__lead-clone/issue.md`, "The hub can write the firewall of a clone of a lead on the lead's gateway [sec:low]"; council clean at round 11 |
| EXP-U43 02: a `menu-items` value with a path makes dom0 re-tint existing PNGs | alex-schose/qubes-mcp | public GitHub issue | `reports/alex-schose__qubes-mcp__menu-items/issue.md`, "The hub or a lead can make dom0 recolour the dom0 user's PNG files [sec:low]"; clean at round 9 |
| EXP-U43 04: `qubes.GetDate` and `qubes.Notifications` tell existing qube names from missing ones | alex-schose/qubes-mcp | public GitHub issue | `reports/alex-schose__qubes-mcp__name-probes/issue.md`, "The hub and AI qubes can test whether a guessed qube name exists [sec:low]"; clean at round 12 |
| EXP-U52 01a: `salt/mgmt/remotevm/grpc-policy.sls` lines 160-162 let an allowed caller call the relay's gRPC transport service directly | slchris/qubes-salt-config | public GitHub issue (no SECURITY.md, private reporting off); post it first | `reports/slchris__qubes-salt-config__grpc-direct-calls/issue.md`, "Allowed callers can bypass RemoteVM policy via the relay gRPC service [sec:mid]"; clean at round 14 |
| EXP-U52 01b: `dom0-scripts/policy.d/30-qubes-air.policy` line 68 lets a remote-work qube call the relay's SSH transport service directly | slchris/qubes-air | public GitHub issue, after the qubes-salt-config one (fill in `SALT_CONFIG_ISSUE_URL`) | `reports/slchris__qubes-air__ssh-direct-calls/issue.md`, "Security: a remote-work qube can bypass local RemoteVM policy via the relay SSH service [sec:low]"; clean at round 13 |
| U54-01 (drop 1) and U66-01 (drop 2): the OpenBSD template ships its base system without OpenBSD's errata, among them the libc resolver fix 015; its update check doesn't start with dom0's defaults (U54-02 is part of this report); the static Qubes programs keep the old resolver code | Nio692001/qubes-bsd-guests | private advisory through "Report a vulnerability", as SECURITY.md asks. Private reporting was off at 13:25 UTC, so until the maintainer turns it on, the judge posts only the contact request, which holds no finding | `reports/Nio692001__qubes-bsd-guests__base-errata/advisory.md`, "OpenBSD template ships an unpatched DNS resolver, and its update check is off [sec:mid]", and `contact-request.md`, "The Security tab has no "Report a vulnerability" button [bug:low]"; clean at round 9 |
| EXP-U43 01b, 03, 05 | alex-schose/qubes-mcp | none | not security issues (`bug:low` in EXP-U43-XFAM); tracker notes only |
| EXP-U52 01c, 01e | slchris/qubes-air, slchris/qubes-salt-config | none | refuted by the cross-family review: the agent refuses UnlockData and RekeyData (the gRPC report says so), and ConnectTCP works as designed |
| EXP-U52 01d | slchris/qubes-air | none | hardening only (`bug:low`); tracker note |
| U54-03 to U54-08, U66-02 to U66-06 | Nio692001/qubes-bsd-guests | none | not security issues; tracker notes only |

No finding was already reported or fixed. The duplicate and channel searches ran on 14 Dec (14:17, 19:30, 20:14 UTC) and on 15 Dec (10:37, 11:06 and 13:25 UTC). No issue, PR, advisory or comment by us or anyone covers any of them. Nothing for these repositories is in `tracker/docs/submissions.md` (copy of 12:52 UTC) or in the judge queue apart from the six items with their held notes. The heads are the tested commits, apart from qubes-salt-config, whose head `44d565d` only bumps a CLI pin and leaves the cited files unchanged. Records: `DUPLICATE-SEARCH.md` and `reports/Nio692001__qubes-bsd-guests__base-errata/DUPLICATE-SEARCH-20261215.md`.

The OpenBSD report covers drop 1 and drop 2 in one text, as the orchestrator asked. The project's documented update path is the tester guide's (errata "come from OpenBSD as usual", through `syspatch` in the template). The text keeps the missing resolver fix as the security grounds and reports what keeps that path from working: the template's update check is off unless dom0 turns it on, which dom0 doesn't do by default, and an update leaves the static Qubes programs with the old resolver code. No repository file, forum post or lab record has other words of the maintainer on this.

## What the judge publishes first

| Proof folder (lane dir on the lab host) | Linked from |
|---|---|
| `proof-for-publish/alex-schose__qubes-mcp__v1.2.0-review/` | the three qubes-mcp reports (`lead-clone.md`, `menu-items.md`, `name-probes.md`) |
| `proof-for-publish/slchris__qubes-air__direct-transport-calls/` | the gRPC report (`grpc.md`) and the SSH report (`ssh.md`) |
| `proof-for-publish/Nio692001__qubes-bsd-guests__openbsd-base-errata/` | the OpenBSD advisory (`README.md`) |

Every text links its page as `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs/<folder>/<page>`. The folders use role names, and the leftover scan finds no lab identifier. The OpenBSD folder replaces `Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata` of earlier drafts, which is now in `work/superseded/` and must not be published. It holds the role-named drop 2 logs of EXP-U66-ver, so that lane's own drop 2 folder isn't needed for this report. The older proof folders of the finder and verifier lanes are not to be published for these reports: they keep lab names and sections of findings that aren't security issues.

The published qubes-mcp proof index is the one that lead-clone round 11, menu-items round 9 and name-probes round 12 reviewed.

## Council record

Each report folder has `COUNCIL.md` with every round, its result and the record path, plus `PLAN.md` and every round's `RESPONSES-round-<n>.md`. The plan rounds (round 1) were joint per project: `COMMUNITY-SEC-DRAFT-qubes-mcp`, `COMMUNITY-SEC-DRAFT-slchris` and `COMMUNITY-SEC-DRAFT-qubes-bsd-guests`. Rounds that stalled, ran during a critic outage or were cut off when a session ended are kept as `round-<n>-stalled`, `-incomplete` or `-killed`, and they don't count.

| Report | Last round | Valid critiques in it | Author passed to the council |
|---|---|---|---|
| lead-clone | 11, clean | GPT 6.3 Astra, Gemini 4 Neon (Gemini 4 Carbon timed out) | Claude Opus 5.5 |
| menu-items | 9, clean | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | Claude Fable 5.2 |
| name-probes | 12, clean | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 (in the slot named Claude Fable 5.2) | Claude Opus 5.5 |
| gRPC (qubes-salt-config) | 14, clean | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | Claude Opus 5.5 |
| SSH (qubes-air) | 13, clean | GPT 6.3 Astra, Gemini 4 Neon (Gemini 4 Carbon timed out) | Claude Opus 5.5 |
| OpenBSD (qubes-bsd-guests) | 9, clean | GPT 6.3 Astra, Gemini 4 Neon (Gemini 4 Carbon timed out) | Claude Opus 5.5 |

In the rounds where the slot named Claude Fable 5.2 was answered by Claude Opus 5.5, the model that made that day's edits, the independent critiques are the GPT 6.3 Astra and Gemini ones. Every counted round had at least two valid critiques. On 15 Dec this lane reopened four clean rounds. After a clean round, a text was reopened only for a claim wider than its evidence, a claim the linked lines don't show, or a D0 break in a sentence written that round. Pure wording points were answered without a change. SSH round 12 and OpenBSD round 8 had subjects of eight words or more (D0 S2) in sentences written that round. OpenBSD round 8 also had three source links to the wrong lines. SSH round 12 used a file label that a gRPC critic showed to be wrong: `salt/mgmt/remotevm/policy.sls` is the RemoteVM policy state, not an SSH policy. gRPC round 12 had two claims wider than their evidence. gRPC round 13 showed that a sentence I had added in round 11 made "lines 160-162" look like lines of `policy.sls`. SSH round 13, gRPC round 12 and OpenBSD round 9 first ran incomplete, because both Gemini critics gave no verdict. gRPC round 14 first ran incomplete with two Gemini critiques only: the council counts a round only with two families besides the author's, and GPT 6.3 Astra's answer was empty. These runs are kept as `round-<n>-incomplete` and were run again.

Lead-clone round 10 was clean under the council tool's rule at the time, but its two valid critiques were GPT 6.3 Astra and Claude Fable 5.2. That is one family besides the author's, so round 11 confirmed the unchanged text with GPT 6.3 Astra and Gemini 4 Neon. Every last round now has valid critiques from two families besides the author's. Every posted text and proof page is byte-identical to what its last clean round reviewed (`cmp`, last at about 16:45 UTC).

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
| Texts, proof pages, plans, answers to the council (this lane) | 14 Dec: Claude Fable 5.2 until 18:47 UTC, then Claude Opus 5.5. 15 Dec until 10:08 UTC: Claude Fable 5.2 (three sessions). From 10:16 UTC: Claude Opus 5.5 | COMMUNITY-SEC-DRAFT: attempt 1 Fable 589, Opus 474; attempts 2 to 4 Fable 37, 21, 85; attempts 5 and 6 Opus 200, 21; attempt 7 Opus 232 (up to 16:48 UTC) |
| Parser checks and offline policy tests (this lane) | Claude Fable 5.2 | COMMUNITY-SEC-DRAFT |
| dom0 and agent source reading for the OpenBSD update path (this lane) | Claude Opus 5.5 | COMMUNITY-SEC-DRAFT |
| Council critics | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5, Claude Fable 5.2 and Claude Fable 5.1 (gRPC round 10 only) | council records |

No refusal-fallback model answered in this lane: every message is Claude Fable 5.2 or Claude Opus 5.5, on the anthropic and ai-gateway-anthropic routes. Gemini wrote no submitted text and no user-facing page. Each `Models used:` line lists every model that delivered at least one valid review of that item. The qubes-mcp lines credit Claude Fable 5.2 in the finding step for its setup and dom0 reads in the finder lane. The gRPC issue, `grpc.md` and the shared slchris index name Claude Fable 5.1, which gave part of the valid critique of gRPC round 10.

## Style-check warnings, one sentence each

- Every text and proof page keeps the one-line `Models used:` trailer, which trips S6 (long sentence); the disclosure rule requires it on one line.
- The qubes-air title keeps the `Security:` prefix (the checker's qubes-issues rule), because the repository's outside security reports #2 to #5 use it.
- The slchris index line 36 (W11) names the three transport scripts that a reader looks up in qubes-air. The OpenBSD index line 69 (W11) names the three static programs that a maintainer rebuilds together.
- The other proof-page warnings on the qubes-mcp pages (W11, S11, W12 and one S6) are on sentences that quote rule lines, commands, file names or accepted characters a reader compares with the source; the lane notes list them.
- INFO prompts were re-read on every text. The issues and the advisory have no S2 subject left, apart from the advisory's "The README row "8.0, errata up to 035"", which reaches eight tokens only through the quoted value. Some proof-page prompts are right by the rule but are kept, because their sentences passed earlier rounds unchanged and make no claim beyond their logs (follow-up 7). The others are detector misreads of a link or a hyphenated name.
- All texts and pages: 0 failures.

## Follow-ups for other lanes or the orchestrator

1. The style checker matches the qubes-mcp design document's file name with its model-name rule (a false positive on a file name). Proposed fix for the tool's owner: skip that rule inside link targets and code spans.
2. Kind dissent for the judge: GPT 6.3 Astra held `[bug:mid]` for the OpenBSD report in rounds 4 to 6; the arbiter round (round 5) kept `[sec:mid]` two to one, on the maintainer's own SECURITY.md. From round 7 on, Astra wrote "Retain `[sec:mid]`". Astra held `[bug:low]` for lead-clone in its arbiter round against the two other critics. The texts keep the tags the reviews set.
3. qubes-bsd-guests: check private vulnerability reporting right before posting. If it is on, submit `advisory.md` through the form (severity "Moderate", package `qubes-template-openbsd-8`, versions 8.0.1-1 and 8.0.2-1) and drop the contact request. If it is off, post only `contact-request.md`.
4. Pull requests, written by the patch writer when the time comes. qubes-salt-config can be prepared now: remove lines 160-162, keep 165, and add a negative case to the existing policy tests. A critic of gRPC round 10 proposed removing all of section B (lines 157-164); the report proposes only lines 160-162 and leaves line 164 to the maintainer. Check first that no client calls `qubesair.GrpcProxy` on the relay by name, which a critic stated and this lane didn't verify. qubes-mcp and qubes-air follow after the maintainers answer the questions in the issues.
5. Verification follow-ups: the drop 2 updater run was not repeated (the drop 2 template offers 17 patches; installing them wasn't tried), and what the update widget and the Qubes Update tool show for the OpenBSD template was read from code, not seen on a screen. EXP-U66-ver's drop 2 README says `qgui-xwin` is byte-identical to drop 1, but no saved log hashes it, and no text here claims it.
6. Optional evidence nobody asked for: a traffic run through the lead's gateway for the lead-clone report, and a screenshot of the "Denied" notice for the name-probes report.
7. Style prompts on two proof pages, for the next docs pass. None of them changes a fact: the OpenBSD index lines 3, 65, 91 and 92 (subjects of eight words or more), lines 21, 33 and 59 (W12: "the archive's hash", two possessives on line 33, "the patch's files"), and `ssh.md` line 121 ("the deny on line 71 of the shipped file").
8. For the owner of `council.py`: when the author is Claude Opus 5.5, the pool has no Anthropic critic and no second OpenAI model. A single failed GPT 6.3 Astra answer then leaves only Gemini critiques, and the round ends incomplete (gRPC round 14, first run).
