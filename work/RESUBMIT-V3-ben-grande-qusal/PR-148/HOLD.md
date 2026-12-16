# ben-grande/qusal#148: held after council round 3

Status: rewrite done and proven end to end, not queued. Round 3 (shape, GPT 6.3 Astra) on tree `830a88df8325c0607eeb0c0e81eb5e76a6652c2d` said `shrink` with one blocking point. The council allows at most three rounds, so this lane stops here and does not run a fourth.

## The open point

`qvm-wireguard` printed the rejected Endpoint value, which comes from the WireGuard qube, to dom0's stderr (`Invalid Endpoint (IP:Port): ${endpoint}`). Accepted. The removal is prepared as a candidate, not reviewed:

| | branch | head | tree |
|---|---|---|---|
| shape-reviewed (round 3, shrink) | `fix/wireguard-endpoint-ssh-agent-audiovm` | `5e221ad59fae24ba2bf4b4fa90640a115d7f8bca` | `830a88df8325c0607eeb0c0e81eb5e76a6652c2d` |
| candidate (round-3 point applied) | `fix/wireguard-endpoint-ssh-agent-audiovm-r4` in `qusal-pr148-r4-b7df35c0.bundle` | `186aad2329854225c9ca626c569bf3a9c319bd60` | `b7df35c0b9ac52dcf1e88d85515d15849ae26baa` |

The two trees differ in one line (`printf '%s\n' "Invalid Endpoint (IP:Port)" >&2`). The candidate passes shellcheck, the repository's shell-lint, gitlint and editorconfig-checker, and the 19-case harness under mawk and gawk.

## What a continuing lane needs to do

1. A shape round (`--kind shape`) on tree `b7df35c0` (council round 4, the last one council.py allows). This exceeds the three-round limit, so the orchestrator has to allow it first.
2. prose_writer.py from FACTS.md, final.diff and ex1-ex3.md (ben's #116, #115 and #118), then the prose round. council.py refuses round 5, so this needs a fresh item id or the orchestrator's decision.
3. Publish the proof folder (harness/: run-e2e.sh, run-harness.sh, test_qvm_wireguard.py, e2e.log, harness-output.txt) and queue a `pr-revision` with the candidate bundle, pr_head_seen `5d329b7a163b64f1c02011f53eee2f5e10adc0e8`, and the models from models.json. The end-to-end run (e2e.log, tree 830a88df) still holds for b7df35c0: only the error text changes. In part C, read the numbers as differences between blocks: the counter reset failed in that run, and run-e2e.sh is now fixed to print the differences.

No reply is owed to ben: all three of his 11 Dec threads were answered on 12 Dec.
