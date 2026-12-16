# Facts: QubesOS/qubes-issues#11376 (our own open issue, rewritten in place; kind bug, priority mid)

Title (proposed, symptom, keep the tag): A net qube keeps sending DNS queries from an open socket to the old DNS server after a DNS change [bug:mid]
Release line: R4.3 (qubes-core-agent-networking 4.3.48). Upstream main (573c5c05) has the same code.
What the user sees: after the DNS server of a net qube (for example sys-net, or any qube with provides_network) changes, or is removed so the net qube should drop DNS, DNS packets that a client qube sends from an already open UDP socket keep going to the old DNS server.
Who hits it and when: any qube behind a net qube that keeps one DNS socket or TCP/53 connection open across a DNS change of the net qube (the change NetworkManager makes when the network changes). Programs that open a new socket per query get the new rule.
Steps (run as written on 15 Dec 2026, in dom0 of a Qubes OS 4.3.2 test install, default template fedora-44-xfce):
1. qvm-create --class AppVM --label red --prop provides_network=True netqube ; qvm-create --class AppVM --label red --prop netvm=netqube client ; qvm-start netqube client
2. qvm-run -u root -p netqube 'printf "" > /etc/resolv.conf && resolvectl dns eth0 192.0.2.53 && sleep 1 && /usr/lib/qubes/qubes-setup-dnat-to-ns && nft list chain ip qubes dnat-dns'   (emptying resolv.conf is needed because qubes-setup-dnat-to-ns prefers resolved's global servers, and a qube with a net qube lists the Qubes DNS addresses there)
3. qvm-run -p client "python3 -c 'import socket, time; s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); [(s.sendto(b\"q\", (\"10.139.1.1\", 53)), time.sleep(0.5)) for i in range(80)]'" &
4. sleep 5; qvm-run -u root -p netqube 'resolvectl dns eth0 198.51.100.53 && sleep 1 && /usr/lib/qubes/qubes-setup-dnat-to-ns && nft list chain ip qubes dnat-dns && conntrack -L -p udp -d 10.139.1.1 --dport 53'
5. sleep 5; qvm-run -u root -p netqube "resolvectl dns eth0 '' && sleep 1 && /usr/lib/qubes/qubes-setup-dnat-to-ns && nft list chain ip qubes dnat-dns && conntrack -L -p udp -d 10.139.1.1 --dport 53"
Afterwards remove the two qubes.
Evidence split (state each claim with its run): the 15 Dec step run shows the existing conntrack entry still pointing to the old server after both changes (it had no DNS servers answering). The fix PR's published record shows the packets reaching the old server: stock 4.3.48 logged 21 queries at the old server after the switch and 20 in drop mode.
Wording rules from the council: say "existing conntrack entries", not "tracked (offloaded) connections"; [OFFLOAD] only inside the quoted trace line. Actual states the difference in words; the rule and conntrack lines appear once, in one plain fold under Additional information. Release line: R4.3, qubes-core-agent-networking 4.3.48. Link the PR as QubesOS/qubes-core-agent-linux#711.
Expected (observation to look for): after step 4 no tracked connection to 192.0.2.53 is listed and new packets go to 198.51.100.53; after step 5 the net qube drops them.
Actual (observed, decisive lines): after step 4 the rule is "ip daddr 10.139.1.1 udp dport 53 dnat to 198.51.100.53" but conntrack lists "udp 17 src=10.137.0.24 dst=10.139.1.1 sport=52691 dport=53 [UNREPLIED] src=192.0.2.53 dst=10.137.0.23 sport=53 dport=52691 [OFFLOAD] ..."; after step 5 the rule is "ip daddr 10.139.1.1 udp dport 53 drop" and the same entry to 192.0.2.53 is still listed. Nothing answers at 192.0.2.53 in this run, so the entry stays [UNREPLIED]; its reply direction shows where the packets go.
Corroboration on the fix PR's proof page (published): with stand-in DNS servers at both addresses on bare-metal Qubes OS 4.3.2 and the released 4.3.48 package, the old server kept receiving the queries from the client's UDP socket (21 after the switch, 20 in drop mode) and all 24 messages of an open TCP/53 connection.
Cause pointer (one permalink): the script loads the new chain and leaves existing conntrack entries: https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/network/qubes-setup-dnat-to-ns#L141-L151 (no "conntrack" anywhere in the file). Tracked flows keep their NAT mapping, and qubes-accel offloads them ([OFFLOAD]).
Workaround: none tested.
Affected releases: R4.3 (4.3.48 tested); same code on main.
Fix: our open PR https://github.com/QubesOS/qubes-core-agent-linux/pull/711 deletes the port-53 entries for the Qubes DNS addresses after a change. The PR carries the explanation and its own test record.
Proof page for this run: PROOF_URL (folder with steps.txt, runsteps.sh, run.log, dns-source.txt). Fix PR's proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/45bb8ffe83c50a19f3171df1a3eb1cefc30ea542/proofs/QubesOS__qubes-core-agent-linux__711/README.md
Not covered by this run: TCP, IPv6 DNS servers, a DNS change made by NetworkManager itself (resolvectl was used).
Kind: bug (no security claim; the cross-family kind review kept it bug). No security paragraph.
Disclosure facts: AI models found the bug, ran the steps on a Qubes OS 4.3.2 test install and wrote the text; nothing was checked by hand.
