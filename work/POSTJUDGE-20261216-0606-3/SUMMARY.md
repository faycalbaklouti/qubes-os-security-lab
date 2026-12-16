# POSTJUDGE-20261216-0606-3

skills loaded: qubes-description-quality, qubes-submission-council, and the JUDGE-QUEUE README step 3, 2026-12-16 06:13 UTC (clear-human-communication, qubes-code-quality and qubes-maintainer-review were not opened: no code and no new prose was judged beyond the D0-D6 checks). Judge model: claude-opus-5-5 (anthropic), from this session's PI_MODEL; no refusal fallback answered.

Six issue-edit items on our own QubesOS/qubes-issues issues. I wrote none of them. Three post, three hold.

| item | decision | reason | style-check (exact bytes, --kind issue) |
|---|---|---|---|
| RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11318 | hold | No PLAN.md for this item, and the new title is in no council round (rounds 1 and 2 judged body.md only), two points of the 02:51Z hold still open. Lane qi-1: write PLAN.md and run round 3 on title and body, or get an orchestrator waiver; the #1000 rework must carry [sec:mid] (live title still [sec:high]). | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11377 | hold | The linked steps proof README and the run it reports are the work of RESUBMIT-ISSUES-qi-4, which has no transcript on aws2 and ran on lanes4 (unreachable, the name doesn't resolve); qi-10 only removed its Models line. Lane qi-10: write the README again in its own session (re-run the steps when a lab has room, or point PROOF at the #261 bare-metal record and re-cut the fold). | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11389 | post | Last clean round's text plus one quoted behaviour-change restoration and the permalink; claims on the steps page and the #101 record. | 0 FAIL, 1 WARN: lead names the sys-gui-vnc pillar, the qubes group and the !! field, which is the precondition a maintainer needs, and no file or function |
| RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11390 | post | Last clean round's text plus only the permalink; steps re-run by the lane on 16 Dec; claims on the steps page and the #272 record. | 0 FAIL, 1 WARN: lead names the .buildinfo file and its Checksums-Sha256 field, where the reader looks, and no function or variable |
| RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11321 | hold | The proof page's per-step model list gives no model for the decisive bare-metal verification run ("by the QubesOS/qubes-core-agent-linux#704 lane"); attribution.json records it as Claude Opus 5.5 (L4-e2e-net). Lane qi-2: fix models.verification, republish with models_step.py, repoint, requeue unchanged text. | 0 FAIL, 1 WARN: W11 on the release line, where the package version and the firewall qube are the release facts |
| RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11366 | post | Last clean round's text plus quoted word-for-word restorations of round-1 clean grounds sentences and permalink repoints; four grounds first; claims on the #43 page. | 0 FAIL, 2 WARN: S11 on the [S]/[E] usage markers the reader needs to create the key; W11 on the four Assuan commands a reviewer looks for in the PR |

Style-check outputs: /srv/qubes-lab/runs/completion-20261212/POSTJUDGE-20261216-0606-3/style-check/<id>.txt. Verdicts: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/<id>.json.

## Live read

The anonymous API quota was used up (0 of 60 left, reset 06:58:31Z), so I didn't wait. Instead I read the public issue page of each issue at 06:28:57Z (no API quota). The raw body embedded in each page is byte-identical to GITHUB-SNAPSHOT (taken 05:11:57Z). All six are open, with 0 comments, and none was updated after the snapshot (latest updatedAt 2026-12-14T04:37:17Z). old_title_sha256 and old_body_sha256 come from that read; for #11366 they equal the values the 03:56Z judge recorded from the API.

## Checks that decided the posts

- Duplicates: submissions.md lists only the issues themselves; the only other queue items for these issues (RESUBMIT-ISSUES-qi-1-...-11318, -11321, RESUBMIT-ISSUES-qi-4-...-11377) are held. Each fix PR is ours and open, and shares the tag (#101, #272 [bug:low]; #43 [sec:mid]).
- Council: each posted body differs from its last clean round's cut only by the restorations quoted in that round's RESPONSES.md and the publisher's permalink replacements (diff checked); each title is the cut-title of its round byte for byte.
- Claims: every number, version and log line was grepped in the tracker at e6bda37 (on origin/main) and the linked records c84ea57 (#101), 1f68637 (#272), 1b96483 (#261).
- Priority: my judgement agrees with every tag; for #11321 and #11366 the kind came from the Gemini finder's original issue and later Claude reviews, so this Claude judgement is the second family's.

## Models for each step (from transcripts and records)

| item | finding | verification | text | council critic |
|---|---|---|---|---|
| 11318 | Gemini 4 Carbon | Kimi K3; Claude Opus 5.5 (L4-e2e-net live run) | Claude Opus 5.5 (qi-1 transcripts attempt-1..3: anthropic and ai-gateway routes of claude-opus-5-5 only; prose_writer model=claude-opus-5-5) | GPT 6.3 Astra |
| 11377 | unknown | Claude Opus 5.5 (TR-issues, #261 proof); the 14 Dec steps run by RESUBMIT-ISSUES-qi-4, model not verifiable (lanes4) | Claude Opus 5.5 (qi-10 transcripts claude-opus-5-5 only); proof README by qi-4 (unverified) | GPT 6.3 Astra |
| 11389 | unknown | Claude Opus 5.5 (attribution.json); 14 Dec steps run by RESUBMIT-ISSUES-qi-5 (lanes4; its README says Claude Fable 5.2, not verifiable) | Claude Opus 5.5 (qi-11 transcript claude-opus-5-5 only, writer.log model=claude-opus-5-5), proof README rewritten by qi-11 | GPT 6.3 Astra |
| 11390 | unknown | Claude Opus 5.5 (earlier runs; qi-11 re-run 16 Dec) | Claude Opus 5.5 (qi-11, as above) | GPT 6.3 Astra |
| 11321 | Gemini 4 Carbon | Kimi K3; Claude Opus 5.5 (L4-e2e-net bare-metal run) | Claude Opus 5.5 (qi-2 transcripts attempt-1..3 claude-opus-5-5 only, writer.out model=claude-opus-5-5) | GPT 6.3 Astra |
| 11366 | Gemini 4 Carbon | Claude Opus 5.5 (L3-e2e-ipc bare-metal run) | Claude Opus 5.5 (qi-2, as above) | GPT 6.3 Astra |
| this judging | | Claude Opus 5.5 (this session) | | |

No Gemini span wrote or changed any submitted file. lanes4 was checked and is unreachable (ssh: name doesn't resolve); the qi-4 and qi-5 transcripts are on neither host I can read.

## Notes

- No council.py round was re-run. Nothing under JUDGE-QUEUE/claimed, held or done was created or removed. No mail items were in this batch.
- Follow-up for the orchestrator: QubesOS/qubes-core-admin#1000 still carries [sec:high] live, while PRIORITY-11318 sets [sec:mid] for both items.
