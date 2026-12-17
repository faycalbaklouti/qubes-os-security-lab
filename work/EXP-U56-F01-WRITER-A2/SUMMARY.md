# EXP-U56-F01-WRITER-A2: patchless report to the Xen security team for the FRED ERETU event-data leak

This lane continues EXP-U56-F01-WRITER, whose host became unreachable at about 19:59Z on 15 Dec. It finished the public bug-report mail and the public proof folder for finding EXP-U56-F01 and queued the mail for the mail judge. Nothing was posted or mailed. Writer: Claude Opus 5.5 (Fable 5.2 unavailable; writer gate). STATUS: done.

## What is ready

| Item | Path (on aws, under /srv/qubes-lab/runs/completion-20261212) | sha256 |
|---|---|---|
| Mail, patchless, to security@xenproject.org, with the proof page permalink | EXP-U56-F01-WRITER-A2/planned/xen-fred-eretu-mail.txt | 61b37e659247a39f482543e5b8cab1fce6080c615f05bc90dd586cc100db5d9e |
| Proof folder (README, scrubbed logs, tests, scripts; 298 files, 2.2 MB, no binaries, no .diff) | EXP-U56-F01-WRITER-A2/proof-for-publish/xen__x86-fred-eretu-event-leak/ | README 9116687215bc4e6df319361d8e40453974c3c4e2c666e52ddf280eda96ceefd0 |
| Judge queue item (kind mail) | JUDGE-QUEUE/items/EXP-U56-F01-WRITER-A2.json | |

Headers: From `faycalbaklouti <uugzozefng@proton.me>`; To `security@xenproject.org`; no Cc (orchestrator decision of 17 Dec 01:45Z: a Xen security report goes to the security team alone, as rule 1 of Xen's AGENTS.md asks). Subject: "x86/fred: #PF on ERETU can leak other domains' fault addresses to PV guests" (no tag in a Xen subject; queue tag `[sec:low]`).

The queue item is named after this lane, as the runner note asks, instead of the EXP-U56-F01-WRITER.json named in the original brief.

## What the mail says (V facts)

A 64-bit PV guest kernel with one vCPU and no privileges can receive page-fault addresses of other PV domains on the same CPU, dom0 included, when Xen uses FRED and the return to the guest takes a page fault. handle_eretu_event() (xen/arch/x86/traps.c:2578 at RELEASE-4.22.0, 2552 at staging 63ff34b475b8; introduced by 99edc6c2a0f5) copies the event data from the guest frame onto the fault frame instead of the other way. Shown only in Bochs (emulated Intel FRED, fred=1): 12 dom0 addresses in 250,000 returns on stock 4.22.0, 409 of 50,000 across two domUs, 64 non-zero values on the Qubes OS R4.4 development hypervisor; none with the line swapped or with fred=0. FRED is on by default and documented as fully supported on AMD; Intel is opt-in tech preview. Affected: 4.22.0, 4.22.1, stable-4.22, staging; 4.21.1-4.21.3 carry the line through a backport with FRED off by default. Qubes OS R4.4 (in development) is in scope; R4.3 (Xen 4.19.6) isn't. Workaround: fred=0. Fix in words: make the event-data line copy from the fault frame into the guest frame, like the four assignments after it. Not tested: real FRED hardware, AMD, an installed Qubes OS system, other kinds of event data, and triggering from user space in a PV guest. The research is stated as public from the start, in one sentence, with the proof link.

## What this lane did

1. Re-ran the duplicate check at 21:50Z and 23:02Z: no report or fix on xen-devel (to msg01170) or in the XSA list (to XSA-552); nothing in the tracker or the judge queue. The faulty line is still at all heads (staging 63ff34b475b8, stable-4.22 59e7e3917930, stable-4.21 5304bfb1577b), and handle_eretu_event() is byte-identical to the tested staging build.
2. Answered the old lane's open arbiter rounds: the mail's round 5 (clean, non-blocking points applied) and the README's round 5 (4 blocking points; the arbiter was followed on each).
3. Ran four rounds under this lane's items. Round 2 blocked on a sentence added in round 1, an unverified claim that a compromised device model in a stub domain wouldn't be enough. That claim was replaced with what was and wasn't tested: the tests triggered the path only from a PV guest kernel, and the user-space route is named as untested. Rounds 3 and 4 were clean; the round-3 precision points were applied ("when Xen uses FRED"; one event-data value per faulting return, usually the guest's own); the round-4 points changed no fact.
4. Checked the facts the texts state: line numbers at RELEASE-4.22.0 (d45d5687f144), the boot lines in all 66 serial logs (50 FRED, 16 IDT), CTXT_SWITCH_STACK_BYTES = sizeof(struct cpu_user_regs), and the model mix in the finder's and verifier's transcripts.
5. Checked the proof folder scrub: no lab host name, IP, lane ID, lab path or boot-ID value; no .diff, .patch or corrected line; no binaries.

