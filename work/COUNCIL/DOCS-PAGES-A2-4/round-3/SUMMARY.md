# Council DOCS-PAGES-A2-4, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs__mirage-firewall-openbsd-flip-audit.md: openai/gpt-6.3-astra | 37 cuts applied, 0 not found | - | - | 54 s |
| reader docs__mirage-firewall-openbsd-flip-audit.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs__mirage-firewall-openbsd-flip-audit.md

Cut text: `/srv/lanes/council/DOCS-PAGES-A2-4/round-3/cut-docs__mirage-firewall-openbsd-flip-audit.md` (37 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The updated patch fixes all three." WITH "The patch fixes all three."
- REPLACE "The mirage-net-xen backend loops indefinitely if any client frontend, including OpenBSD, writes a bogus ring index." WITH "A bogus ring index from any client, including OpenBSD, makes mirage-net-xen loop indefinitely."
- REPLACE "The module tests used the real firewall modules" WITH "We tested the real firewall modules"
- REPLACE "These module tests used neither Xen nor a real OpenBSD system." WITH "The module tests ran without Xen or a real OpenBSD system."
- REPLACE "Because `netvm` is None, dom0 removes `/qubes-ip`, `/qubes-gateway`, `/qubes-netmask` and the DNS keys from mirage's QubesDB. That is why Mirage needs kernelopts." WITH "With `netvm=None`, dom0 removes `/qubes-ip`, `/qubes-gateway`, `/qubes-netmask` and the DNS keys from Mirage's QubesDB, so Mirage needs kernelopts."
- REPLACE "In the normal setup, Mirage is a netfront toward `sys-net`, and `sys-net` runs Linux `xen-netback`." WITH "Normally, Mirage is a netfront to `sys-net`, which runs Linux `xen-netback`."
- REPLACE "How the backend handles peer-controlled data (mirage-net-xen 2.1.9):" WITH "Peer-controlled data in mirage-net-xen 2.1.9:"
- REPLACE "The uplink has the same cache, so OpenBSD gets no more reassembly memory than `sys-net` had." WITH "The uplink has the same cache, so OpenBSD gets the same reassembly limit as `sys-net`."
- DELETE "not only the vif in question"
- REPLACE "The initial tests omitted the unikernel rebuild with the patched ring library and the Xen boot." WITH "The initial tests skipped the unikernel rebuild with the patched ring library and the Xen boot."
- REPLACE "The model could not establish boot order or whether the stubdomain vif survives OpenBSD unplugging its emulated NIC." WITH "The model could not establish boot order or whether the stubdomain vif survives NIC unplug by OpenBSD."
- REPLACE "Source review showed this, not a live boot." WITH "Source review only, no live boot."
- REPLACE "In the flip it is always `None`, so every lookup fails at once with" WITH "In the flip it is always `None`, so every lookup immediately fails with"
- REPLACE "Until you install a fixed unikernel: replace" WITH "Until you install a fixed unikernel, replace"
- REPLACE "What v2 changes: `send_dns_client_query` builds the UDP query" WITH "In v2, `send_dns_client_query` builds the UDP query"
- REPLACE "OpenBSD to AppVMs and to Mirage (F3). We sent these packets from the OpenBSD vif while AppVM A had a live UDP flow." WITH "OpenBSD to AppVMs and Mirage (F3). We sent these packets from OpenBSD's vif during AppVM A's live UDP flow."
- REPLACE "Why this holds: on the OpenBSD vif, packets with `src=Y` go to `ipv4_from_client`" WITH "On the OpenBSD vif, packets with `src=Y` go to `ipv4_from_client`"
- REPLACE "There is no IPv6 path through Mirage. OpenBSD itself can still use IPv6 on the physical LAN unless you block it." WITH "Mirage has no IPv6 path. OpenBSD can still use IPv6 on the physical LAN unless you block it."
- REPLACE "This dom0 misconfiguration calls for a check, not a patch." WITH "Check this in dom0 rather than patching Mirage."
- REPLACE "Enable IPv4 forwarding on OpenBSD (`sysctl net.inet.ip.forwarding=1` and `net.inet.ip.forwarding=1` in `/etc/sysctl.conf`), and make sure `$int_if` has a route back to `$fw`." WITH "Enable IPv4 forwarding on OpenBSD (`sysctl net.inet.ip.forwarding=1` and `net.inet.ip.forwarding=1` in `/etc/sysctl.conf`) and check `$int_if` has a route back to `$fw`."
- REPLACE "To verify after loading, run `pfctl -sr` on OpenBSD." WITH "After loading, run `pfctl -sr` on OpenBSD."
- REPLACE "One stock F1 check" WITH "One F1 check on stock"
- REPLACE "fails only because stock never sends a query at all." WITH "fails only because stock sends no query."
- REPLACE "Both builds used commit `19f41ba` and produced identical hashes." WITH "Both builds of `19f41ba` produced identical hashes."
- DELETE "On bare-metal Xen 4.19.6, Mirage `v2_full` blocked the denied traffic and forwarded the allowed traffic to OpenBSD 7.6."
- REPLACE "The name in this run resolves, so the trace covers the normal `dsthost=` path." WITH "The name resolves, so this trace covers the normal `dsthost=` path."
- REPLACE "The unresolvable-name `#239` case is still covered by Trace 61 and the OCaml `check_flip.sh` suite only." WITH "Only Trace 61 and the OCaml `check_flip.sh` suite cover the unresolvable-name `#239` case."
- REPLACE "The review confirmed that OpenBSD as `--ipv4-gw` has no path into AppVMs." WITH "The review found no path from OpenBSD as `--ipv4-gw` into AppVMs."
- DELETE "These opt-in Mirage issues fall below the QSB bar (`02-outside-threat-model-worth-fixing`)."
- REPLACE "Once OpenBSD connects, the next packet triggers a fresh DNS lookup and succeeds." WITH "After OpenBSD connects, the next packet retries DNS and succeeds."
- REPLACE "`id` was `0` unconditionally." WITH "`id` was always `0`."
- REPLACE "`is_dns_reply` checks all five required conditions before diverting a packet into `dns_responses` on `client_handle_ipv4`:" WITH "In `client_handle_ipv4`, `is_dns_reply` requires all five checks before sending a packet to `dns_responses`:"
- REPLACE "As a result, `free_udp_port` treated `P` as free even when an AppVM already held `P`, added `P` to `t.udp_dns`, and caused `is_dns_reply` to hijack the AppVM's incoming DNS reply" WITH "`free_udp_port` therefore added the AppVM's occupied port `P` to `t.udp_dns`, causing `is_dns_reply` to hijack its DNS reply"
- REPLACE "When DNS is up and resolves both names, a packet to an address that neither name resolves to falls through `0000` and `0001` to `0002` (`FORWARDED`)" WITH "When both names resolve, a packet matching neither address falls through `0000` and `0001` to `0002` (`FORWARDED`)"
- REPLACE "The leftover `| Error _ -> assert false` branch in `matches_dest` was replaced with total `Error err` matching so no unexpected polymorphic error variant can crash the unikernel." WITH "`matches_dest` now handles every `Error err` instead of using `| Error _ -> assert false`, so unexpected polymorphic errors cannot crash the unikernel."
- REPLACE "Remaining upstream `mirage-net-xen` note (not patched here):" WITH "Still unpatched in `mirage-net-xen`:"
- REPLACE "Checking the OpenBSD 7.6 `pf.conf(5)` manual and BNF grammar led to three fixes:" WITH "The OpenBSD 7.6 `pf.conf(5)` manual and BNF grammar informed three fixes:"

### Reader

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
