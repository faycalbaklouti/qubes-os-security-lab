# Council DOCS-PAGES-A2-4, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs__mirage-firewall-openbsd-flip-audit.md: openai/gpt-6.3-astra | 20 cuts applied, 0 not found | - | - | 43 s |
| reader docs__mirage-firewall-openbsd-flip-audit.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs__mirage-firewall-openbsd-flip-audit.md

Cut text: `/srv/lanes/council/DOCS-PAGES-A2-4/round-2/cut-docs__mirage-firewall-openbsd-flip-audit.md` (20 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The flip does break three things in stock Mirage" WITH "Stock Mirage has three problems"
- REPLACE "Evidence tier for all Mirage results: the real firewall modules" WITH "The module tests used the real firewall modules"
- REPLACE "Because IPs derive from qids, qubesd never assigns Mirage's IP to another VM. Only mistyped kernelopts cause a collision." WITH "IPs derive from qids, so only mistyped kernelopts can cause another VM's IP to collide with Mirage's."
- REPLACE "What the backend does with peer-controlled data (mirage-net-xen 2.1.9):" WITH "How the backend handles peer-controlled data (mirage-net-xen 2.1.9):"
- REPLACE "This was shown for both the backend and the frontend ring; with PR #46 the bad index is refused and the firewall keeps running" WITH "On both rings, PR #46 rejects the bad index and keeps the firewall running"
- REPLACE "The model could not establish the real boot order or whether the stubdomain vif stays up after OpenBSD unplugs its emulated NIC." WITH "The model could not establish boot order or whether the stubdomain vif survives OpenBSD unplugging its emulated NIC."
- REPLACE "That last step comes from source reading, not a live boot." WITH "Source review showed this, not a live boot."
- REPLACE "The v1 patch already fixed it by removing only the exact interface that registered and cancelling a queued `add_client`." WITH "v1 fixed it by removing only the registered interface and cancelling a queued `add_client`."
- REPLACE "Workaround until a fixed unikernel is installed:" WITH "Until you install a fixed unikernel:"
- REPLACE "Each crafted packet below was sent from the OpenBSD vif while AppVM A had a live UDP flow." WITH "We sent these packets from the OpenBSD vif while AppVM A had a live UDP flow."
- REPLACE "So we added no `add_client` guard. Only dom0 writes vif IPs, and the model shows no isolation break." WITH "Only dom0 writes vif IPs, so we added no `add_client` guard."
- REPLACE "It is a dom0 misconfiguration, so we document a check for it instead of patching." WITH "This dom0 misconfiguration calls for a check, not a patch."
- REPLACE "The isolation conclusions above hold up: placing an OpenBSD HVM as `--ipv4-gw` behind `qubes-mirage-firewall` does not give OpenBSD a path into AppVMs, and none of these opt-in Mirage issues meet the QSB bar (`02-outside-threat-model-worth-fixing` is the right bucket)." WITH "The review confirmed that OpenBSD as `--ipv4-gw` has no path into AppVMs. These opt-in Mirage issues fall below the QSB bar (`02-outside-threat-model-worth-fixing`)."
- REPLACE "Commit 2 made two changes to `send_dns_client_query`:" WITH "Commit 2 changed `send_dns_client_query`:"
- REPLACE "Challenging the "what if an AppVM picked the same UDP port?" question exposed a real port-collision bug in `My_nat.free_udp_port` (present in stock Mirage and kept in v1/v2 draft)." WITH "Stock Mirage and the v1/v2 draft had a port-collision bug in `My_nat.free_udp_port`."
- REPLACE "New scenario `f1-nat-collision` reproduces the hijack before this fix and passes after it." WITH "`f1-nat-collision` reproduces the hijack before the fix and passes after it."
- REPLACE "New scenario `f2-three-rules` verifies both states." WITH "`f2-three-rules` verifies both states."
- REPLACE "Review against the OpenBSD 7.6 `pf.conf(5)` manual and BNF grammar led to three fixes in `REPORT.md`:" WITH "Checking the OpenBSD 7.6 `pf.conf(5)` manual and BNF grammar led to three fixes:"
- REPLACE "Added explicit note that OpenBSD defaults to `net.inet.ip.forwarding=0` and requires" WITH "OpenBSD defaults to `net.inet.ip.forwarding=0` and requires"
- DELETE ", as the sections above describe"

### Reader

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
