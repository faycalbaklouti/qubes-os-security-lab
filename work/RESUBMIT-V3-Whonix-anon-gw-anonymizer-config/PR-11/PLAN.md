# PLAN: Whonix/anon-gw-anonymizer-config#11 (code and text)

## Problem (two sentences)

Our open PR #11 adds `apparmor-profiles: ['*']` to Whonix's default onion-grater profile and calls it hardening. In onion-grater that key is read only for loopback clients, and the default non-Qubes configuration and the tested Qubes-Whonix installation listen on the gateway interface, so the change has no effect for Whonix-Workstation; for loopback clients the wildcard broadens the match (neither build accepted a loopback command in the live test).

## Facts the options rest on

- Matcher: `FilteredControlPortProxyHandler.handle()` uses `apparmor-profiles` + `users` for loopback clients, `hosts` for others; missing key = no match (`match_and_parse_filter()`, onion-grater `347c8f0`). Scratch check: loopback matches on head only, remote matches on both.
- Listener: `--listen-interface eth1` (`whonix-gw-network-conf` `30_cpfpy.conf`); Qubes-Whonix run shows `listening on 10.137.0.25:9051`.
- Upstream history: `ed4af1f` renamed `exe-paths` -> `apparmor-profiles` in the example profiles as part of a larger change that Patrick Schleizer reverted the same day (`196c69c`, 12 files). All profiles upstream still say `exe-paths`.
- No comments or reviews on #11 or #10. Non-security, code-analysis finding, `[bug:low]`. Original code by Gemini 4 Carbon.

## Options

A. Keep the effect, rewrite the 3 lines in this lane, new title (not "Harden") and body via prose_writer, `pr-revision`. Trade-off: brings the PR to the format standard but still asks the maintainer to review a change with no effect in shipped setups that goes against his 2022 revert; C0.2/C0.4 say it shouldn't be sent.

B. Rewrite as a rename (`exe-paths` -> `apparmor-profiles`, 1 line, nothing else). Smaller and closer to nyxnor's 2022 change, but it is exactly what the maintainer reverted, it makes this file the only profile that differs from upstream's examples, and it has the same loosening effect for loopback clients.

C. Withdraw: queue no revision; record the reason; put the finding (`exe-paths` is read by nothing) in a tracker note, whose owner would be onion-grater, not this repository; recommend the orchestrator close #11 and #10 with one short comment, and drop the queued #10 issue-edit.

## Maintainers' preference (evidence)

- Context, not a stated preference: `196c69c` (24 Oct 2022) reverted the larger change that included the rename; `exe-paths` remains what every upstream profile uses.
- marmarek, qubes-devel msg06013: prioritise user-reported problems over code-analysis findings. ben, msg06014 / 12 Dec chat: "Less PRs, but more quality".

## Choice

C. Neither A nor B answers a demonstrated user problem (C0.2, C0.4), and both broaden loopback matching (C3.3). A shape review on the current head tree (removal-only) checks whether anything in the diff should survive.

After round 1 (GPT 6.3 Astra, same choice C): wording corrected as in round-1/RESPONSES.md. Choice: C, withdraw.
