# ENTRY-XEN-F02-WRITER-20261217, round 1 (plan): responses

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5). Critic: GPT 6.3 Astra (blocking, 3 blocking points, 9 non-blocking).

## Blocking

1. D1, "there will be no upstream fix". Accepted. The cover letters show that Xen intended per-domain death notifications for guests; they don't show that Xen weighed notifications about unrelated domains and decided not to restrict them, and the security-team discussion they mention is about the stale-permission corner case. qubes-vmm-xen#229 shows how Qubes takes upstream fixes, not who owns this decision. PLAN.md D1 now reads "Xen intended per-domain notifications; whether it will restrict notifications about unrelated domains remains open". Submission waits for an explicit routing decision by the orchestrator (option C for submission); the B text is drafted, and A, if chosen, gets its own mail round.
2. D2, "`@releaseDomain/9` at shutdown and at destruction". Accepted in part. The context excerpt showed one line per domid, but the linked log has two: `@releaseDomain/9|tok_exact_9|` twice at 21:37:43Z, and `@releaseDomain/10|tok_exact_10|` at 21:38:17Z and 21:38:18Z. The text will say "twice" only if the run it quotes (ENTRY-XEN-20261217-ver2, per the orchestrator's 22:02Z decision) shows both lines, and its fold will quote both. Shutdown and destruction stay the source's explanation (domain.c 713-714 and 685), written as the cause, not as an observation.
3. D2, "every domain gets its watch events" and "R4.3 not affected". Accepted. The text says a qube can subscribe to these events, and that the watcher received no event on R4.3.2 with Xen 4.19.6-9; the source fact that Xen 4.19.6 creates `@releaseDomain` for dom0 only stays as the reason, linked.

## Non-blocking

1. Title: the first option, symptom first, release last, `[sec:low]` suffix. Accepted.
2. Template: "Bug report (Markdown template)" with the six headings, per the recorded `sec:low` decision. Accepted.
3. Summary wording: accepted, close to the critic's sentence, with the tested development build named and the default user's access left unclaimed.
4. Cover-letter quote and QSB-063: accepted. Both move to Additional information; the summary keeps the effect and the one question. QSB-063 is cited with its own words that the lifecycle information is "non-sensitive", so the precedent isn't overstated and doesn't read as having decided R4.4's policy.
5. Reproduction: accepted. The steps name the starting configuration, say which commands run in dom0 and which in the watching qube, link the watcher script file itself (PROOF_BASE/<path>), and Expected is the R4.3.2 comparison.
6. Cause and mitigation: accepted. One source permalink for the permission change plus the upstream rationale link; the second reference stays on the proof page. The run-time `n0` change is described as an experiment, with the HVM and stubdomain limitation. The trade-off goes in one clause: Xen added the events for the stale-permission case, which needs a reused domid, and Qubes patch 1011 never reuses domids. The implementation decision is left to maintainers.
7. Evidence placement: accepted. One bold Testing and verification fold (environment, run-time experiment, regression result, limits, proof link) and one plain fold with the decisive lines of both systems.
8. Disclosure and mention: accepted, and checked. The issue cites upstream `tools/xenstored` (last 20 commits to core.c and domain.c on QubesOS/xen dev-qubes: 18 Juergen Gross, 1 Jason Andryuk, 1 Roger Pau Monne) and qubes-vmm-xen packaging (last 20 commits to xen.spec.in: 20 Marek Marczykowski-Górecki). It isn't about disposables or deferred templates, so no @ben-grande mention (D3.10).
9. Omissions: accepted. Harness details, sanitizer output, the log-marker note and the documentation wording stay on the proof page; speculative uses, the default-user claim and the routing deliberation stay out.

## Choice

B for drafting, C for submission until the orchestrator revises the route (the critic's choice, which this lane shares). Diff stat: no code; PLAN.md updated in its D1 wording and Choice section.
