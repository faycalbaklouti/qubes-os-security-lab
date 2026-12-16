# Council RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11375, round 3 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 89 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 51 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11375/round-3/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "With IPv6 off (the default), qubes load the IPv6 firewall rules meant for IPv6 on, whose forward chain accepts by default." WITH "With IPv6 off (the default), qubes load the IPv6-on rules, whose forward chain accepts by default."
- REPLACE "They never load the rules meant for IPv6 off, table `ip6 qbs-filter`, whose input and forward chains drop by default." WITH "They never load the IPv6-off table `ip6 qbs-filter`, whose input and forward chains drop by default."
- REPLACE "Step 2 shows only these two tables, with no `qbs-filter`:" WITH "Step 2 shows only these tables:"
- REPLACE "QubesOS/qubes-core-agent-linux#710 makes the script load the IPv6-off rules when IPv6 is off." WITH "QubesOS/qubes-core-agent-linux#710 fixes the check."
- REPLACE "The stock net qube in the #710 live test, after the router advertisements:" WITH "Stock net qube after the router advertisements:"

### Reader

1. Qubes loads the wrong firewall rules when IPv6 is disabled, including in the default `sys-firewall`. A live test showed that a net qube could acquire a global IPv6 address and a default route from its upstream qube despite IPv6 being off.

2. Users with IPv6 disabled, including those using the default configuration, don't get the intended IPv6 input and forwarding restrictions. The test demonstrated an effect on the net qube itself, but no downstream IPv6 leak.

3. QubesOS/qubes-core-agent-linux#710 corrects the check in `qubes-iptables` so it selects the IPv6-off rules when passed `ipv6`.

4. The existing check expects `ip6tables`, but the caller passes `ipv6`. Correcting that mismatch lets the existing disabled rule set load.

5. I'd check that enabling IPv6 on a running qube replaces the restrictive rules correctly, that disabling it again restores them, and that normal IPv6 connectivity still works when enabled.

6. I skimmed these sentences:
   - “This includes the default `sys-firewall`.”
   - “QubesOS/qubes-core-agent-linux#710 fixes the check.”
   - “Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. Yes. The fold is called “Stock run and the #710 live test (decisive lines).” I'd open it to see the actual chain policies and the before-and-after address and route output. The visible reproduction shows the table names but omits the chain policies.
