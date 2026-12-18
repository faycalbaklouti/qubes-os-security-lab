# Facts: QubesOS/qubes-issues#11375 (in-place edit of our open issue)

Template: Bug report (Markdown template), the six headings exactly. Kind and priority stay `[bug:mid]`. No security-grounds paragraph (bug): no downstream IPv6 leak was shown.
New title (symptom, no code comparison): With IPv6 disabled, qubes load the firewall rules meant for IPv6 enabled [bug:mid]

## What the user sees
- With IPv6 off (the default: the `ipv6` feature not set), qubes still load the IPv6 rule set meant for IPv6 on: table `ip6 qubes` with a forward chain that accepts by default. The IPv6-disabled rule set, table `ip6 qbs-filter` with input and forward dropping by default, is never loaded.
- Who: every qube with IPv6 off, since `qubes-iptables.service` runs in every qube; the steps use the default `sys-firewall` as the example.

## Steps (run exactly as written on stock Qubes OS 4.3.2, 15 Dec 2026, `sys-firewall` as installed, a disposable of `default-dvm` based on `fedora-44-xfce` with `qubes-core-agent-networking` 4.3.48; log on the proof page)
In dom0 (the second command runs nft as root inside `sys-firewall`):
1. Check that IPv6 is off for `sys-firewall` and its net qube; no output and exit status 1 mean the feature is not set, which is the default:
   `qvm-features sys-firewall ipv6` and `qvm-features sys-net ipv6`
2. List the IPv6 tables and base chains in `sys-firewall`:
   `qvm-run -u root -p sys-firewall 'nft list ruleset ip6 | grep -E "^table|type filter hook (input|forward)"'`

## Expected / Actual (observations)
- Expected: a table `ip6 qbs-filter` whose input and forward chains have `policy drop` (the rule set in `qubes-ipv6-disabled.nft`, which the script means to load when IPv6 is off).
- Actual (`qubes-core-agent-networking` 4.3.48 in `sys-firewall`); step 1 prints nothing and exits 1 for both qubes; step 2 prints every table, and there is no `qbs-filter`:
  ```
  table ip6 qubes {
  		type filter hook input priority filter; policy drop;
  		type filter hook forward priority filter; policy accept;
  table ip6 qubes-firewall {
  		type filter hook forward priority filter; policy drop;
  ```

## Cause (one permalink)
- `qubes-iptables` loads the disabled rule set only when the protocol name is `ip6tables`, but it is called with `ipv6`: https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/network/qubes-iptables#L38-L59 (L38 checks for `ip6tables`; L59 calls `start ipv4 && start ipv6`). The #710 proof says these files are the same in `main` and 4.3.48. The names changed when the script moved from iptables to nftables.

## Effect seen in a live test (one or two sentences, with its limits)
- In the live test of the fix (R4.3.2), a net qube with IPv6 off acquired a global IPv6 address and a default route from router advertisements sent by its upstream qube. With the fix it kept only its link-local address and had no IPv6 route. The test did not show an IPv6 leak from downstream qubes: `ip6 qubes-firewall` still drops forwarded IPv6.
- Enabling IPv6 on a running qube was not tested.

## Fix
- Our open PR QubesOS/qubes-core-agent-linux#710 loads the IPv6-disabled rule set when IPv6 is off. It carries the explanation (including why it also keeps the `custom-input`/`custom-forward` chains).

## Releases
- R4.3 (`qubes-core-agent-networking` 4.3.48); same code on `main` (573c5c05).

## Proof
- Steps run: PROOF_URL (folder proofs/QubesOS__qubes-issues__11375-steps, published by the judge).
- Live test of #710 (router advertisements, stock and fixed): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/127a77bc616c44d83c73d38261f23b9028e1f06e/proofs/QubesOS__qubes-core-agent-linux__710/README.md

## Notes for the writer
- Our PR is open, so the issue stays short and points to it.
- Release line: R4.3 (`qubes-core-agent-networking` 4.3.48)
- One plain fold under Additional information with two parts, verbatim:
  (a) the stock steps run (from the steps folder's run.log):
  ```
  $ qvm-features sys-firewall ipv6
  [exit status 1]
  $ qvm-features sys-net ipv6
  [exit status 1]
  $ qvm-run -u root -p sys-firewall 'nft list ruleset ip6 | grep -E "^table|type filter hook (input|forward)"'
  table ip6 qubes {
  		type filter hook input priority filter; policy drop;
  		type filter hook forward priority filter; policy accept;
  table ip6 qubes-firewall {
  		type filter hook forward priority filter; policy drop;
  ```
  (b) the stock net qube in the #710 live test, after the router advertisements (lines 37 and 40 of logs/before-stock.txt in the #710 proof folder):
  ```
      inet6 2001:db8:f5:0:216:3eff:fe5e:6c00/64 scope global dynamic mngtmpaddr proto kernel_ra
  default via fe80::fcff:ffff:feff:ffff dev eth0 proto ra metric 1024 expires 1791sec hoplimit 64 pref medium
  ```
  Then the full logs: PROOF_URL (steps) and the #710 proof link.
- Under Actual, the visible lines can be the table lines; keep the fold too.
- No mentions, no lab or host names.
- Last line, exactly: Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
