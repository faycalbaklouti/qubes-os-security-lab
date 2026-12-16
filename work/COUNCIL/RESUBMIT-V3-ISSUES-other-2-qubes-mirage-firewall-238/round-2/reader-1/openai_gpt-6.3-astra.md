1. A qube restricted to DNS can send arbitrary traffic over the protocol specified in its DNS rule. PR #243 fixes that bypass. The report also raises a separate question about traffic between qubes sharing a Mirage firewall.

2. Users who explicitly combine `specialtarget=dns` with `proto=udp` or `proto=tcp` can have their firewall policy bypassed by a compromised client qube. The default rules are unaffected. Separately, the default `accept` rule permits traffic between client qubes behind the same firewall.

3. PR #243 requires both the special target and protocol to match before checking the destination. It leaves the policy for traffic between client qubes to a separate PR.

4. The current protocol check ignores `specialtarget` when `proto=` is present. Checking both fixes that omission. Changing the default policy between client qubes would affect existing users and warrants a separate decision.

5. I'd check that legitimate UDP and TCP DNS queries still work, that each rule rejects the other protocol, and that DNS rules without `proto=` retain their existing behavior. I'd also ask for a separate reproduction of the inter-qube behavior before deciding on that change.

6. I would have skimmed these sentences:

   - “I tested this on bare-metal Qubes OS 4.3.2.”
   - “I sent the same UDP packet with Python instead of bash.”
   - “The Linux sys-firewall behaves differently.”
   - “Written with AI assistance: AI models found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text, without a manual re-run.”

7. There is no “Testing and verification” section in the rendered text. I'd open “Decisive lines” to check that the captures confirm the bypass and that the patched firewall still forwards legitimate DNS traffic.
