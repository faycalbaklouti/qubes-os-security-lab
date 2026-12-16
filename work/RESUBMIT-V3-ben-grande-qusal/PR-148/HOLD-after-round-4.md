# ben-grande/qusal#148: held after council round 4

Status: not queued. Round 4 (shape, granted by the orchestrator) on the candidate tree `b7df35c0b9ac52dcf1e88d85515d15849ae26baa` said `shrink`, with one blocking point. GPT 6.3 Astra returned an empty answer, so Gemini 4 Neon reviewed. Round 4 is the last round council.py allows, so the new tree needs another grant.

## The open point, now fixed and not reviewed

The Endpoint checks in `qvm-wireguard` used `printf | grep -qx`, which tests each line on its own. A WireGuard qube that answers with several lines got through. I reproduced it under `dash` and `bash --posix`: `ip` = `198.51.100.7` + newline + `0.0.0.0/0` was accepted, and so was `port` = `51820` + newline + `x`, because both `test` calls failed with status 2. Accepted and fixed in the owner, as the critic asked. `chars` and both `grep` pipelines are gone. Shell `case` patterns now check the whole string, the idiom of `validate_ipv4` and `validate_ipv6` in `qvm-port-forward`, with a five-character port bound as in `qusal.ConnectTCP`. One error path is left, and it doesn't print the value. The commit trailers are now `For: https://github.com/ben-grande/qusal/issues/147` (ben's form; a non-blocking point). The whitespace point was rejected with the wireguard-tools source (round-4 RESPONSES.md).

| | branch | head | tree | vs `main` |
|---|---|---|---|---|
| round-4 candidate (shrink) | `fix/wireguard-endpoint-ssh-agent-audiovm-r4`, `qusal-pr148-r4-b7df35c0.bundle` | `186aad2329854225c9ca626c569bf3a9c319bd60` | `b7df35c0b9ac52dcf1e88d85515d15849ae26baa` | 4 files 30+/11- |
| new tree (not reviewed) | `fix/wireguard-endpoint-ssh-agent-audiovm-r5`, `qusal-pr148-r5-effefb88.bundle` | `bbd72b9c91e155eaef686cb5ef965d0f34079efc` | `effefb8824fdecc07512eacb74ab3761871b7edf` | 4 files 30+/13- |

Commits on the new tree: `8baf43dd` fix: validate WireGuard Endpoint in qvm-wireguard, `90bd9f55` fix: limit the no-DNS drop to client port 53, `bbd72b9c` fix: let audio qubes receive audiovm events. Only the first one changed code. Author and committer are faycalbaklouti, the commits are unsigned and carry no other trailers.

Checks on the new tree (PR-148/harness-output-r5.txt):
- The harness grew from 19 to 22 cases; the 3 new ones are a stubbed qube that answers with several lines. effefb88: 22 passed under mawk and gawk. b7df35c0: 3 failed (the new cases), 19 passed. main: 15 failed.
- On each commit: the repository's shell-lint (shellcheck with `enable=all`, 78 columns), unicode-lint, spell-lint, editorconfig-checker and reuse lint all pass, and gitlint passes on the range.
- style-check: `--kind shape` gives 0 FAIL and 1 WARN (35 changed non-test lines; the same three fixes as before, and the qvm-wireguard part is 29 lines because it parses, splits and checks one endpoint in two address forms). `--kind commit-msg` gives 0 FAIL and 0 WARN on all three commits.

## What a continuing lane needs to do

1. A shape round (`--kind shape`) on tree `effefb88` with `series-r5.patch`, `harness-output-r5.txt` and DECISION.md. council.py refuses round 5 for this item, so it needs a new item id or the orchestrator's decision.
2. On `ship`: run `harness/run-e2e.sh` on perf3bm with the arms in `harness/trees-r4/{main,head}` and the effefb88 tree with each commit reverted. `harness/trees-r5/effefb88` is the `new` arm; revA has to be rebuilt from r5, while revB and revC differ from r4 only in qvm-wireguard, which part A takes from revA. The script now prints `boot_id` and each arm's tree. Take the LOCK only if a package swap is needed (none is). Then prose_writer.py from FACTS.md (updated for effefb88), `final-r5.diff` and ex1-ex3.md, the prose round under `RESUBMIT-V3-ben-grande-qusal-PR-148-body`, the proof folder, and the `pr-revision` item with `pr_head_seen` `5d329b7a163b64f1c02011f53eee2f5e10adc0e8`.

The end-to-end run was not repeated in this session: the resume note runs it only after a `ship` verdict. Throwaway qubes created in this session: none. No reply is owed to ben.
