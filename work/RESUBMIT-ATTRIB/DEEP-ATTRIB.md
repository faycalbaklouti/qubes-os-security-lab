# DEEP-ATTRIB: models for the steps RESUBMIT-ATTRIB left unknown

This pass searched our own session transcripts for the steps that attribution.json listed as `unknown`. It added 340 entries to 189 items, replaced 331 unknown entries, changed the `line` of 189 items, and raised the fully attributed items from 35 to 55. Every new entry has `source: DEEP-ATTRIB` and an `evidence` field that says which record settled it. Nothing below or in attribution.json quotes transcript text; it names sessions by title and id, with times, models and counts.

The untouched input is attribution-v1.json (same SHA-256 as the file RESUBMIT-ATTRIB wrote).

## Counts per step

"Items with an entry" counts items with at least one entry for the step, person-reported findings included. The "before" columns reproduce the coverage table in SUMMARY.md.

| Step | Items with an entry, before | after | Items with an unknown, before | after |
|---|---|---|---|---|
| finding (240 items) | 50 | 88 | 190 | 152 |
| verification (240) | 204 | 229 | 39 | 11 |
| patch (147 PRs) | 43 | 130 | 105 | 19 |
| review (240) | 127 | 127 | 113 | 113 |
| text (240) | 213 | 235 | 188 | 55 |

The original title and body are now unknown on 23 items (184 before), and the original commit on 14 PRs (96 before). 16 items have only a person-reported finding, which the line leaves out.

## Stores searched

All stores were opened read-only. The current OpenCode database was opened with `mode=ro&immutable=1` and streamed row by row. From the 8 Dec backup only `opencode.db` and the omo session logs were extracted, into a scratch folder that was deleted at the end. The omo perf, perf2 and sec logs are on this workstation and were read in place; this lane's own log was skipped.

| Store | Span (UTC) | Sessions | Assistant messages |
|---|---|---|---|
| OpenCode store (9-12 Dec) | 2026-12-09 01:33 to 2026-12-12 22:07 | 633 | 47,030 |
| OpenCode store in the 8 Dec backup (1-8 Dec) | 2026-12-01 14:58 to 2026-12-08 22:18 | 420 | 39,162 |
| omo logs in the 8 Dec backup (29 Nov-8 Dec) | 2026-11-29 20:59 to 2026-12-08 17:50 | 131 | 10,420 |
| omo perf logs (9-10 Dec) | 2026-12-09 01:34 to 2026-12-10 07:36 | 5 | 1,015 |
| omo perf2 logs (9-12 Dec) | 2026-12-09 07:00 to 2026-12-12 12:52 | 2 | 2,380 |
| omo sec logs (from 12 Dec 22:07) | 2026-12-12 22:09 to 2026-12-14 15:12 | 59 | 8,856 |

Item metadata came from the GitHub API: body edit history (the original body is the oldest revision), title renames, commits, force-push events, diffs of the original commits and closing references. The tracker clone on the lab host gave the advisories, ledger 08, proofs and traces, and the tracker lines that mention each item.

Not searched: transcripts on aws2 and lane transcripts kept on the lab hosts, which are outside this workstation. Two omo sec logs (st_01a26ff1, st_01a26ff4) were removed while this pass ran; they had already been read, and no new entry depends on them.

## Method

Every model comes from the assistant message's own model field, and refusal fallbacks count like any other message. `share` and `messages` count the messages named in each entry's `window` field. For text and patch, those are only the messages whose own tool input or text carried the matching content. For finding and verification, they are all of the session's messages up to the one that did the step (a root session counts from its last user message). Models under 3% of a window would go to `dropped_under_3pct`; none did. `model_ids` keeps the raw ids, so third-party routes stay visible.

Original text: each original body was fingerprinted with sampled 8-word phrases and compared with every assistant-written tool input and text, up to one minute after posting. The writer is the first session whose content covered at least half of the posted body. A later session that raised the coverage by 0.1 or more is a co-writer, and the evidence labels the earlier draft writer and the final writer. A writer that had already read most of the text from a file in its own tool output is not counted (3 items). The session that posted the item is named in the evidence.

Edits whose ACTIONS row names no actor: the same match against the revision of that edit, limited to content written since the previous revision; failing that, the session whose own command appended the ACTIONS row within five minutes of the logged time.

Patch: the original commit is the "before" commit of the first force push, or else the commits present when the PR was opened. The added lines of its diff (12 characters or more) were matched against assistant-written input; the writer is the first session that wrote at least 60% of them, and a later session that added 0.1 more is a co-writer. Without a line match, the session whose git commit output names the commit, or whose output first shows it right after that session ran git commit and edited the PR's files, is counted.

