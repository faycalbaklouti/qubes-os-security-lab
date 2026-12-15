# FACTS (D1) for the Whonix/whonix-firewall#23 text - for the prose step, not the body itself

Written from the final diff and the proof (rule D1.1). Placement per fact: V visible, F fold, P proof folder only, X drop.

## Title (changes)
- The commit subject is now `enable-firewall: apply the lockdown in one transaction` (54 characters; the old 68 were
  over the repository's 60). The PR title follows it: `enable-firewall: apply the lockdown in one transaction [bug:low]`.

## Symptom (V; sentence 1 without code names)
- When a restart of the Whonix firewall service fails on a running Whonix-Gateway (for example after a typo in a file
  under `/usr/local/etc/whonix_firewall.d/`), packets that processes on the gateway itself send leave unfiltered for a
  moment, before the lockdown's drop policies are in place.

## Who and when (V)
- A gateway whose firewall restart fails while the network is up: an admin restarting the service after a config change,
  or the restarter after sdwdate if the config broke in between. At boot no traffic flows yet.
- User report: viajred on the Whonix forum, https://forums.whonix.org/t/23583 (Sep 2026). arraybolt3 (post 4): with a
  working firewall loaded, "applying atomically would be the better option".

## Cause (V, one sentence)
- `firewall_lockdown()` runs nine `nft` commands, each its own transaction: the delete commands remove the loaded tables,
  and only the last three add the chains with policy drop.

## The change (V, behaviour terms)
- `on_failure()` first applies the nine statements as one `nft` transaction: `firewall_lockdown()` run with
  `nftables_cmd="echo"` prints them, and `nft --file -` loads them. The old ruleset stays until the drop policies
  replace it.
- If `nft` refuses the transaction, the nine commands run one by one as before (arraybolt3, post 2: the lockdown has to
  be applied as much as possible).
- `firewall_lockdown()` itself is unchanged; the diff is 4 added lines and 1 changed line in `on_failure()`.

## Why this design (V, one sentence; a maintainer would ask)
- One copy of the statements: the transaction comes from the existing function, through the same `${nftables_cmd}`
  hook the firewall scripts use to build their ruleset and load it with one `nft --file` call. (The previous head wrote
  the nine statements a second time in a heredoc.)

## Verification (V: one or two sentences and the one table; F: traces; P: logs)
- Live, Qubes OS 4.3.2, throwaway Whonix-Gateway 18 connected to Tor with a Whonix-Workstation 18 behind it; a `user`
  process on the gateway sends probes to 192.0.2.0/24; a typo makes each restart fail; captures in sys-firewall and on
  the sys-net uplink (P: logs/1-3, traces/):
  | run | failed restarts | nft transactions | time with no output filter | probe packets from the gateway on the uplink |
  |---|---|---|---|---|
  | stock 3:19.6-1 | 2 | 7, 7 | 450, 81 ms | 80, 37 |
  | this change | 3 | 1, 1, 1 | none | 0, 0, 0 |
  | stock again | 2 | 7, 7 | 93, 87 ms | 47, 39 |
- Regression (V, one clause): every restart after fixing the typo loaded the firewall and pages loaded over Tor from the
  gateway and from the workstation; workstation probes never left the gateway (all captured probes came from the
  gateway's address).
- Boot with the typo in place, with this change (F or P: logs/4-boot-with-typo.log): service failed, three drop
  chains, the capture from before the start saw 0 frames; the same capture after the fix saw 31 IP packets from the
  gateway.
- Function level (F or P: logs/function-arms.log), Debian 13 container, nftables 1.1.3, a gateway ruleset loaded first:
  master 7 transactions, this change 1, reverted 7, with an `nft` stand-in refusing `--file` 7 (fallback), nothing
  loaded first (boot) 1; the same three drop chains every time.
- Build: `dpkg-buildpackage -b` on Debian 13; the build of master has the same files as the official
  `whonix-firewall_19.6-1_all.deb` (trixie-developers); this build differs only in `enable-firewall` (P: build/).
- shellcheck: clean on the changed file (`nftables_cmd="echo"` is quoted because of SC2209).

## Limits (V: at most one; F/P the rest)
- V: the fallback ran only with the `nft` stand-in; a real `nft` accepts this transaction.
- P: Non-Qubes-Whonix, the host firewall and an IPv6-enabled gateway were not run; failed restarts took 8 to 336 s
  because another test system shared the host (the time goes to building and checking the new ruleset, before the
  lockdown).
- The open design question from the forum (keep the old ruleset on a failed restart instead of locking down) stays the
  developers' call, as in the current body.

## Kind and priority
- `[bug:low]`, unchanged: only traffic that starts on the gateway itself; it needs a failed restart; workstation traffic
  did not leave (IP forwarding is off on the gateway). No security claim.

## References and trailer
- Forum topic above. Earlier record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e4a2e2abd9d90267f664e0a43eb05e6a851203ee/proofs/Whonix__whonix-firewall__lockdown-transaction/README.md
- New proof: PROOF_URL (proof-for-publish/Whonix__whonix-firewall__23-revision).
- Models used (RESUBMIT-ATTRIB and this lane): finding by Gemini 4 Neon, verification by Claude Fable 5.2 and Claude
  Opus 5.5, patch by Claude Opus 5.5, review by the council critics of the last rounds (see the queue item), text by
  the prose step's model.
- `Written with AI assistance.` last.

## Not in the visible text
- The council, lab names, KSM, the old head's history, restart durations.
