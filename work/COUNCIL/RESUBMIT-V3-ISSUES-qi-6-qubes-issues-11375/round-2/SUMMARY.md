# Council RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11375, round 2 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 37 s |
| reader body.md: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 33 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 23 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 2 | not stated: 2, 3 | 26 s |

RESULT: blocking (3 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11375/round-2/cut-body.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When IPv6 is off, which is the default, qubes still load the IPv6 firewall rules meant for IPv6 on. Those rules are the table `ip6 qubes`, and its forward chain accepts by default." WITH "With IPv6 off (the default), qubes load `ip6 qubes`, whose forward chain accepts by default."
- REPLACE "The IPv6-disabled rule set is never loaded. That is the table `ip6 qbs-filter`, whose input and forward chains drop by default." WITH "They never load `ip6 qbs-filter`, whose input and forward chains drop by default."
- REPLACE "This affects qubes with IPv6 off, including the default `sys-firewall`." WITH "This includes the default `sys-firewall`."
- REPLACE "No output and exit status 1 mean the feature is not set, which is the default." WITH "No output and exit status 1 mean the feature is unset."
- REPLACE "Step 2 shows a table `ip6 qbs-filter` whose input and forward chains have `policy drop`." WITH "Step 2 shows `ip6 qbs-filter` with `policy drop` on input and forward."
- REPLACE "Step 2 shows only `ip6 qubes` and `ip6 qubes-firewall`, and there is no `qbs-filter`:" WITH "Step 2 shows only these two tables, with no `qbs-filter`:"
- REPLACE "`qubes-iptables` loads the disabled rule set only when the protocol name is `ip6tables`. It is called with `ipv6`, so that check never matches:" WITH "`qubes-iptables` checks for `ip6tables` to load the disabled rule set but receives `ipv6`, so the check never matches:"
- REPLACE "The names changed when the script moved from iptables to nftables." WITH "The names changed in the switch to nftables."
- REPLACE "I also tested the fix live on R4.3.2. On stock, a net qube with IPv6 off picked up a global IPv6 address and a default route from router advertisements sent by its upstream qube." WITH "In a live test on stock R4.3.2, a net qube with IPv6 off acquired a global IPv6 address and a default route from its upstream qube's router advertisements."
- REPLACE "The test did not show an IPv6 leak from downstream qubes, because `ip6 qubes-firewall` still drops forwarded IPv6." WITH "The test showed no downstream IPv6 leak because `ip6 qubes-firewall` still drops forwarded IPv6."
- REPLACE "The stock steps, as run:" WITH "Stock R4.3.2:"

### Reader

1. With IPv6 disabled, Qubes loads the wrong IPv6 firewall rules, including on the default `sys-firewall`. A live test showed that a net qube could still acquire a global IPv6 address and a default route. No downstream IPv6 leak was observed.

2. Users who leave IPv6 disabled can have a net qube accept IPv6 router advertisements from its upstream qube. The expected rules that drop incoming and forwarded IPv6 traffic are missing.

3. The linked PR restores the disabled IPv6 ruleset. The exact code change is not stated.

4. The switch to nftables changed the argument to `ipv6`, but the script still checks for `ip6tables`. Correcting that mismatch would let the existing ruleset load.

5. I'd check that the fix preserves normal networking with IPv6 enabled, including when enabled on a running qube. I'd also check whether the live test used the default `sys-firewall` or a separate net qube.

6. “The names changed in the switch to nftables.”  
   “The code is the same on `main`.”  
   “Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open “Decisive lines” to check the address and route before and after the fix, since the reproduction steps only show the firewall tables.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11375/round-2/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "With IPv6 disabled, qubes load the firewall rules meant for IPv6 enabled" WITH "Qubes with IPv6 disabled load firewall rules as if it were enabled"

### Reader

1. The firewall loads rules for qubes as though IPv6 were enabled, even when it’s disabled. The title reports a mismatch between the qube’s configuration and the rules it loads.

2. Qubes with IPv6 disabled load the wrong firewall rules. The effect on users is not stated.

3. Not stated.

4. Not stated.

5. Which rules differ, and what happens to traffic as a result? I’d check that the fix handles both IPv6 settings correctly.

6. None.

7. Yes. I’d want to see the rules loaded under both settings and whether the difference affects traffic. No testing section is visible in the supplied text.
