1. The audit examines what happens when an OpenBSD HVM provides internet access through Mirage's client interface. It found no way for the tested packets from OpenBSD to reach AppVMs, but found firewall rule failures, unwanted traffic between AppVMs and crashes that disconnect every client.

2. Users of the OpenBSD flip can have hostname-based deny rules silently bypassed and lose connectivity when OpenBSD shuts down. Mirage users in either topology can also experience unwanted traffic between AppVMs and firewall crashes. In the flip, AppVMs can reach OpenBSD's own services unless separately blocked.

3. The firewall patch restores DNS lookups in the flip, makes hostname deny rules fail closed, blocks traffic between AppVMs and fixes interface removal. A separate ring patch handles invalid indices and counter wraparound. The document also provides OpenBSD firewall rules and configuration checks.

4. Mirage treats OpenBSD as a client, so its usual DNS path has no uplink to use. The patch uses the existing gateway interface instead. Blocking traffic between AppVMs matches Linux `sys-firewall`, and fixing ring arithmetic in the shared library covers both ends of the connection.

5. I'd check whether allowed traffic still passes during a DNS failure on a real OpenBSD gateway. Trace 61 recorded no allowed traffic, while Trace 65 tested a resolvable name. I'd also ask the author to reconcile the final “Not tested” paragraph with the live results above it, distinguish the reproducible firewall build from the combined build, and qualify the opening isolation claim given that OpenBSD can forge replies to existing flows.

6. I would have skimmed these sentences:

   - “The initial tests omitted the unikernel rebuild with the patched ring library and the Xen boot.”
   - “It gives tree `544dda0ad2b9`, identical to the work branch.”
   - “The review covers `My_nat.free_udp_port`, `Ring.Rpc.Front` and the OpenBSD 7.6 `pf.conf`.”
   - “The review confirmed that OpenBSD as `--ipv4-gw` has no path into AppVMs.”
   - “These opt-in Mirage issues fall below the QSB bar (`02-outside-threat-model-worth-fixing`).”
   - “`id` was `0` unconditionally.”
   - “`REPORT.md` uses the post-4.7 `rdr-to` and `nat-to` filter options, not the obsolete `rdr on ... ->` syntax.”

7. Yes. I'd want to distinguish the live results from the module tests, particularly for DNS failures and the dual-interface shutdown. There is no collapsed “Testing and verification” section in this rendering; the evidence is spread across several visible sections.
