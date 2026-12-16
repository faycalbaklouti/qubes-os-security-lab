1. The Whonix-Workstation firewall rejects non-TCP traffic using a rule that only matches IPv4. IPv6 UDP and ping packets get through instead.

2. Processes running as `user` in a Whonix-Workstation qube can send IPv6 UDP and ICMPv6 Echo Requests past the local firewall. The text doesn't say how far those packets travel beyond the qube.

3. PR #22 replaces `ip protocol != tcp` with `meta l4proto != tcp` and explicitly allows ICMPv6 neighbor discovery first.

4. The new match covers both IPv4 and IPv6. The exception keeps IPv6 neighbor discovery working.

5. I'd check that the tests capture packets leaving the workstation before the fix and show local rejection afterward. I'd also check that normal TCP connections and IPv6 neighbor discovery still work, and whether any other ICMPv6 traffic needs an exception.

6. I would have skimmed these sentences:
   - “The only workaround is to disable IPv6 in the workstation (`sysctl -w net.ipv6.conf.all.disable_ipv6=1`).”
   - “Written with AI assistance: AI models found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. Yes. The visible ping result shows no local error, but it doesn't establish that packets left the qube. I'd open the section to see the packet capture and the UDP test results.
