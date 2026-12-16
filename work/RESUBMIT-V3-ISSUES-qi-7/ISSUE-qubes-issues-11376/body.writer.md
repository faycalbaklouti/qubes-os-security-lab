Title: A net qube keeps sending DNS queries from an open socket to the old DNS server after a DNS change [bug:mid]

### Qubes OS release

R4.3 (qubes-core-agent-networking 4.3.48). Upstream main has the same code.

### Brief summary

When the DNS server of a net qube changes, DNS packets that a client qube sends from an already open UDP socket keep going to the old server. The same thing happens when the DNS server is removed and the net qube should drop DNS. This affects any qube that keeps one DNS socket or TCP/53 connection open across a DNS change, such as the change NetworkManager makes when the network changes. Programs that open a new socket for each query get the new rule.

### Steps to reproduce

Run these in dom0. I used a Qubes OS 4.3.2 test install with fedora-44-xfce as the default template. Step 2 empties resolv.conf in the net qube because qubes-setup-dnat-to-ns prefers resolved's global servers, and in a qube that has a net qube those are the Qubes DNS addresses.

1. `qvm-create --class AppVM --label red --prop provides_network=True netqube ; qvm-create --class AppVM --label red --prop netvm=netqube client ; qvm-start netqube client`
2. `qvm-run -u root -p netqube 'printf "" > /etc/resolv.conf && resolvectl dns eth0 192.0.2.53 && sleep 1 && /usr/lib/qubes/qubes-setup-dnat-to-ns && nft list chain ip qubes dnat-dns'`
3. `qvm-run -p client "python3 -c 'import socket, time; s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); [(s.sendto(b\"q\", (\"10.139.1.1\", 53)), time.sleep(0.5)) for i in range(80)]'" &`
4. `sleep 5; qvm-run -u root -p netqube 'resolvectl dns eth0 198.51.100.53 && sleep 1 && /usr/lib/qubes/qubes-setup-dnat-to-ns && nft list chain ip qubes dnat-dns && conntrack -L -p udp -d 10.139.1.1 --dport 53'`
5. `sleep 5; qvm-run -u root -p netqube "resolvectl dns eth0 '' && sleep 1 && /usr/lib/qubes/qubes-setup-dnat-to-ns && nft list chain ip qubes dnat-dns && conntrack -L -p udp -d 10.139.1.1 --dport 53"`

Afterwards, remove the two qubes.

### Expected behavior

After step 4 there is no connection to 192.0.2.53 in the list and new packets go to 198.51.100.53, and after step 5 the net qube drops them.

### Actual behavior

After both changes the rule is updated, but the existing conntrack entry still sends the client's packets to the old server 192.0.2.53.

### Additional information

I think the cause is that qubes-setup-dnat-to-ns loads the new chain but leaves the existing conntrack entries alone: https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/network/qubes-setup-dnat-to-ns#L141-L151. Tracked flows keep their NAT mapping, and qubes-accel offloads them.

Nothing answered at 192.0.2.53 in my run, so the entry stays unreplied. Its reply direction shows where the packets go. The test record of the fix PR shows them arriving. It used stand-in DNS servers at both addresses on bare-metal Qubes OS 4.3.2 with the released 4.3.48 package. The old server kept receiving the client's UDP queries, 21 after the switch and 20 in drop mode. It also received all 24 messages of an open TCP/53 connection: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/45bb8ffe83c50a19f3171df1a3eb1cefc30ea542/proofs/QubesOS__qubes-core-agent-linux__711/README.md

QubesOS/qubes-core-agent-linux#711 fixes this by deleting the port-53 conntrack entries for the Qubes DNS addresses after a DNS change.

I didn't test IPv6 DNS servers or a DNS change made by NetworkManager itself, because the steps use resolvectl. The steps, script and full log of this run are here: PROOF_URL

AI models found this bug, ran the steps on a Qubes OS 4.3.2 test install and wrote this text. Nobody checked it by hand.

<details><summary>Rule and conntrack after steps 4 and 5</summary>

After step 4:
```
ip daddr 10.139.1.1 udp dport 53 dnat to 198.51.100.53
udp 17 src=10.137.0.24 dst=10.139.1.1 sport=52691 dport=53 [UNREPLIED] src=192.0.2.53 dst=10.137.0.23 sport=53 dport=52691 [OFFLOAD] ...
```

After step 5 the rule is the following, and conntrack still lists the same entry to 192.0.2.53:
```
ip daddr 10.139.1.1 udp dport 53 drop
```

</details>
