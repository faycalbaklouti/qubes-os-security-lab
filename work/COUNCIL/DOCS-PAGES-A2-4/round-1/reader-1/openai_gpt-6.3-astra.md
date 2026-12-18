1. **What is this about?**

The audit looks at what happens when OpenBSD serves as Mirage's internet gateway while connecting to it as a client. The packet tests found no new way for OpenBSD to reach AppVMs directly, but the setup breaks hostname-based firewall rules and exposes several ways to interrupt networking.

2. **What goes wrong today, and for whom?**

On the stock Mirage revision tested, users of this setup can have traffic pass despite an explicit hostname-based deny rule. Hostname-based allow rules also stop working. Shutting down the OpenBSD gateway can crash the firewall, and AppVMs can reach services on OpenBSD unless OpenBSD filters them.

Two problems also affect ordinary Mirage installations: traffic can pass between sibling AppVMs, and a faulty or hostile network peer can crash the firewall, taking every connected qube offline.

3. **What does the change do?**

The firewall patch sends DNS queries through the OpenBSD gateway, treats unresolved deny rules as matches, blocks traffic between clients, and fixes interface removal and DNS port allocation. A separate ring library patch rejects invalid indices and handles counter wraparound. The document also supplies an OpenBSD firewall configuration and checks for administrators.

4. **Why this approach?**

The flip leaves Mirage without its usual uplink, so DNS has to use the gateway's client interface. Dropping traffic when a deny rule cannot resolve prevents a DNS failure from bypassing policy. The ring fix belongs in the shared library because both sides use the faulty counter logic. OpenBSD needs its own filtering because Mirage forwards traffic addressed to the gateway itself.

5. **What would you check or ask before merging?**

- Narrow the opening isolation claim. The document later says OpenBSD can forge replies for existing flows and is trusted for DNS. The opening sounds stronger than the tests establish.
- Reconcile “Evidence tier for all Mirage results” and the final “Not tested” paragraph with the later live Xen and OpenBSD results. Which limitations remain today?
- Is there a live test of an unresolved deny rule with a working forwarding control? Trace 61 stopped both kinds of traffic, and Trace 65 used a resolvable name. The distinction matters.
- Clarify which build was reproduced independently. The ordinary v2 image has matching hashes, but the combined `v2_full` image still lacks a second build.
- Which fixes are available to users now? The page links a closed ring PR without saying whether it was merged or which release contains the fix.
- Does the remaining unbounded `rx_grants` growth qualify the availability conclusions?

6. **Which sentences did I skim or would I have skipped?**

- “Everything belongs in `02-outside-threat-model-worth-fixing`.”
- “That is why Mirage needs kernelopts.”
- “We ran the real library over a 4 KiB buffer laid out like a netif TX ring:”
- “The 18+4-scenario suite (`M2-*`) covers that path too.”
- “It gives tree `544dda0ad2b9`, identical to the work branch.”
- “The final commit `da90bbf` differs only in `qubes-firewall.sha256`, which is not compiled in.”
- “The OpenBSD 7.6 image booted as a Xen HVM later that day (next section).”
- “The review covers DNS port allocation, the frontend ring and OpenBSD 7.6 `pf.conf`.”
- “Wire checksums are valid and non-zero.”
- “Commit 2 made two changes to `send_dns_client_query`:”
- “`id` was `0` unconditionally.”
- “`REPORT.md` uses the post-4.7 `rdr-to` and `nat-to` filter options, not the obsolete `rdr on ... ->` syntax.”

7. **Would you open “Testing and verification”? Why or why not?**

Yes, particularly to check whether the live firewall blocked denied traffic while continuing to forward allowed traffic. There is no collapsed section with that title in the rendered document. The evidence is spread across several visible sections, and the distinction between the two live runs is more useful than the repeated test summaries.
