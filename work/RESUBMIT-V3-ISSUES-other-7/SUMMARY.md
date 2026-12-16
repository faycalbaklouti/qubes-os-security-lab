# RESUBMIT-V3-ISSUES-other-7: SUMMARY

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T04:32Z (qubes-code-quality not needed: no code was written)

| issue | written or skipped and why | council result | queue item |
|---|---|---|---|
| [mirage/mirage-tcpip#545](https://github.com/mirage/mirage-tcpip/issues/545) | written: body rewritten in place, title unchanged. Held after round 3 (the reader asked what the fix does, and the issue proposes none); the orchestrator granted round 4 as `--kind issue` (GRANT-ROUND-4, 16 Dec 05:53Z). The final body is the round-4 cut text byte for byte. | plan r1 blocking (answered), prose r2 and r3 blocking (answered, held), issue r4 clean | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-7-mirage-tcpip-545.json |
| [rustybird/qubes-split-dm-crypt#6](https://github.com/rustybird/qubes-split-dm-crypt/issues/6) | written: body rewritten in place, title unchanged | plan r1 blocking (answered), prose r2 clean | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-7-qubes-split-dm-crypt-6.json |

## What changed and why
- #545: the old body said robur-coop/qubes-miragevpn "still pins" mirage-net-xen 2.1.5. Its config.ml asks only for `~min:"2.1.3"`, so the claim is gone. The mirage-net-xen 2.1.9 behaviour is now marked as read from the source (permalink), not tested. The patch offer and the patched-run output are dropped (they stay on the proof page). There is one fold with the decisive harness lines (six FAIL lines and the T7 control).
- #6: the outcome is stated in prose, with the trace in one fold: the attach error, the running disposables, the header disposable's files, the read-write attachment, the failed detach, and the disposables still running afterwards. The text states the wanted behaviour instead of prescribing an EXIT trap. The workaround names the two disposables from the attach output, and the untested cases are stated.
- Both issues: no comments, labels or linked PRs (GitHub snapshot of 16 Dec 04:07 UTC), so no quoted sentence had to be kept. Upstream heads are unchanged since filing (mirage-tcpip 6147c0c, split-dm-crypt cd18d42, git log on 16 Dec). No duplicates (submissions.md lists only the issues themselves, there are no JUDGE-QUEUE items for them, and neither repository has a linked PR). The anonymous GitHub API was rate-limited, so the snapshot was used.
- Kind tags are kept as [bug:low] on both. There is no reason to change them.

## Style check (final texts)
- #545: 0 FAIL, 0 WARN on the round-4 text (/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-ISSUES-other-7/ISSUE-mirage-tcpip-545/style-check.txt). One INFO (S2, long subject in "Any such packet reaching ...") is kept because the sentence was in the clean round and holds who hits the bug.
- #6: 0 FAIL, 1 WARN: "issue titles carry no component prefix". The title is kept as the brief requires (keep the title), and the rule is about qubes-issues' C: labels, which this repository doesn't have.

## Council records
- #545: /srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-ISSUES-other-7-mirage-tcpip-545/round-1..4 (RESPONSES.md in each)
- #6: /srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-ISSUES-other-7-qubes-split-dm-crypt-6/round-1..2 (RESPONSES.md in each)

## Models, per step (from attribution.json and this lane's transcript)
| step | #545 | #6 |
|---|---|---|
| finding | Gemini 4 Carbon (EXP-U8) | Gemini 4 Carbon (EXP-U13) |
| verification | Gemini 4 Neon, Claude Opus 5.5 (EXP-U8-ver; harness) | Claude Opus 5.5, Gemini 4 Neon (EXP-U13-ver; live Qubes OS 4.3.2) |
| earlier review | unknown (attribution.json: no pre-posting review recorded) | Claude Opus 5.5 (judge JQ21-U13) |
| this lane: plan, facts, source checks, edits, responses | Claude Opus 5.5 | Claude Opus 5.5 |
| this lane: body draft | Claude Fable 5.1 (prose_writer.py) | Claude Fable 5.1 (prose_writer.py) |
| this lane: council critic and cuts | GPT 6.3 Astra (rounds 1-3), Gemini 4 Neon via ai-gateway (round 4) | GPT 6.3 Astra (rounds 1-2) |
| kind judgement | unknown for the original tag (no record), kept by Claude Opus 5.5 | same |

## Round 4 for #545 (16 Dec, after the orchestrator's grant)
- Round 4 ran with `--kind issue` (Gemini 4 Neon critic and reader, via ai-gateway). It made 4 cuts and the reader result was clean. All cuts are taken and no word was restored; the answers are in round-4/RESPONSES.md. The valid echo control now shows only in the fold's T7 line.
- Before queueing I checked again: there are still no comments, labels or linked PRs (snapshot of 16 Dec 06:16 UTC), and upstream main is still 6147c0c (git ls-remote).
- The #6 item was not touched.
