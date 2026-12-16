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
