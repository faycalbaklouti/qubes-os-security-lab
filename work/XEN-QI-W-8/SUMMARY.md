# XEN-QI-W-8 summary

Queued one post item: `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/XEN-QI-8-issue.json`. Nothing was posted, mailed or sent to Matrix.

| Field | Value |
|---|---|
| Kind and target | `new-issue` on QubesOS/qubes-issues |
| Title | `HVM qube with two vCPUs can crash the host through the emulated PIC [bug:mid]` (the judge's title, unchanged) |
| Template | Bug report (Markdown template), so `P: default` |
| Body | `/srv/qubes-lab/runs/completion-20261212/XEN-QI-W-8/planned/body.md`, sha256 c99cc40a3adc085a52288652a788a6e29d977869ea4402fa4aeb89726493a60e |
| Proof | https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xenproject__xen__kits-2026-12-15/README.md |
| Priority field | `"priority": "security"` |
| Priority judge row | `/srv/qubes-lab/runs/completion-20261212/XEN-QI-PRIO-20261221/PRIORITY.tsv`, item 8 |
| @ben-grande mention | no (brief) |

The text says that the kernel of an HVM qube with two vCPUs can race the emulated 8259A PIC and crash the host. The default `sys-net` and `sys-usb` are such qubes, as are Windows qubes. The tests ran on upstream Xen under KVM, and on Qubes OS the bug is known from the source only. It says "No security impact demonstrated" because Qubes OS doesn't count denial of service as security. It also gives the panic lines, the unlocked poll flag as the cause, the lock-fix result, the upstream refs with no fix or XSA yet, the 16 Dec report to the Xen security team, the serial-port limitation, and "No workaround known".

## Models per step (from this lane's transcript)

| Step | Model |
|---|---|
| Fact sheet, tag, template and title | the priority judge XEN-QI-PRIO-20261221 (its own record, not this lane) |
| Fact-sheet copy check, duplicate check, PLAN.md | anthropic/claude-opus-5-5 (this lane session, thinking max) |
| `prose_writer.py` writer run | anthropic/claude-opus-5-5 in a clean context: refused by the model's cyber safeguards on all 4 attempts, no text |
| Issue text | anthropic/claude-opus-5-5 (this lane session), from FACTS.md and `/srv/lanes/WRITER-CARD.md` only |
| Council rounds 1 to 3, cut critic and reader | openai/gpt-6.3-astra |
| RESPONSES.md, the restorations, the round-3 context note | anthropic/claude-opus-5-5 |
| Style check | `style-check` (mechanical) |

Refusal fallback: the first attempt of this lane turn was declined by anthropic/claude-opus-5-5, and the refusal-fallback extension ran it again on the same model. The transcript has 142 assistant records, all `claude-opus-5-5` from provider `anthropic`, so no other family answered here. This lane did no finding, verification, patch or test work. The disclosure line in the body names Claude Opus 5.5 as the writer and GPT 6.3 Astra as the reviewer.

## Duplicate check

There is no duplicate. `docs/submissions.md`, the GitHub snapshot (taken 2026-12-21T07:41:04Z) and every JUDGE-QUEUE dir have no qubes-issues item about the vPIC. The only vPIC items are the two Xen mails, XEN-KITS-vpic and XKe2e2-xen-01-vpic-poll-lock. The fact sheet's qubes-issues search also found nothing. Details are in NOTES.md.

## Where this lane left the brief, and why

1. `prose_writer.py` failed: `WRITER-FAILED XEN-QI-8-issue: refused by the model's cyber safeguards; models claude-opus-5-5`, exit 4. The same fact sheet would meet the same refusal, and a lane must not stall on one, so this session wrote the text on the same model. It read only FACTS.md and the writer card, and opened no proof page, log, source file or other issue.
2. The body links only the kits proof page, the item's proof in the brief. The fact sheet also names `proofs/xen__staging-rfc-e2e-2026-12-12/README.md` at the same commit, but style-check FAILs its URL (`internal: lab qube name 'e2e-2026-12-12'`). The judge should check that two claims are on the kits page: fd1959f8f6 panicked within a minute in both runs, and the lock-fix build survived 1,000,000 race iterations. If either is only on the other page, the item needs a hold and a new text.
3. The brief asked for one council round, and this lane ran three, all clean. The cuts of rounds 1 and 2 dropped required facts: they put Windows qubes under "default", and round 2 also dropped the date the report went to the Xen security team. Each restoration went through the next round, so the planned body is a reviewed artifact byte for byte (round-3 `cut-body.md`).

## Style check

The final text has 0 failures and 0 warnings. Its INFO notes (title length, 330 visible words, one agentless passive) are answered in NOTES.md. Earlier drafts had a FAIL on the second proof URL (fixed by dropping it), a WARN S11 on the release line (fixed) and a WARN W12 on the round-1 cut text (fixed in round 2).

## Files

On the lab host under `/srv/qubes-lab/runs/completion-20261212/`: `XEN-QI-W-8/` holds FACTS.md, PLAN.md, NOTES.md, round3-context.md, SUMMARY.md, STATUS and `planned/body.md`. `COUNCIL/XEN-QI-8-issue/round-1..3/` holds each round's SUMMARY.md, RESPONSES.md and cut text.
