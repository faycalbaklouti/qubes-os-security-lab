# PR 704: internal verification, 2026-12-15

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-maintainer-review, qubes-submission-council, qubes-core-agent-linux repository guide, programming, git, bun, omo-relay, coding-agent-sessions by 2026-12-15T14:36:27Z

Claude Opus 5.5 wrote the patch, tests, commit message and first plan.
The session's tool records and family.note identify the writer. The
two plan critiques that returned were both from openai/gpt-6.3-astra.
The recovery, diagnostic and internal dispositions are by
openai/gpt-6.3-astra. This is not a second independent critique.

Lane boot ID: f5499e3c-8777-430a-b19c-e05bdad32330
Build boot ID: e8ad5338-df7d-4ce8-b79d-67546ebeb636
Lab storage boot ID: 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725

## Candidate only

- Base 573c5c057134b6966c2d507e671d7f55dfbd5e1b.
- PR snapshot 4278ce10f8385b15ed429fef86cfb6e65000a47e.
- Local branch fix/firewall-conntrack-tightening, c3d9c2da7670e000600854422ef1bdb139fdbbc0.
- Candidate tree 6e184d130c452f4b0e7f7853ac37223457ade865. No shape verdict.
- `git diff --check main HEAD` passed. The candidate is in the original
  lane's work/qubes-core-agent-linux and scratch/rcal704.bundle. This
  multi-ref bundle contains controls and is not a submission bundle.
- Fedora 44 container CI: `ci-logs/` contains the original job summaries.
  Both negative controls have the same tree, not two independent tests.
  The portless assertion fails on both. The other assertion failure and
  the two unpacking errors reflect the fixture changes.
- `rpm-pr704.log` and `rpm-ctl.log` are builds of the 4.3.48 backport
  and its revert. The revert tree matches v4.3.48. The old PR's live
  proof is not proof of this revision.

## Range diagnostic

The separate scratch/range-observation.py diagnostic loads the repository
test worker and mocks only the listing for this check. The worker parses
each synthetic TCP entry and checks it against the candidate test's rules.
The source archives contained `qubesagent` and `test-packages` at each
ref. No changes to the branch or live firewall. KSM was not measured;
these are functional Python checks, not timing or memory measurements.

```
573c5c057134b6966c2d507e671d7f55dfbd5e1b
18080 fields 3 blocked False
443 fields 3 blocked False
30000 fields 3 blocked False
c3d9c2da7670e000600854422ef1bdb139fdbbc0
18080 fields 4 blocked True
443 fields 4 blocked True
30000 fields 4 blocked False
1a668195541e2ceec4e17ea92265a2afe0c3c54a
18080 fields 3 blocked False
443 fields 3 blocked False
30000 fields 3 blocked False
```

The diagnostic establishes that the two decisions differ. It does not
turn the committed control errors into assertion failures. See
COUNCIL/RCAL-704/round-2/RESPONSES.md for the required test change.
No live run was started for this revision. No lane qubes need cleanup.
