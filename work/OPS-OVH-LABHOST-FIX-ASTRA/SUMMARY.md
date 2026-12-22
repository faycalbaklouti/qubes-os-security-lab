The sync tools can scrub the OVH host's addresses without an EC2 hostname. The firewall tool skips EC2 when the security group is missing, null or empty. Nothing was installed.

`own_pattern()` reads the name and assigned addresses in one SSH call. It checks the exact byte count of the remaining file and accepts only mode 400 or 600. A malformed token stops the run. Outside EC2, at least one assigned address must pass the existing identifying-address filter. EC2 still supplies its private address through the hostname. The new reply format requires the address line, even when blank.

Hetzner remains mandatory, so the target list cannot be empty. A configured EC2 group still requires a region. The tool confirms the new address on every target before revoking any old rule.

## Verification

The old parser rejected the live OVH hostname. With one synthetic local SSH entry, the new parser matched and scrubbed both assigned addresses over read-only SSH. No sync, push or live firewall changes ran.

All seven modules passed: 121 tests on the original files and 127 on the candidate. With the updated tests against the original tools, one address test failed and six firewall cases errored at import. All seven passed on the candidate. Both public scanners read all four files with zero hits. The diff passed forward and reverse application checks.

The staged scanner lacks the internal EC2 hostname rule. Both runs used the scanner, gate, mirror and firewall fixture from `ops/tools` at `ba843b5242c4`. The original `egress_fakes.py` was missing. Both used the offline substitute in the prior lane's `scratch/harness/` directory. Repeat the firewall tests with the workstation fixture before installation. Commands and output are in `test-output.txt`.

Review note: `test_ops_sync.py` keys its EC2 success cases only by hostname, so the populated cases overwrite the empty ones. I checked all three empty-line variants separately. They passed, as did the rejection checks for loopback-only input, short and oversized bodies, bad mode, blank input and invalid tokens. The writer should give those EC2 cases distinct keys.

## Internal record

I checked both transcripts. Replaying the recorded edits in memory reproduced all four files byte for byte. The per-step model list stays despite the style warning because this is the requested internal record, not a public issue.

Shape check: `f4aeee46fb4f0b68ed85de43500a8fbbbe458d5b`, no failures. The 41 changed production lines cover the SSH framing, host and address checks, optional EC2 selection and their documentation. The nine replaced test lines adapt the fixtures, imports and assertions to the additional address line and firewall configurations.

skills loaded: clear-human-communication, qubes-code-quality, qubes-description-quality, programming, debugging, bun, omo-relay, coding-agent-sessions 2026-12-22 11:54 UTC
skills loaded: git 2026-12-22 11:57 UTC

Models used: patch and substitute fixture by Claude Opus 5.5, tests by Claude Opus 5.5, analysis and review by GPT-6.3 Astra, verification and text by GPT-6.3 Astra.
Written with AI assistance: the models wrote and tested the patch without manual verification.
