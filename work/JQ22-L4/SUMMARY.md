# JQ22-L4: clarity edits for the L4 NetVM/firewall PRs (12 Dec)

11 PR bodies edited in place (one PATCH each, live body + head re-read and compared before each PATCH, body_html
checked after: folds balanced, table rendered, AI line last). No comments posted except the single closing
comment on core-agent-linux#706, which is now closed (bare-metal KSM-off gain ~1% send / 17% receive vs the
claimed 2.0-2.6x, 129 vs 33 grant pages per connection; proof 0b76d74). No linked issue existed for #706.
Originals: orig/*.body.md; new bodies: out/*.md; per-PR judgements: judgements/. Trace qube names scrubbed
e2e-l4-* -> test-*, RPM release l4prN -> prN (noted in each body).