## Council record

| Item | Rounds | Last result |
|---|---|---|
| COUNCIL/EXP-U56-F01-WRITER (plan round 1, mail rounds 2-5) | 5, all answered | round 5 clean (arbiter) |
| COUNCIL/EXP-U56-F01-WRITER-README (README rounds 1-5) | 5, all answered | round 5 blocking (arbiter), followed |
| COUNCIL/EXP-U56-F01-WRITER-A2 (mail) | 1 clean, 2 blocking, 3 clean, 4 clean; all answered | round 4 clean, 3 valid, 0 blocking |
| COUNCIL/EXP-U56-F01-WRITER-A2-README (README) | 1 clean, 2 blocking, 3 clean, 4 clean; all answered | round 4 clean, 3 valid, 0 blocking |

Critics in every round of this lane: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (council.py --author anthropic/claude-opus-5-5). The queued mail and README are byte-identical to the round-4 inputs.

## Mechanical checks on the final texts

- style-check --kind mail --repo xen-project/xen: 0 failures, 1 warning (S6 on the one-line Models used line, which must stay one line). Run without --title, because the Xen subject has no tag by plan decision.
- style-check --kind issue --sec on the README: 0 failures, 1 warning (the same S6).
- render_md checks on the README: 0 errors, 0 warnings (the browser table-width measurement was skipped; aws2 has no playwright).
- Mail lines over 72 columns: only the Subject header, two verbatim log lines and the Models used line.

## Model attribution (from the transcripts on aws2)

| Step | Model | Messages |
|---|---|---|
| Finding, tests and emulator runs (EXP-U56) | Claude Opus 5.5 | 584, 562 with tool calls |
| Log recheck (EXP-U56) | Gemini 4 Neon | 13, 12 with tool calls |
| Verification and the dom0 test (EXP-U56-ver) | Gemini 4 Neon and Gemini 4 Carbon | 55 and 31, 46 and 19 with tool calls |
| Text (both writer lanes) | Claude Opus 5.5 | |
| Review | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | |

The other messages in those transcripts did no work: 10 ai-gateway Opus 5.5 and 1 Fable 5.2 message in the finder lane were connection errors, the 2 Opus 5.5 messages in the verifier lane were safeguard declines, and the GPT 6.3 Astra fallback in this lane's attempt-1 made 3 error turns without tool calls. The finding (Anthropic) and the verification (Google) come from two model families.

## For the judge

- Before sending: re-read xen-devel and the XSA list for a report or fix of this bug since the mail judge's check of 17 Dec 01:52-01:54Z. The proof page is published (tracker 30df593) and its permalink is in the mail. Xen's AGENTS.md rule 2 applies as in done/XEN-VTD-REPLY-20261214.md. The full checklist is in the queue item's notes.

## Follow-ups

- Proof README: name a static C library in the prerequisites (glibc-static on Fedora) for the static dom0-victim build in step 6 (README round 4, Gemini 4 Neon N2). It was left for the next edit of the page, because the four-round limit had been reached.
- qubes-issues: a short Qubes OS R4.4 pointer issue only after the Xen security team has answered (plan decision 7a; the report goes to security@xenproject.org alone, so there will be no xen-devel archive link).
- For the Xen team, named in both texts as untested: whether user space in a PV guest can reach the path through LDT support in the guest kernel. If it can, the attacker is wider than a PV guest kernel.


## Hold answer (2026-12-17T01:18:50Z)

The mail judge's only hold point was the PROOF_URL placeholder. The proof page was already published (tracker 30df593, identical README, superset of logs), so the placeholder now holds the README's blob permalink at that commit, and nothing else in the mail changed (sha256 db23e211...). The plan round was clean. The item was updated in place for re-judging. STATUS done.

## Route change (2026-12-17T02:09Z)

The mail judge held the item on the route only (verdict of 01:55Z), after the orchestrator decision of 01:45Z (user, 17 Dec: "you can send to security but remind that there is no embargo and repo is public"). The mail now goes to security@xenproject.org alone, with no Cc. Its second paragraph says there is no embargo and that the finding, its proof and the rest of the audit are public in a GitHub repository, followed by the unchanged proof-page sentence and link. That paragraph replaces the old one after the fourth paragraph, which said the report went to the list. Nothing else in the text changed (diff against the round-4 input: route-change-vs-round4.txt). style-check --kind mail: 0 failures, 1 warning (S6, the one-line Models used line). No new council round, as the decision allows. The queue item was updated in place (target, headers, mail_sha256, route_change, notes) and is newer than the verdict. Written by Claude Opus 5.5. STATUS done.
