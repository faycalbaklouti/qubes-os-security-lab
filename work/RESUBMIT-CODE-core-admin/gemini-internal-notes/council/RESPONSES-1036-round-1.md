# Council RESPONSES: RESUBMIT-CODE-core-admin-1036, round 1 (shape)

Tree reviewed: `39ec465fc88a3ba39425fbffecf94f978697195c` (commit `a65a97bc186a4c1c73e7a699f2a1094789bd19c5`, byte-identical tree to live PR #1036 head `d3b9831115ef7250acb06b605d02b08b7bd5ad29`; only the `Co-authored-by` trailer was removed).

All three independent critics (`openai/gpt-6.3-astra`, `ai-gateway/gemini/gemini-4-neon`, `anthropic/claude-opus-5-5`) returned `BLOCKING: none` and `VERDICT: ship` (`RESULT: clean`).

## Responses to NON-BLOCKING points

- **ai-gateway/gemini/gemini-4-neon NB1 & anthropic/claude-opus-5-5 NB2 (`features={"qrexec": True}` and `plain_vm` running/power-state lines in `test_002_suspend_post_expire_firewall_rules`):** Accepted as deferred cleanup only if this test is ever revised. Not edited now because doing so would change `HEAD^{tree}`, invalidate this clean shape review (P2), and add churn without changing behaviour or failing any gate (the test is already 19 code lines, ratio 2.7).
- **ai-gateway/gemini/gemini-4-neon NB2 & openai/gpt-6.3-astra NB4 (line 244 comment / single-qube call-order assertion):** Accepted for clarity in `FACTS.md` (note that the unit test asserts call order on `expiring_vm` directly while the separate pre-resume loop establishes cross-qube order structurally); not editing the comment in the tree for the same P2 reason.
- **anthropic/claude-opus-5-5 NB1 (`mock.Mock()` vs `mock.Mock(expire=mock.Mock())` at `qubes/tests/api_internal.py:226`):** Noted; deferred if the test is ever touched again, for the same P2 reason (behaviour is exercised and fails on arm 1 / arm 3).
- **anthropic/claude-opus-5-5 NB3 & openai/gpt-6.3-astra NB5 (stale pre-suspend `call_later` handle survives until #999, halted local qubes' firewalls lazy-load on resume, QubesDB vs later nftables update):** Accepted and recorded explicitly in `PR-1036/FACTS.md` for the Opus prose step; no code change here (timer handle tracking belongs to #999).
- **openai/gpt-6.3-astra NB1-3 (keep separate loop, keep `any(rule.expire ...)` + `Firewall.save()`, keep fixture and test):** Concur; kept unchanged.
