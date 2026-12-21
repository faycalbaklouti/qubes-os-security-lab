# POSTJUDGE-20261221-1005-1

One item judged. Its verdict file is `JUDGE-QUEUE/verdicts/XEN-QI-4-issue.json`, written via a temp file and a rename. The earlier hold verdict stays as `XEN-QI-4-issue.json.prev-20261221T100501Z`.

| Item | Decision | Reason | Style check |
|---|---|---|---|
| XEN-QI-4-issue (new-issue, QubesOS/qubes-issues, "Compromised stub domain can corrupt Xen memory through an unchecked interrupt bind [sec:mid]") | post | The pre-judge hold is fixed exactly as the orchestrator's 09:55 UTC decision grants. Only the proof link and one six-line trace fold changed, and each fold line matches trace 48 at 583df300 byte for byte. The XEN-QI-4-issue-body round 2 council ran on these exact bytes (sha256 c4ce7eec...) and came back clean. Every other check passes on my re-read. | `--kind issue --sec`: 0 failures, 2 warnings (see below) |

## Style-check warnings

- S6 on line 31: the abbreviation "21 Dec." makes the checker read two short sentences as one long one. The text is unchanged since rounds 1 to 3.
- W12 on line 31: the same span has two plain possessives, "Xen's" and "stub domain's". Both read naturally and are factual.

The full output is in `style-check-issue.txt` in this folder.

## Duplicate check at final read

- Searched submissions.md, the queue's items, claimed, done and held dirs, and the snapshot (taken 09:48:14Z). The snapshot's only nearby item is #11435, a different bug.
- Live anonymous search found our #11436, created 10:05:29Z. It is a different bug: an MSI-X state read in `vmsi.c`, filed by sibling item XEN-QI-5-05. It found nothing else open on this subject.

## Steps and models (from the transcripts)

| Step | Model |
|---|---|
| Finding, R4.3 patch 0012, upstream patch staging-03, booted test run (trace 48) | not recorded, as the proof page says |
| Reviews of the finding and patch | Claude Opus 5.5 (4 Dec), Claude Fable 5.2 (6 Dec) |
| R4.4 source review | Gemini 4 Neon, then Claude Opus 5.5 (21 Dec) |
| Priority (sec:mid) | XEN-QI-PRIO-20261221 (Claude Opus 5.5); the Gemini planning lane agreed |
| Issue text, hold fix, plan, responses | Claude Opus 5.5. XEN-QI-W-4 transcripts on aws2 contain only claude-opus-5-5. |
| Proof page README | Claude Opus 5.5. DOCS-PROOF-QI4-20261221 transcript on aws2 contains only claude-opus-5-5. |
| Council critic and reader (all rounds) | GPT 6.3 Astra |
| This judgement | Claude Opus 5.5 (this session's transcript: claude-opus-5-5 only) |

No council round was re-run, no subagent was started, and nothing was posted, pushed or mailed. No mail item was among my items.
