# SUMMARY: POSTJUDGE-20261221-1120-1

| Item | Decision | Reason | Style check |
|---|---|---|---|
| XEN-QI-5-03-issue | hold | The body claims live results (the shipped 4.19.6-7 hypervisor crashed, and the rebuild with the count check returned `-EDOM`) but has no observed-trace fold (D3.7, AGENTS.md 6a). This is the same gap that held XEN-QI-4-issue and XEN-QI-5-05-issue. The verdict quotes the five decisive lines from `shipped-build.log` and `test-build-all-seven.log` at tracker 583df300 for the one-fold fix that was granted for 5-05. The anonymous qubes-issues search was rate-limited and needs a rerun by the next judge. | `--kind issue`: 0 failures, 2 warnings (W11 on the five proof file names; S6 on the one-sentence disclosure), saved in style-check.out |

Verdict: R/JUDGE-QUEUE/verdicts/XEN-QI-5-03-issue.json (body sha256 d1175ae5...37c4).

Every other check passes. There is no duplicate: qubes-issues#11436 and #11437 are different stub-domain bugs and have no comments. `bug:low` agrees with the priority judge, and maintainers labelled #11436 `P: minor`. The council's three rounds are clean, with byte checks done. Every fact matches the proof page and xen.git: `allocate_pirq` starts at line 2924 of 4d908c5ec8 and is still unfixed at today's staging 28bd01f. The disclosure line matches the models.

Fix path (orchestrator, then lane XEN-QI-W-5-03 on a Claude writer): grant the 5-05 style one-fold change in R/XEN-QI-W-5-03/ORCHESTRATOR-DECISIONS.md, then run one council round on the changed body (XEN-QI-5-03-issue-body) and requeue. Optional for that lane: name the related qubes-issues#11436 under Additional information (D3.7 "related issues"), only if the orchestrator includes it in the grant.

## Steps and models (from the transcripts)

| Step | Model |
|---|---|
| This judgement (all checks, the verdict, this summary) | anthropic/claude-opus-5-5, all assistant messages in /srv/lanes/POSTJUDGE-20261221-1120-1/out.jsonl on aws2. The first attempt was declined and rerun on the same model, with no side effects found. |
| Writer lane XEN-QI-W-5-03 (text, plan, responses) | anthropic/claude-opus-5-5, 537 of 537 assistant messages in /srv/lanes/XEN-QI-W-5-03/out.jsonl on aws2 |
| Council rounds 1 to 3 | openai/gpt-6.3-astra (council record) |
| Finding and source-build runs | Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5 and Claude Fable 5.2, according to the proof page |
| Shipped-hypervisor runs | Claude Opus 5.5, according to the proof page |

No mail items. Nothing was posted, edited or claimed. The depth-30 xen.git staging fetch used for the source check was removed after use.
