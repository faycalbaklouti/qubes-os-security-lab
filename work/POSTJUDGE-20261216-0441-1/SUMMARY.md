# POSTJUDGE-20261216-0441-1: summary

skills loaded: qubes-description-quality, qubes-submission-council (with the queue README's step-3 rules; qubes-code-quality and qubes-maintainer-review not needed: no code, no QubesOS target) 2026-12-16T04:52:32Z

All six items are `issue-edit` rewrites of our own `[bug:*]` issues. Each one is held for the same single reason: the linked proof page lists no model for each step of the issue text, either at the linked commit or at tracker HEAD 838a92ae. The 15 Dec rule ("One sentence + proof page") needs that list before the one-sentence disclosure can stand alone. The fix is mechanical. models_step.py should add the "Models used for each step of <target>" section from each item's `models` record, and the body's proof link should then be repointed to that commit, as was done for unman/shaker#37 (c0e3bac0). After that, re-judge with a live read of each thread. Other judges in this batch held RESUBMIT-V3-ISSUES-other-2 items for the same reason.

| item | decision | reason | style-check (--kind issue, exact bytes) |
|---|---|---|---|
| mirage/mirage-net-xen#128 | hold | proof page has no per-step model list (check 11); all other checks pass | 0 FAIL; WARN: lead: the first sentence names code: 'In a test harness, a misbehaving netfront made the `Netif` backend hol'; W11 identifier_density: [high] line 3: "But `ack_requests` only checks `req_prod - req_cons`, not `req_prod...; W11 identifier_density: [high] line 5: "From the backend, a TX response with status 2 ends `listen`, and `N...; S6 long_sentence: [high] line 34: "Written with AI assistance: AI models found these by code reading, ..." ->  |
| reynir/qubes-mirage-ssh-agent#19 | hold | proof page has no per-step model list (check 11); all other checks pass | 0 FAIL; WARN: lead: the first sentence names code: 'On Qubes OS 4.1+, `ssh-add` in a client qube reports `communication wi'; W11 identifier_density: [high] line 1: "On Qubes OS 4.1+, `ssh-add` in a client qube reports `communication...; W11 identifier_density: [high] line 5: "A short qrexec command such as `user:id` makes `String.sub` raise `...; W11 identifier_density: [high] line 7: "On bare-metal Qubes OS 4.3.2 with master `d25eb2a`, `ssh-add` faile...; S6 long_sentence: [high] line 26: "Written with AI assistance: AI models found the bugs by code readin..." ->  |
| robur-coop/qubes-miragevpn#24 | hold | proof page has no per-step model list (check 11); all other checks pass | 0 FAIL; WARN: W12 possessive: [high] line 5: "Fragments leave the server qube's `tun0` but never reach the client..." -> kee; S6 long_sentence: [high] line 20: "Written with AI assistance: AI models found the bug by code reading..." ->  |
| rust-vmm/rust-vmm#221 | hold | proof page has no per-step model list (check 11); all other checks pass | 0 FAIL; WARN: title: issue titles carry no component prefix; maintainers set the C: label; lead: the first sentence names code: 'With `MmapXenFlags::GRANT | NO_ADVANCE_MAP`, grant pages are mapped on'; W11 identifier_density: [high] line 5: "`VolatileArrayRef` maps `nelem` bytes instead of `nelem * size_of::...; W11 identifier_density: [high] line 6: "`get_host_address` returns `Ok(placeholder + offset)` instead of `E...; S6 long_sentence: [high] line 43: "Written with AI assistance: AI models found these bugs by code read..." ->  |
| mirage/shared-memory-ring#45 | hold | proof page has no per-step model list (check 11); all other checks pass | 0 FAIL; WARN: W11 identifier_density: [high] line 3: "`Ring.Rpc.Back.ack_requests` and `Ring.Rpc.Front.ack_responses` loo...; S6 dash_semicolon: [high] line 7: ";" -> end the sentence at the semicolon; S6 long_sentence: [high] line 31: "Written with AI assistance: AI models found this by code reading, r..." ->  |
| Whonix/Whonix-Installer#4 | hold | proof page has no per-step model list (check 11); all other checks pass | 0 FAIL; WARN: none |

Every check besides 11 passed (details in each verdict). Duplicates: no other open item targets these issues. Maintainers: reynir's two quoted list items on #19 and palainp's quoted sentence on #45 are kept word for word. Council: all six have PLAN.md with options and the maintainers' preference, every round answered, and a clean last round. The bodies equal the last cut, except for documented restorations: quoted text on #19 and #45, and "for discussion" on #128. Claims: key numbers were spot-checked in the linked proof folders and all were found. Priority: I agree with `bug:mid` for the five other-3 items and `bug:low` for Whonix-Installer#4. That matches SEC-KIND-XFAM: same-user, UAC-off planting is not a demonstrated boundary break.

WARN answers (the lanes' answers, which I accept): the S6 long-sentence warning on each disclosure line is the required single sentence. W11 identifier density and "lead names code" (#128, #19, #221) name the module, command or flags that define who is affected. The S6 semicolon on #45 is palainp's quoted sentence and can't be changed. The W12 possessives on #24 sit on qubes, not identifiers. The title prefix "vm-memory:" on #221 follows the rust-vmm monorepo convention.

Live API: not read. Every item is held on check 11, so I saved the shared anonymous quota. The verdicts record the snapshot state (taken 2026-12-16T04:07:35Z). The re-judge must read each thread live.

Follow-ups for the orchestrator (tracker, not blocking): proofs/mirage__shared-memory-ring__46/README.md still ends "The unit tests cover that arithmetic." (retracted on #45 on 15 Dec). The stock column of proofs/mirage__mirage-net-xen__ring-and-ndpv6/README.md lists T5/T6 results from a run that stopped in T4.

## Model record (from transcripts)

| step | model |
|---|---|
| finding | #128, #24, Whonix#4: Gemini 4 Carbon; #19, #45, #221: unknown (attribution.json) |
| verification (earlier) | as in each item's models record; #128 Gemini 4 Neon + Claude Opus 5.5; #45 Claude Fable 5.2 + Gemini 4 Carbon, wrap test Claude Opus 5.5; #19, #221, Whonix#4 Claude Opus 5.5; #24 Gemini 4 Carbon |
| text draft | Claude Fable 5.1 (writer.log model=claude-fable-5-1, all six) |
| lane edits, plans, fact sheets | Claude Opus 5.5 (aws2 out.jsonl of RESUBMIT-V3-ISSUES-other-3: 425 assistant messages; other-5: 345; all anthropic/claude-opus-5-5, no fallback) |
| council critique (all rounds) | GPT 6.3 Astra |
| this judgement | Claude Opus 5.5 (anthropic/claude-opus-5-5), no fallback |

Style-check outputs: stylecheck/<id>.txt in this lane dir. No mail items; nothing posted, no claims created.
