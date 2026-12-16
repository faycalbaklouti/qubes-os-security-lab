1. A DNS rule that specifies a protocol lets a client qube send arbitrary traffic over that protocol. PR #243 fixes that bypass. The issue also raises a separate question about whether the firewall should allow traffic between client qubes by default.

2. Users who explicitly combine `specialtarget=dns` with `proto=udp` or `proto=tcp` can have their firewall policy bypassed by a compromised client qube. The default rules are unaffected. Separately, client qubes behind the same Mirage firewall can communicate under the default `accept` rule, according to the report. That behavior wasn't tested.

3. PR #243 requires both the special target and the protocol to match before checking the destination. The proposed change to traffic between client qubes is left for a separate PR.

4. The current matcher ignores `specialtarget` when `proto` is present. Requiring both to match preserves the DNS restriction while respecting the requested protocol.

5. I'd check that the tests cover both protocols, reject traffic to a non-Qubes DNS address even on port 53, and still allow legitimate DNS queries. I'd also check that rules specifying only one of the two fields retain their existing behavior. I'd discuss the policy for traffic between client qubes separately.

6. I would have skimmed or skipped these sentences:

   > My Python probe sent UDP to the same address and port.

   > The Linux sys-firewall behaves differently.

   > Written with AI assistance: AI models found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text, without a manual re-run.

7. There is no “Testing and verification” section in the rendered text. I'd open “Decisive lines” to check that the captures show the bypass before the fix and that the tests distinguish blocked traffic from successful legitimate DNS queries afterward.
