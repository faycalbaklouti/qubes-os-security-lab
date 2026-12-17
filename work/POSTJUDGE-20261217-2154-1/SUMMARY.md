# POSTJUDGE-20261217-2154-1

skills loaded: qubes-description-quality, qubes-submission-council, clear-human-communication (qubes-code-quality and qubes-maintainer-review rules applied from the brief; no code item) 2026-12-17T21:59Z

| Item | Kind, target | Decision | Reason | Style-check |
|---|---|---|---|---|
| ENTRY-L1-WRITER-20261217 | new-issue, QubesOS/qubes-issues, "Limited sys-gui can assign dom0 PCI devices to qubes it displays [sec:low]", Bug report template | post | Body is council round 3's clean cut text with only the council-allowed edits and the mechanical proof-link fill (sha256 dac2e586...); proof public at tracker 8ad86e9aa446 and every trace line and version is in its logs; no duplicate, ours or anyone's; four security grounds present; sec:low agrees | `--kind issue --repo QubesOS/qubes-issues --title`: 0 failures, 1 warning |

Verdict: `JUDGE-QUEUE/verdicts/ENTRY-L1-WRITER-20261217.json` (written with a temp file and rename, 22:01Z).

## WARN answer

- S6 long_sentence on the closing "Written with AI assistance: ..." line: kept, because the disclosure has to be one sentence that names every model (house form).

## Notes for the orchestrator

- "dom0 ... saves both options with the assignment in qubes.xml": the logs show the device line and the first `<option>` line (`permissive`); qubesd's assigned list shows both options, and qubes-core-admin writes every option in one loop (`qubes/vm/__init__.py:606`). I accept the sentence as supported.
- The proof page's council row says "a cut pass and a reader test on the issue title and text" although two text rounds ran. It understates, so no hold.
- The body differs from the round-3 cut artifact (d014e5ee) in three places: rejected cut 1 restored (the "what was shown" ground), one reader-skimmed sentence deleted (both allowed by the council's own instruction and answered in round-3/RESPONSES.md), and `<PROOF_URL>` replaced with the permalink (recorded in the item's `proof_placeholders_replaced`).
- The item's top-level `body_sha256` (68e92c86) is the pre-fill hash; the verdict carries the hash of the bytes approved (dac2e586).
- No mail items in this batch.

## Models, from the transcripts (aws2 /srv/lanes/<lane>/out.jsonl)

| Step | Lane | Model |
|---|---|---|
| finding and first live check | ENTRY-ADMINAPI-20261217 | Claude Opus 5.5, 98 of 98 assistant messages |
| independent reproduction (proof logs and harness) | ENTRY-ADMINAPI-20261217-ver | Gemini 4 Neon, 36 of 36 |
| kind, priority, routing | PRIORITY-ENTRY-L1-20261217 | Gemini 4 Neon, 14 of 14 |
| duplicate check, plan, second run, proof README, issue title and text | ENTRY-L1-WRITER-20261217 | Claude Opus 5.5, 121 of 121 |
| council (plan; cut passes and reader tests) | COUNCIL/ENTRY-L1-WRITER-20261217 rounds 1-3 | GPT 6.3 Astra |
| this judgement (all checks, verdict) | POSTJUDGE-20261217-2154-1 | Claude Opus 5.5, every assistant message (no fallback) |

## Sources read at the final read (about 22:00Z, anonymous API, 40 requests left)

- Search: `repo:QubesOS/qubes-issues admin-local-rwx`, `sys-gui assign pci`, `"admin-global-permissions"`, `org:QubesOS admin-local-rwx is:pr`.
- QubesOS/qubes-issues#11416 comments (none), QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102 comments and reviews (none), #74 (open, template property reads), #11323 comment 7331052918 (quote matches).
- GitHub snapshot taken 2026-12-17T21:15:01Z; tracker docs/submissions.md; JUDGE-QUEUE items, claimed, done, held, parked.
- style-check output: aws2 /srv/lanes/POSTJUDGE-20261217-2154-1/scratch/style-issue.txt (copied as style-issue.txt here).
