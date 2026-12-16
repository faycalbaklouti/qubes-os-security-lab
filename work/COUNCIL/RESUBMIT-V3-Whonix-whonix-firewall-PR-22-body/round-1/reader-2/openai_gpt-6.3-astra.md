1. This extends the Whonix-Workstation firewall’s outbound filtering to IPv6 traffic other than TCP. The title labels it a low-priority bug fix.

2. The title implies that the workstation firewall currently misses non-TCP IPv6 traffic. The consequences for users and the affected configurations are not stated.

3. Reject outbound non-TCP IPv6 traffic on the workstation.

4. Not stated.

5. Which traffic gets through today? I'd check whether the new rule preserves necessary ICMPv6 traffic and whether ordinary workstation networking still works.

6. None. There's only a title.

7. Yes. I'd want to see which packets passed before the fix and how the new rule affects normal traffic. No testing section is visible in the supplied text.
