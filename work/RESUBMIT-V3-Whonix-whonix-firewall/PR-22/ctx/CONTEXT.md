Context for the plan round of Whonix/whonix-firewall#22.
- PR #22 is open, no comments or reviews. Head ce33b36f (diff in old-head-ce33b36f.diff) was written by an unrecorded session, so the code is rewritten.
- An earlier plan round (15 Dec, other lane) got these critic points, answered in this plan: narrow the ND accept to full mode (option D here, rejected with reasons), test must check order not presence (commit 3), update all three generated rulesets (commit 2), verify ND actually leaves in the live run.
- 15 Dec rule: tests in their own commits, never in the fix commit; each commit passes the suite on its own.
- CI: .github/workflows/local-firewall-tests.yml runs `sudo CI=true ./tests/test_firewall_dry_run.sh ./test-output`; it does not compare test-output/new/*.nft.
- nft_output.base and test_workstation_default.base are the current master code.
