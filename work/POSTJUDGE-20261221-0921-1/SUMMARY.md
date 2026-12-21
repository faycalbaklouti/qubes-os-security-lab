# POSTJUDGE-20261221-0921-1 summary

| Item | Decision | Reason | Style check |
|---|---|---|---|
| XEN-QI-2-issue (new-issue, QubesOS/qubes-issues, [sec:mid]) | hold | Steps to reproduce names the XTF test `test-hvm64-expu19v-ioreq-check`, but the linked proof runs `test-pv64-expu19v-ioreq-check` (kits-2026-12-15 `scripts/ioreq_run.sh`; the body itself calls it a PV domain). The hvm64 name appears on neither proof page. Fix: XEN-QI-W-2 corrects that one name (the priority lane's FACTS.md has the same slip), and the orchestrator either settles the change in ORCHESTRATOR-DECISIONS.md or the lane runs one more text round, then re-queues with the new sha256. | `--kind issue --sec --repo QubesOS/qubes-issues --title ...`: 0 failures, 1 warning. The W11 on line 30 (the R4.3 disassembly sentence) is acceptable: the identifiers are what a maintainer needs to repeat the check. Output in style-check.txt. |

Verdict: `JUDGE-QUEUE/verdicts/XEN-QI-2-issue.json` (written 09:27:37Z, temp file then rename). Body sha256 bb3a1f7da8bd9ddd101564d9f98d548d19ecfe610ca4467f7262adc22767c96e.

## What else was checked (all pass)

- Duplicates: an anonymous qubes-issues search for `ioreq` found only our #11422, #11325 and the closed #11327. The orchestrator's authenticated search at 09:10Z found none either. No queue dir has an XEN-QI-2 entry.
- Facts checked: the branch heads are staging 4d908c5ec8, stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179 (`git ls-remote` on xenbits). The `ioreq_server_alloc_pages()` code matches at staging, and so does the AGENTS.md 5.1 quote. On qubes-vmm-xen, release4.3 60777e8 is 4.19.6-9 and main 9b0525d is 4.22.0-1, and neither carries an ioreq.c patch. The proof shows 32752 -> 32751 pages with GFN 0xfeff0 still `HVMMEM_ram_rw`. `wave1.sh`, `wave2.sh`, `ioreq_run.sh` and `expu19v_set_target` exist at tracker commit 583df30, which is on origin/main. The #11325 live cross-qube read and write is in its body.
- Council: round 1 text came back clean, the two blocking points of round 2 (plan) are answered, and round 3 text came back clean (GPT 6.3 Astra). The final text is what RESPONSES.md describes.
- Template, title tag, disclosure line and the four security grounds: all pass. The priority sec:mid agrees.

## For the orchestrator

The item and ORCHESTRATOR-DECISIONS.md call PRIORITY-qubes-issues-XEN-QI-2-issue the "second-family" priority verdict. Its transcript is all claude-opus-5-5 (135 assistant messages), and so is XEN-QI-PRIO-20261221's (475). The cross-family view on the tag is GPT 6.3 Astra's round-2 plan critique, which kept `[sec:mid]`, and this judge (Claude) agrees.

## Models per step (from the transcripts on aws2)

| Step | Model |
|---|---|
| Issue text, plan and responses (XEN-QI-W-2: out.jsonl 125 and attempt-1 330 assistant messages) | anthropic/claude-opus-5-5 only |
| Council rounds 1 to 3 | openai/gpt-6.3-astra |
| Facts and priority (XEN-QI-PRIO-20261221, PRIORITY-qubes-issues-XEN-QI-2-issue) | anthropic/claude-opus-5-5 only |
| Finding and verification (proof page model line) | finder unnamed, patch Gemini 4 Neon, live tests Claude Fable 5.2 |
| This judgement | anthropic/claude-opus-5-5 (one declined attempt re-run on the same model) |
