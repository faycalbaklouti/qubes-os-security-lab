# POSTJUDGE-20261216-1308-1

skills loaded: qubes-description-quality (style-check, D5.1), qubes-submission-council (steps 1-5, short replies) 2026-12-16T13:12:28Z
Judge model: claude-opus-5-5 (anthropic), all 41+ assistant messages of this session's transcript.

| item | decision | reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-ISSUES-other-3-reply-128 (comment on mirage/mirage-net-xen#128) | hold | The bare "#47" (three places, first line included) autolinks on this repo to mirage/mirage-net-xen#47, an unrelated 2016 PR ("Require cstruct 2.1.0 for hexdump_pp"), and would add a cross-reference there; it must be mirage/shared-memory-ring#47. The council has no PLAN.md and no orchestrator decision waives it. Lane RESUBMIT-V3-ISSUES-other-3 fixes both, runs one cut-only reply round, and re-queues. | --kind comment --repo mirage/mirage-net-xen: 0 FAIL, 5 WARN (style-check-reply-128.txt) |

## What passed
- Thread at final read (2026-12-16T13:12:28Z): open; only comment palainp 2026-12-16T12:48:59Z; nothing after it. No reply of ours on the thread, no other queue item for it.
- Every number in the reply is on the published proof page (tracker c195cf93, on origin/main, raw URL 200): 554881e, T1 consumed=256, T4 listen_exn=None, T2/T3/T5 still failing.
- Every code claim checked by me at mirage-net-xen 03d7ac1: tX.ml L88-93 int_to_status has only four statuses, L114 failwith on None; netif.ml L238-245 check_reply fails on DROPPED/NULL/ERROR; L826-829 on_failure re-raises; L836 assemble_packet uses Lwt_list.iter_s; L861-873 rx_poll catch logs it; L882-884 Front.poll in listen, L888-892 catch handles only Netback_shutdown.
- Council round 1 (reply, cut + reader, openai/gpt-6.3-astra) RESULT clean; RESPONSES.md answers all points; differences between cut text and final text (proof link filled by publisher, disclosure line naming the real models, a trailing space) are recorded.
- Disclosure line true against transcripts and writer.log.

## WARNs (one sentence each)
- S11 parenthetical, line 3: the two code-link parentheses are the permalinks palainp needs to find the exception source; acceptable.
- W11 identifier density, line 3: he asked where the exception comes from, so the identifiers are the answer; acceptable.
- W11 identifier density, line 5: same, it answers his "joker match or missed variant" with the exact match; acceptable.
- S6 semicolons, line 9 (two): they separate steps inside the required disclosure parenthesis; acceptable.

## Steps and models (from transcripts)
| step | model |
|---|---|
| original #128 finding | Gemini 4 Carbon (RESUBMIT-ATTRIB, per item record) |
| re-verification, harness re-run vs shared-memory-ring 554881e, FACTS | Claude Opus 5.5 (lane RESUBMIT-V3-ISSUES-other-3 out.jsonl + attempt-1/2: 378 assistant messages, all claude-opus-5-5) |
| reply draft | Claude Fable 5.1 (writer.log: model=claude-fable-5-1) |
| permalinks, disclosure fix, RESPONSES | Claude Opus 5.5 |
| council cut + reader | openai/gpt-6.3-astra |
| this judgement, code re-check | Claude Opus 5.5 (this session) |

Transcripts: the writer lane's out.jsonl is on this host (aws2); "ssh aws2" / "ssh lanes4" do not resolve from here, and the local copy was enough.
No mail items in this batch.
