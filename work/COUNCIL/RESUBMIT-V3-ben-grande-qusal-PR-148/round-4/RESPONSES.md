# Round 4 (shape, tree b7df35c0b9ac52dcf1e88d85515d15849ae26baa) responses, author Claude Opus 5.5

Critic: Gemini 4 Neon (ai-gateway). GPT 6.3 Astra returned an empty answer after 10 s, so council.py used the next critic. Verdict `shrink`, 1 blocking point.

Shortstat against `main`: tree b7df35c0 30+/11- (4 files); new tree `effefb8824fdecc07512eacb74ab3761871b7edf` 30+/13- (4 files). Relative to b7df35c0, qvm-wireguard has 8+/10-. The two extra deletions against `main` are main's `if test -z ...` line and its "not found" message line. Both now carry the one error path that also covers invalid values, and that removes the second `if` block.

## BLOCKING

1. `qvm-wireguard` lines 60-61 and 69-71 (`chars` and the two `printf | grep -qx` checks): `grep` matches each line on its own, so a reply of several lines from the WireGuard qube gets through. **Accepted, reproduced, fixed in the owner.** The repro ran the candidate's split-and-check code under `dash` and `bash --posix`. It accepted `ip` = `198.51.100.7` + newline + `0.0.0.0/0` (port 51820) and `port` = `51820` + newline + `x`; for the port, both `test` calls failed with status 2, which `if` treated as false. The fix drops `chars` and both `grep` pipelines. Each branch of the address `case` clears `ip` when it holds a character outside its class (`*[!0-9a-f:]*` inside brackets, `*[!0-9a-z.-]*` otherwise). A `case` on the port clears it when it isn't 1-5 digits (`*[!0-9]*|??????*`). This is the `case` idiom of `validate_ipv4` and `validate_ipv6` in `salt/dom0/files/bin/qvm-port-forward`, and the five-character bound of `qusal.ConnectTCP`. The empty `*) ;;` branches are there because the repository's `.shellcheckrc` sets `enable=all` (SC2249), as in `qvm-port-forward`. One error path is left: `Endpoint (IP:Port) not found or invalid: <config path>`. It doesn't print the rejected value, so the round-3 point still holds. Evidence: the harness now has three cases where the stubbed `qvm-run` answers with several lines. They fail on b7df35c0 (3 failed, 19 passed, under mawk and gawk) and pass on the new tree (22 passed under both). See PR-148/harness-output-r5.txt.

## NON-BLOCKING

- Whitespace inside the Endpoint value is removed, not only at the ends. **Rejected.** wireguard-tools reads the config the same way: `config_read_line()` in https://github.com/WireGuard/wireguard-tools/blob/master/src/config.c cuts the line at `#` and drops every whitespace character before `process_line()` parses it, so `wg-quick` sees the same value that `qvm-wireguard` firewalls. Stripping only the ends would let the firewall rule differ from the endpoint WireGuard actually uses. The harness's `vpn.example.com:51820 junk` case is still rejected, because the joined port `51820junk` isn't digits.
- Commit trailers: ben's commits use `For:` or `Fixes:` with the full issue URL, never a bare `Related to #147`. **Accepted.** `git log main --author='Ben Grande'` has 70 `Fixes: https://github.com/ben-grande/qusal/issues/N` and 25 `For: https://github.com/ben-grande/qusal/issues/N` trailers. All three commits now end with `For: https://github.com/ben-grande/qusal/issues/147`, since the SshAgent part of #147 isn't in this PR. Messages only, no tree change.

## Points 1-5 of the answer (no action)

- 5, behaviour beyond the bug (lowercasing, the colon-less `51820` now refused, the new error text, no-DNS traffic no longer dropped): these are the reported fixes, or parts the earlier rounds already accepted (rounds 2 and 3), and DECISION.md and FACTS.md name each one. No change.
- 4, the harness rows that overlap: the harness isn't part of the repository diff. No change.

## State

This was round 4, the last round council.py allows. The new tree `effefb88` hasn't had a shape review, so the item stays held and isn't queued; PR-148/HOLD.md has the new tree for the orchestrator.
