# EXP-U15-01 verdict: downgraded (real, low; duplicate of a public report; patch reworked)

Claim by the audit lane: MEDIUM, security. `firewall_lockdown()` in whonix-firewall's `enable-firewall` deletes
`inet filter` non-atomically, leaks OUTPUT traffic (ip_forward=0) and FORWARD traffic (ip_forward=1), leaves a stale
`table ip6 nat`. Evidence there: an `ip netns` harness plus a read-only look at sys-whonix.

What holds
- The code is the same in the shipped R4.3.2 template (3:18.9-1), the stable repository (3:19.5-1) and upstream
  master 919cbd69 (= tag 19.6-1).
- Live on a real Qubes-Whonix 18 gateway with real Tor: per failed `systemctl restart whonix-firewall`, 57/50/60
  (3:18.9-1) and 59/95/62 (3:19.5-1) test packets of a uid 1000 gateway process reached the sys-net uplink, in a gap of
  109-150 ms and 129-508 ms. Baseline without a restart: 0.

What does not hold
- FORWARD leak: a real gateway has ip_forward=0 (IPv4 and IPv6). 0 workstation packets left in 9 failed restarts
  (3,085 to 4,872 workstation TCP SYNs arrived on the gateway's vif per trial; every probe packet in the captures has
  the gateway's source address). The audit lane's 1044 FORWARD packets came from a namespace with ip_forward=1.
- "Default (on reload failure)": the menu entry and `sudo whonix_firewall` do not go through the lockdown. They
  keep the old ruleset when the new one fails (0 nft transactions, 0 packets). Only the service restart locks down.
  At boot the lockdown runs before the network is configured (0 packets from the gateway, stock and patched).
- A default gateway sends no traffic that the gap would expose (reject counter 0 after 18 minutes of use).
- Stale `table ip6 nat`: cosmetic. With drop policies on all three inet filter hooks nothing passes.
- Security: under Whonix's own threat model a process on the gateway that wants to leak is already a compromise of
  the gateway. A Whonix developer said so in the forum thread and rated the report low.

Duplicate
- Whonix forum topic 23583 (17-18 Sep 2026, user viajred): the same report. Developer arraybolt3: the non-atomic
  lockdown is by design for boot; for a failed restart "applying atomically would be the better option"; open
  question whether a failed restart should lock down at all. Raw copy: `finding-01/duplicate/`. No fix upstream
  since. Nothing in our tracker; Whonix/whonix-firewall #21/#22 are ours and unrelated.

Patch
- The audit lane's patch (one transaction replacing the commands, plus ip6 nat handling) was replaced. The
  developer's stated constraints are speed and that the lockdown must not fail as a whole at boot. New patch: one
  `nft --file -` transaction first, the existing nine commands as fallback; +20 lines, nothing removed
  (`finding-01/patch/`, commit f6357bcd on branch u15-lockdown-transaction).
- With it: 0/0/0 packets, one nft transaction, same end state, recovery and Tor fine 3/3, boot with the broken
  config still locked down with 0 packets, function alone 30-72 ms instead of 131-147 ms, fallback runs when `nft`
  refuses `--file` (function level, network namespace).

Decision: bug:low. Path: judge queue as a new PR that links the forum report (user-reported, developer-acknowledged).
Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e4a2e2abd9d90267f664e0a43eb05e6a851203ee/proofs/Whonix__whonix-firewall__lockdown-transaction/README.md
