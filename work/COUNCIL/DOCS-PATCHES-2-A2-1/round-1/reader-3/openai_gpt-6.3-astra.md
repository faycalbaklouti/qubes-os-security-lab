1. This is an index of ten patches from an audit of the Mirage firewall and Qubes community packages. It describes the bugs, how the patches were tested and which fixes went upstream. None met the Qubes security bulletin criteria.

2. Users of the optional Mirage firewall can have DNS-only rules that allow traffic to any address and port, and client qubes can reach each other. Split-git trusts unverified tags and accepts revoked or expired keys. Tunnel users can lose VPN connectivity because the firewall hooks target obsolete chains. The remaining packages have startup, display, configuration, scripting and build problems.

3. The patches address the ten groups of bugs listed in the table. The actual implementation is mostly not stated. The audit withdrew its own Mirage PR in favour of two upstream PRs.

4. Not stated, beyond identifying some underlying causes and preferring the upstream Mirage fixes.

5. Does #244 address traffic between clients? Which fixes does the downloadable Mirage patch contain relative to #243 and #244? I'd also check whether the patches still apply to current upstream versions, whether the tunnel failure affects both 4.2 and 4.3, and where to find the individual before-and-after test logs.

6. I would have skimmed or skipped:

   - “The other seven are smaller contrib fixes.”
   - “Advisory 57 tracks these and related Mirage issues.”
   - “Two model families passed all 10 patches in the final review (`10/10 PASS`).”
   - “Both are recorded in the [coverage ledger](../../../../verification/verified-patches/expansion/coverage-ledgers/e3-contrib-mirage-coverage.md).”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no collapsed “Testing and verification” section. “How they were tested” is already visible. I'd follow the Mirage proof link to check which firewall behaviours the live tests covered, especially whether they verified isolation between clients.
