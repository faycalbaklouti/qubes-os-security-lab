1. This audits what happens when an OpenBSD HVM provides internet access through a Mirage firewall in Qubes OS. The packet tests found no way for OpenBSD to initiate connections into AppVMs, but the audit found firewall policy and availability bugs. It also explains how to protect OpenBSD’s own services from AppVMs.

2. Users of the OpenBSD flip can have hostname-based deny rules silently bypassed and hostname-based allow rules stop working. Shutting down an HVM can crash Mirage or leave traffic going to a dead interface. Mirage users generally also face unwanted traffic between sibling AppVMs and a shared-memory ring bug that can take down networking for every qube behind the firewall.

3. The firewall patch restores DNS lookups through OpenBSD, makes hostname deny rules fail closed, fixes interface removal and DNS port collisions, blocks traffic between sibling AppVMs, and isolates client failures. A separate library patch validates ring indices and handles counter wraparound. The document also provides tested OpenBSD firewall rules.

4. The flip turns the uplink into an ordinary client interface, so Mirage’s usual DNS path no longer works. The fixes account for that topology, follow Linux `sys-firewall` behavior for isolation and failed lookups, and address the ring arithmetic in the library that owns it.

5. I’d ask for four clarifications before merging:
   - Which tests remain outstanding? The final “Not tested” paragraph contradicts several earlier live verification sections.
   - Can the live unresolved-name test distinguish the intended policy behavior from a general forwarding failure? Trace 61 lost both traffic streams, while Trace 65 tested resolvable names.
   - Does the remaining `rx_grants` growth issue qualify the availability claims?
   - Which published binary contains both fixes, and has that combined binary been independently rebuilt? The reproducibility claims are easy to confuse.

6. I would have skipped these sentences because they repeat information, describe earlier testing stages, or give build details I would consult only when reproducing the results:

   > The initial tests skipped the unikernel rebuild with the patched ring library and the Xen boot.

   > The 18+4-scenario suite (`M2-*`) covers that path too.

   > It gives tree `544dda0ad2b9`, identical to the work branch.

   > Both builds of `19f41ba` produced identical hashes.

   > The final commit `da90bbf` differs only in `qubes-firewall.sha256`, which is not compiled in.

   > The review covers `My_nat.free_udp_port`, `Ring.Rpc.Front` and the OpenBSD 7.6 `pf.conf`.

   > The review found no path from OpenBSD as `--ipv4-gw` into AppVMs.

   > Wire checksums are valid and non-zero.

   > `REPORT.md` uses the post-4.7 `rdr-to` and `nat-to` filter options, not the obsolete `rdr on ... ->` syntax.

7. Yes, but there is no collapsed “Testing and verification” section in this rendering. I would open one to see which conclusions came from live Xen and OpenBSD tests, which came from the module tests, and what remains unverified. Those distinctions are currently scattered across the page.