Verification: third-pass items take the session that wrote the lane's verdict.json under runs/2026-12-01-deep-hunt/agents/ (ledger 08 names those lanes). Other items take the earliest session whose own tool outputs held at least 40% of the lines of a linked trace or proof before it was first written to the tracker. Failing that, an end-to-end test lane (by its title) that wrote the linked proof folder is counted.

Finding: an internal ID on a tracker line that names only this item, taken from its earliest assistant-written record (a file write or the session's own text), skipping verifier and review sessions. A PR that GitHub says closes an issue opened earlier by another person gets "none (problem reported by a person)". With no ID, the finder is an audit or hunt lane (by its title) whose single write-up holds at least 80% of the item's specific identifiers (file, function and option names found in at most two item bodies, at least six of them), when that write-up is the earliest such record. A PR and the issue it closes share their finding entries.

Review was not settled. 99 of the 113 items without a review have review-titled sessions that touched the item's URL, but none of those records names the item as what it reviewed before posting.

## Ten items checked by hand

Each claim was checked with a different query from the one that produced it: the session's raw rows were read again, and GitHub was asked again for person reports.

| Item | Line now | What was checked | Verdict |
|---|---|---|---|
| [QubesOS/qubes-issues#11318](https://github.com/QubesOS/qubes-issues/issues/11318) | finding by Gemini 4 Carbon, verification by Kimi K3, review by Claude Opus 5.5, text by Claude Opus 5.5 and Gemini 4 Neon. | H05A-01 first appears in the Gemini 4 Carbon hunter session "Audit h05a core-admin firewall & Admin API" at 1 Dec 18:24:49, with no earlier write-up in any store. The "(Kimi-K3)" verifier session wrote that lane's verdict.json. 4 of the 5 longest lines of the original body are in the posting script, written by a Gemini 4 Neon message. | agrees |
| [QubesOS/qubes-core-admin#999](https://github.com/QubesOS/qubes-core-admin/pull/999) | finding by Gemini 4 Carbon, verification by Claude Opus 5.5 and Kimi K3, patch by unknown, review by Claude Opus 5.5, text by Claude Opus 5.5 and Gemini 4 Carbon. | GitHub records that it closes qubes-issues#11319, whose finding (H05A-02) it inherits. The same verdict.json as above. 2 of the 3 longest original lines are in a Gemini 4 Carbon message. The original commit shows up without a commit record and its added lines match no session, so patch stays unknown. | agrees, patch stays unknown |
| [QubesOS/qubes-core-admin#997](https://github.com/QubesOS/qubes-core-admin/pull/997) | finding by unknown, verification by Claude Opus 5.5, patch by GPT 6.2 Astra, review by Claude Opus 5.5, text by Claude Opus 5.5 and GPT 6.2 Astra. | All 4 added lines of the original commit are in the omo session "Implement Qubes UDP RPC Service"; the message that wrote the body has model openai/gpt-6.2-astra in the raw log. | agrees |
| [QubesOS/qubes-core-agent-linux#703](https://github.com/QubesOS/qubes-core-agent-linux/pull/703) | finding by unknown, verification by Claude Opus 5.5, patch by GPT 6.2 Astra, review by Claude Opus 5.5, text by Claude Opus 5.5 and GPT 6.2 Astra. | The same session's output shows the original commit SHA; 2 of the 4 longest original body lines are in its input. | agrees |
| [QubesOS/qubes-issues#11380](https://github.com/QubesOS/qubes-issues/issues/11380) | finding by Gemini 4 Carbon, verification by Claude Opus 5.5, review by unknown, text by Claude Opus 5.5 and unknown (original). | No internal ID. The audit lane "Carbon audit recent commits+split apps+templates" wrote up 9 of the 11 specific identifiers in one write-up before the issue existed. | agrees (identifier match) |
| [QubesOS/qubes-gui-daemon#195](https://github.com/QubesOS/qubes-gui-daemon/pull/195) | verification by Claude Opus 5.5, patch by Claude Opus 5.5, review by Claude Opus 5.5, text by Claude Opus 5.5 and Claude Fable 5.2. | GitHub: it closes qubes-issues#10373, opened by Nurmagoz on 2025-10-30, and the body uses a closing keyword. 10 of 10 added lines are in the Opus 5.5 session "Reproduce and fix #10373 SELinux module". The Fable 5.2 review session wrote a draft (overlap 0.58); the Opus 5.5 triage session read it and wrote the final body (5 of the 5 longest lines). | agrees |
| [QubesOS/qubes-issues#11320](https://github.com/QubesOS/qubes-issues/issues/11320) | finding by unknown, verification by Gemini 4 Neon, review by unknown, text by Claude Opus 5.5 and Gemini 4 Neon. | All 34 fingerprint lines of trace 13 are in the outputs of the root session "No important findings" before the trace reached the tracker. Its only ID link (H12-01) came from its own body text, not from a tracker line naming only this item, so finding stays unknown. | agrees, finding stays unknown |
| [robur-coop/qubes-miragevpn#24](https://github.com/robur-coop/qubes-miragevpn/issues/24) | finding by Gemini 4 Carbon, verification by Gemini 4 Carbon, review by Claude Opus 5.5, text by Claude Opus 5.5 and Gemini 4 Neon. | The audit lane "Carbon audit Mirage+quBSD+community repos" holds 6 of the 7 specific identifiers. The lane "L6b: E2E Mirage unikernel PRs" (124 Gemini 4 Carbon messages) wrote 8 files under the linked proof folder. | agrees |
| [QubesOS/qubes-core-admin#1000](https://github.com/QubesOS/qubes-core-admin/pull/1000) | finding by Gemini 4 Carbon, verification by Claude Opus 5.5 and Kimi K3, patch by Gemini 4 Carbon and Claude Opus 5.5, review by Claude Opus 5.5, text by Claude Opus 5.5 and Gemini 4 Carbon. | 132 of 144 added lines are in "Wave 1 Core Python Patches" (Carbon) and 120 of 144 in "Split disposable firewall fix" (Opus 5.5), both before the PR. Finding inherited from qubes-issues#11318; verdict.json as above. | agrees |
| [QubesOS/qubes-core-admin-client#542](https://github.com/QubesOS/qubes-core-admin-client/pull/542) | finding by unknown, verification by Claude Opus 5.5, patch by Claude Opus 5.5, review by unknown, text by Claude Opus 5.5 and unknown (original). | The perf2 orchestrator's output shows the original commit right after its own git commit. The 08:06 ACTIONS row text is in a command of the root session "you are in charge of making the full audit 100% complete...". The PR was posted by perf2 from a lane's file, so the original text stays unknown. | agrees, original text stays unknown |

## What stays unknown and why

| Step | Unknown entries | Why |
|---|---|---|
| finding | 129 | No internal ID sits on a tracker line that names only the item, and no earlier write-up holds 80% of its specific identifiers. Most are 9-12 Dec items found by expansion lanes whose reports used other wording. |
| finding | 23 | The earliest matching write-up is a review, verification or fix session, so the hunt that found it came earlier and left no matching record. The reason names that session. |
| text, original | 20 | The posting session is on record, but it posted a body file that no searched session wrote: perf PRs posted by the perf2 orchestrator from lane files, and items posted from drafts written on the lab hosts. |
| text, original | 3 | The session that wrote the posted text had first read most of it from a file whose writer is not in the stores. |
| text, edits | 20 | Bodies rebuilt by scripts from trace files on 12 Dec; no session wrote the revised text, and the ACTIONS row came from the logging script. |
| text, edits | 13 | No body revision lies within three minutes of the row, so the edit changed only the title. |
| text and review | 9 text, 7 review | Lanes JQ-L5b (13 Dec 02:12-02:38) and JQ-IF2 (13 Dec 00:51-00:52): no session in the searched stores has a brief that names them. |
| patch | 20 | The original commit appears without a commit record, and its added lines match no assistant-written input; these are mostly patches applied from files written on the lab hosts. |
| patch | 3 | Later pushes whose ACTIONS row came from the logging script. |
| verification | 11 | The linked traces were produced outside the searched stores, or were first written by a publishing or judging session. |
| review | 113 | Not settled (see Method). |

## What the rework should know

Gemini models wrote the original text of 132 of the 161 items whose original writer is now known. 110 of those came from the 9-12 Dec root orchestrator "Expanding Qubes security lab and verification passes", which wrote the bodies in its own shell commands a minute or so before posting. 41 PRs have Gemini-written lines in their original commit.

The records show third-party routes for some steps. The third-pass verifiers for the H05A and H12 findings ran on Kimi K3 through nebius (7 entries). One verification and one patch entry went through Kimi K3.1 Pro (one via OpenRouter, one via moonshot). A parallel h05a verifier session ran on DeepSeek V4 Pro, but the verdict file came from the Kimi K3 session, so DeepSeek is not credited.

GPT 6.2 Astra wrote the original patch and text of QubesOS/qubes-core-agent-linux#703 and QubesOS/qubes-core-admin#997 (the omo session "Implement Qubes UDP RPC Service").

## This lane

| Step | Model |
|---|---|
| reading the stores, matching, attribution, hand check, this report | Claude Opus 5.5 (109 assistant messages, all anthropic/claude-opus-5-5; no refusals, no fallback) |

Read-only: nothing was posted, edited, pushed or mailed, no subagents were started, and nothing went to Matrix. The scratch folder /home/user/sec/tmp-attrib was deleted after this report was written.
