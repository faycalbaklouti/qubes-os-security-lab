# RESUBMIT-V3-ISSUES-other-2: summary

All five issues were rewritten to the 15/16 Dec standard and queued as `issue-edit` items. No issue was skipped: none has a maintainer comment disputing the finding, and nobody quoted a sentence from any of the old bodies.

| issue | written or skipped and why | council result | queue item |
|---|---|---|---|
| mirage/qubes-mirage-firewall#238 | written; new title (symptom, no `rules.ml:` prefix), tag `[sec:mid]` kept; points 1/2 kept because palainp cites them in #243; points to palainp's #243 | round 1 blocking (reader: what fixes it was not stated), round 2 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-238.json |
| arkenoi/qubes-dispvm-fetch#1 | written; new title (symptom), tag `[sec:low]` kept; points to our PR #2 | round 1 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-2-qubes-dispvm-fetch-1.json |
| arkenoi/qubes-win-idd-driver#10 | written; title unchanged (`[sec:low]`); unrelated Windows-tools paragraph dropped; points to our PR #11 | round 1 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-2-qubes-win-idd-driver-10.json |
| mirage/qubes-mirage-firewall#239 | written; new title (symptom), tag `[sec:low]` kept; points 1/2/3 kept because palainp cites them in #244; points to palainp's #244, point 3 stays open | round 1 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-239.json |
| ben-grande/qusal#147 | written; title unchanged (`[bug:mid]`), no security grounds; follows the repository's `bug.md` template minus its "Commitment" confirmation (an AI can't truthfully confirm it read those pages; the judge note says so); points to our PR #148 | round 1 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-2-qusal-147.json |

Per-issue folders (FACTS.md, body.writer.md = writer output, body.pre-council-r*.md, body.md = final, title.txt where it changes, style-check.txt, council logs, queue-item.json): `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-ISSUES-other-2/ISSUE-<repo>-<number>/`. Council records: `/srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-ISSUES-other-2-<repo>-<number>/` (SUMMARY.md and RESPONSES.md in every round).

Proof links point to tracker commit `538c83c0` (the current tracker HEAD; all seven permalinks answered HTTP 200). No new proof folder was needed, so there is nothing in proof-for-publish/.

## Edits after the writer and after the cut rounds (all by this lane, Claude Opus 5.5)

- All: removed the `# Title` line the writer put at the top of three bodies; disclosure sentence shortened to end "..., without a manual re-run." (style check flagged the semicolon).
- #238: added that the bash `/dev/udp` step was not what my run used (a Python probe sent the same packet); round 1: restored Expected/Actual, said what #243 changes (palainp's own description); round 2: restored "#243 fixes this:".
- #239: "safe" became "fail closed" with the exact reason; added "sending its own packets" and kept "I tested this" (security grounds the checker requires, restored after the cut).
- dispvm-fetch#1: restored the Actual line after the cut.
- win-idd-driver#10: added "sending qrexec calls that the testbed policy allows" (what the attacker controls); restored one normal-use sentence after the cut.
- qusal#147: replaced the writer's invented steps (`sed`, `systemctl restart qubes-firewall`, `curl`) with the steps run.sh actually ran; dropped the template's "I confirm that I have read..." block.

## Style check: remaining WARNs, one sentence each (no FAIL anywhere)

- #238 W11 line 20 (`proto=`, `matches_proto`, `specialtarget`): the cause sentence must name the function and the two rule fields a maintainer looks up, and the link sits next to it.
- #239 W11 line 3 (`netvm` empty, `--ipv4-gw`): these are the exact settings that define the OpenBSD-like setup in the README, so a maintainer needs them to recognise it.
- #239 W12 line 5 ("the firewall's lookup ... the client's own reply"): two possessives on people-like nouns (firewall, client), not on identifiers; rewriting them as "of" phrases reads worse.
- #239 W11 line 9: the workaround has to show the rules the user types (`accept dsthost=<name>`, `drop`, `dsthost=<IP or subnet>`).
- dispvm-fetch#1 lead names code: the only code is the command the user runs, `qubes-dispvm-fetch --sha256`, which is the subject of the report.
- qusal#147 title component prefix: the title is unchanged by request (we don't retitle bug items here), and the no-prefix rule is the qubes-issues convention; in this repository `sys-wireguard:` names the formula.
- qusal#147 W11 lines 9, 11, 12, 22: each item names the script, config line or policy file a maintainer has to open (`qvm-wireguard`, `DNS=`, `50-sys-wireguard-var`, `sys-audio`/`sys-usb` policies); the steps line names the file path to run.

## Model record (from my transcript, the writer and council records, and RESUBMIT-ATTRIB/attribution.json)

| step | model |
|---|---|
| finding (all five) | unknown (attribution.json lists no model) |
| earlier verification | #238, #239: Claude Fable 5.2 and Gemini 4 Carbon (review records); #243/#244 bare-metal tests by lane MV2-T on Claude Opus 5.5 (its SUMMARY: every step on Opus 5.5, no fallback). dispvm-fetch#1, win-idd-driver#10: Claude Opus 5.5. qusal#147: Claude Opus 5.5, Claude Fable 5.2, Gemini 4 Carbon |
| fact sheets, cause line checks, steps from run.sh, edits, style checks, queue items (this lane) | Claude Opus 5.5 (`anthropic/claude-opus-5-5`); no refusal fallback answered in this session |
| text | Claude Opus 5.5 via prose_writer.py in a clean context (MODEL.txt / WRITER-MODEL.txt: `claude-opus-5-5`; Fable 5.2 access constrained, writer gate chose Opus) |
| cut-only critique and reader | #238: Gemini 4 Neon via ai-gateway (round 1), GPT 6.3 Astra (round 2); #239, dispvm-fetch#1, qusal#147: GPT 6.3 Astra; win-idd-driver#10: Gemini 4 Neon via ai-gateway (critique only, no text written by Gemini) |

## Notes for the orchestrator

- The writer sessions finished in about a minute each, but the `omo` processes did not exit, so prose_writer.py hit its 30-minute timeout for #238 and #239 before saving. I took those two texts from the writer's own session records (`/srv/lanes/writer-agent/sessions/--srv-prose-writer-RESUBMIT-V3-ISSUES-other-2-<item>--/*.jsonl`) with prose_writer.py's rule (last non-error assistant text, Claude models only), recorded in each folder's WRITER-MODEL.txt. Killing the hung `omo` processes let the other three prose_writer.py runs exit normally and save their own output. Other lanes' writers showed the same hang (about 25 `omo -p` writer processes were running at once on aws2).
- Each queue item notes: re-read the live body before the PATCH, and for #238/#239 hold if palainp merged #243/#244 in the meantime (the text says they are open).
- No VMs, labs or bare-metal jobs were started by this lane; nothing to clean up.
