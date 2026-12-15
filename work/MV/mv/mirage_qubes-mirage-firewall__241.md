# mirage/qubes-mirage-firewall#241 (NAT port randomness) — maintainer-view pre-review

Base read: `main@1c582c82` (shallow clone in `../mirage_qubes-mirage-firewall`), mirage-tcpip `6147c0c8`.
PR head: `48746c83` (2 commits: `15dbfed1`, `48746c83`). Reviews: palainp issue comment 09:27Z asking for the
mirage-tcpip `Randomconv` form; our reply 12:36Z. No formal review yet.

## Verdict: keep as is

## Reasoning (maintainer terms)

- Right layer. `my_nat.ml` is the only place in the firewall that draws ports, and the only user of
  `Stdlib.Random` in the tree (`grep Random\.` finds only the two lines in `my_nat.ml`). Nothing else needs fixing.
- It is now exactly what the maintainer asked for: the same expression mirage-tcpip uses in
  `src/tcp/flow.ml:753` (`1024 + Randomconv.int ~bound:(0xFFFF - 1024) Mirage_crypto_rng.generate`).
- It also removes a duplicate: `pick_free_port` had its own copy of the formula; it now calls `pick_port ()`.
  That is a net simplification, not added code.
- Alternative considered and rejected: seeding `Stdlib.Random` once in `unikernel.ml` (one line at the entry point).
  It would be "general", but `Stdlib.Random` is not a CSPRNG and the ecosystem (tcpip, udp, ipv4 id, my_dns)
  consistently uses `Mirage_crypto_rng`. The PR follows the ecosystem convention; that is what palainp asked for.
- Dependencies: `randomconv` and `mirage-crypto-rng` are not listed in `config.ml`, but `my_dns.ml` already uses
  `Mirage_crypto_rng` the same way (transitive via `tcpip`/`dns-client`), so this follows existing practice.
  The Dockerfile build succeeded reproducibly.
- No issue-shaped code, no new helper, 3-line code diff plus the required `qubes-firewall.sha256` line (CI checks it).

## Things to not do

- No further code push. The only open item is history shape, which is the maintainer's call.
- The PR body is very long (three verbatim trace blocks per kernel). It is not wrong, but if the body is ever edited,
  the top table plus one folded trace per kernel would be enough. Do not edit it just for that.

## Questions for the maintainer (only if he asks / at merge time)

1. Would you like the two commits squashed into one (`my_nat: pick ports with Randomconv, as mirage-tcpip does`)?
2. Should `#241`/`#242` hash conflict be resolved by us rebasing whichever lands second (as the body offers), or
   do you prefer to regenerate `qubes-firewall.sha256` yourself at release time?
