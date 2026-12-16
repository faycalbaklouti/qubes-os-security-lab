### Qubes OS release

R4.3 (qubes-core-agent-networking 4.3.48). Upstream main has the same code.

### Brief summary

Client queries on existing UDP sockets or TCP/53 connections still reach the old DNS server after a net qube switches servers or removes the server to drop DNS. Queries on new sockets should follow the new rule, because each one starts a new conntrack entry.

### Steps to reproduce

Run in dom0. Tested on Qubes OS 4.3.2 with fedora-44-xfce as the default template. Step 2 empties resolv.conf because qubes-setup-dnat-to-ns prefers resolved's global servers, which here are the Qubes DNS addresses.

1. `qvm-create --class AppVM --label red --prop provides_network=True netqube ; qvm-create --class AppVM --label red --prop netvm=netqube client ; qvm-start netqube client`
2. `qvm-run -u root -p netqube 'printf "" > /etc/resolv.conf && resolvectl dns eth0 192.0.2.53 && sleep 1 && /usr/lib/qubes/qubes-setup-dnat-to-ns && nft list chain ip qubes dnat-dns'`
3. `qvm-run -p client "python3 -c 'import socket, time; s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); [(s.sendto(b\"q\", (\"10.139.1.1\", 53)), time.sleep(0.5)) for i in range(80)]'" &`
4. `sleep 5; qvm-run -u root -p netqube 'resolvectl dns eth0 198.51.100.53 && sleep 1 && /usr/lib/qubes/qubes-setup-dnat-to-ns && nft list chain ip qubes dnat-dns && conntrack -L -p udp -d 10.139.1.1 --dport 53'`
5. `sleep 5; qvm-run -u root -p netqube "resolvectl dns eth0 '' && sleep 1 && /usr/lib/qubes/qubes-setup-dnat-to-ns && nft list chain ip qubes dnat-dns && conntrack -L -p udp -d 10.139.1.1 --dport 53"`

### Expected behavior

After step 4, the entry for 192.0.2.53 disappears and new packets go to 198.51.100.53. After step 5, the net qube drops them.

### Actual behavior

After both changes, the rule updates but conntrack still sends the client's packets to 192.0.2.53.

### Additional information

I suspect qubes-setup-dnat-to-ns loads the new chain without clearing existing conntrack entries: https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/network/qubes-setup-dnat-to-ns#L141-L151. Tracked flows keep their NAT mapping, and qubes-accel offloads them.

In my run, 192.0.2.53 never answered, so the entry stayed unreplied. Its reply direction shows the destination. The test record of the fix PR used stand-in DNS servers at both addresses on bare-metal Qubes OS 4.3.2 with the released 4.3.48 package. The old server received 21 client UDP queries after the switch and 20 in drop mode. It also received all 24 messages of an open TCP/53 connection: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/45bb8ffe83c50a19f3171df1a3eb1cefc30ea542/proofs/QubesOS__qubes-core-agent-linux__711/README.md

QubesOS/qubes-core-agent-linux#711 fixes this by deleting the port-53 conntrack entries for the Qubes DNS addresses after a DNS change.

I didn't test IPv6 DNS servers or changes made by NetworkManager. The steps, script and full log of this run are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/dea4509d149be729e4b164225b11f5cf74e05076/proofs/QubesOS__qubes-issues__11376-steps-20261215/README.md).

<details><summary>Rule and conntrack after steps 4 and 5</summary>

After step 4:
```
ip daddr 10.139.1.1 udp dport 53 dnat to 198.51.100.53
udp 17 src=10.137.0.24 dst=10.139.1.1 sport=52691 dport=53 [UNREPLIED] src=192.0.2.53 dst=10.137.0.23 sport=53 dport=52691 [OFFLOAD] ...
```

After step 5:
```
ip daddr 10.139.1.1 udp dport 53 drop
udp 17 src=10.137.0.24 dst=10.139.1.1 sport=52691 dport=53 [UNREPLIED] src=192.0.2.53 dst=10.137.0.23 sport=53 dport=52691 [OFFLOAD] ...
```

</details>

Written with AI assistance: AI models found the bug, ran the steps on a Qubes OS 4.3.2 test install and wrote this text, and nobody checked it by hand.
