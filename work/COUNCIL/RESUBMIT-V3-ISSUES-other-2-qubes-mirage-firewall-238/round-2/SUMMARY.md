# Council RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-238, round 2 (prose, mirage/qubes-mirage-firewall), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 36 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-238/round-2/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Either way it gets past the firewall policy set in dom0 with `qvm-firewall`." WITH "Both bypass the policy set in dom0 with `qvm-firewall`."
- REPLACE "#243 fixes this: it checks `specialtarget` and `proto` separately, and both must match before the destination is checked." WITH "#243 checks `specialtarget` and `proto` separately and requires both to match before checking the destination."
- REPLACE "The default rules have no DNS rule with `proto=`, so only users who add such a rule are affected." WITH "Only users who add a DNS rule with `proto=` are affected. The defaults have none."
- REPLACE "My run sent the same UDP packet with a small Python probe instead of bash." WITH "I sent the same UDP packet with Python instead of bash."
- REPLACE "The cause is in `matches_proto`. A rule with `proto=` checks only the protocol and ports and never looks at `specialtarget`:" WITH "With `proto=`, `matches_proto` checks only the protocol and ports, ignoring `specialtarget`:"
- REPLACE "Until there is a fix, use `accept specialtarget=dns` without `proto=`." WITH "Workaround: use `accept specialtarget=dns` without `proto=`."
- REPLACE "I tested #243 on the same machine and posted the result there: only DNS to the Qubes DNS addresses on port 53 leaves the firewall, for both `proto=udp` and `proto=tcp`." WITH "I tested #243 on the same machine and posted the result there: both `proto=udp` and `proto=tcp` allowed only DNS to the Qubes DNS addresses on port 53."
- REPLACE "Traffic from one client qube to another client qube behind the same Mirage firewall is checked only against the sending qube's rules. With the default `accept` rule, it is forwarded." WITH "For traffic between client qubes behind the same Mirage firewall, only the sender's rules apply. The default `accept` rule forwards it."
- REPLACE "In #243, palainp wrote that this traffic should probably be denied unless the user adds a rule for it. He also wrote that it needs a separate PR, because it changes behaviour for users." WITH "In #243, palainp wrote that this traffic should probably be denied unless explicitly allowed. That needs a separate PR because it changes behaviour for users."
- REPLACE "Proof page with the results table and all raw logs:" WITH "Results table and all raw logs:"

### Reader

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
