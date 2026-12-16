1. With IPv6 disabled, Qubes loads the wrong IPv6 firewall rules, including on the default `sys-firewall`. A live test showed that a net qube could still acquire a global IPv6 address and a default route. No downstream IPv6 leak was observed.

2. Users who leave IPv6 disabled can have a net qube accept IPv6 router advertisements from its upstream qube. The expected rules that drop incoming and forwarded IPv6 traffic are missing.

3. The linked PR restores the disabled IPv6 ruleset. The exact code change is not stated.

4. The switch to nftables changed the argument to `ipv6`, but the script still checks for `ip6tables`. Correcting that mismatch would let the existing ruleset load.

5. I'd check that the fix preserves normal networking with IPv6 enabled, including when enabled on a running qube. I'd also check whether the live test used the default `sys-firewall` or a separate net qube.

6. “The names changed in the switch to nftables.”  
   “The code is the same on `main`.”  
   “Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open “Decisive lines” to check the address and route before and after the fix, since the reproduction steps only show the firewall tables.
