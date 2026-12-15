### Qubes OS release

R4.3 (`qubes-core-agent-networking` 4.3.48)

### Brief summary

A client qube's open DNS socket keeps reaching the old DNS server after its net qube switches servers. The net qube keeps forwarding the socket's queries there. It does so even when it has no DNS server left and its rules are set to drop DNS queries.

### Steps to reproduce

Run these in dom0. The qubes use the default template, `fedora-44-xfce` in my run, which has systemd-resolved and conntrack.

1. Create a qube that provides network and a client qube that uses it, and start both:

   ```sh
   qvm-create --class AppVM --label red --prop provides_network=True netqube
   qvm-create --class AppVM --label red --prop netvm=netqube client
   qvm-start netqube client
   ```

2. In the net qube, empty `/etc/resolv.conf`, so that only the DNS server set on `eth0` counts. Set a first server there and update the DNS rules:

   ```sh
   qvm-run -u root -p netqube 'printf "" > /etc/resolv.conf && resolvectl dns eth0 192.0.2.53 && sleep 1 && /usr/lib/qubes/qubes-setup-dnat-to-ns && nft list chain ip qubes dnat-dns'
   ```

3. In `client`, send a packet to port 53 of `10.139.1.1` every 0.5 s for 40 s from one UDP socket, in the background:

   ```sh
   qvm-run -p client "python3 -c 'import socket, time; s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); [(s.sendto(b\"q\", (\"10.139.1.1\", 53)), time.sleep(0.5)) for i in range(80)]'" &
   ```

4. After 5 s, switch `netqube` to a second server, then show the DNS rules and the tracked connections to port 53 of `10.139.1.1`:

   ```sh
   sleep 5; qvm-run -u root -p netqube 'resolvectl dns eth0 198.51.100.53 && sleep 1 && /usr/lib/qubes/qubes-setup-dnat-to-ns && nft list chain ip qubes dnat-dns && conntrack -L -p udp -d 10.139.1.1 --dport 53'
   ```

5. Remove the server, then show the same again:

   ```sh
   sleep 5; qvm-run -u root -p netqube "resolvectl dns eth0 '' && sleep 1 && /usr/lib/qubes/qubes-setup-dnat-to-ns && nft list chain ip qubes dnat-dns && conntrack -L -p udp -d 10.139.1.1 --dport 53"
   ```

Afterwards, remove the two qubes.

### Expected behavior

Neither step should list a tracked connection to the first server, 192.0.2.53. After step 4, new packets from `client` should go to the second server. After step 5, the net qube should drop them.

### Actual behavior

The rules change both times, but the tracked connection still goes to the first server, 192.0.2.53. These lines are from step 4:

```
		ip daddr 10.139.1.1 udp dport 53 dnat to 198.51.100.53
udp      17 src=10.137.0.24 dst=10.139.1.1 sport=52691 dport=53 [UNREPLIED] src=192.0.2.53 dst=10.137.0.23 sport=53 dport=52691 [OFFLOAD] mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=2
```

These are from step 5:

```
		ip daddr 10.139.1.1 udp dport 53 drop
udp      17 src=10.137.0.24 dst=10.139.1.1 sport=52691 dport=53 [UNREPLIED] src=192.0.2.53 dst=10.137.0.23 sport=53 dport=52691 [OFFLOAD] mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=2
```

### Additional information

`qubes-setup-dnat-to-ns` loads the new rules and leaves the existing conntrack entries in place ([source](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/network/qubes-setup-dnat-to-ns#L141-L151)). NAT rules apply only to new connections, so existing connections keep their previous mapping. QubesOS/qubes-core-agent-linux#711 deletes those entries after a change.

Nothing answers at 192.0.2.53 in this test, so the entry stays `[UNREPLIED]`. Its reply direction shows the old destination. The live test of the fix used two stand-in DNS servers. With the released 4.3.48 package, the old server kept getting the queries from an open UDP socket and an open TCP connection ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/45bb8ffe83c50a19f3171df1a3eb1cefc30ea542/proofs/QubesOS__qubes-core-agent-linux__711/README.md)).

<details><summary>Log of my run of the steps</summary>

```
# 2026-12-15T13:53:35Z QubesOS/qubes-issues#11376: steps run as written, as the dom0 user
# Qubes release 4.3.2 (R4.3); qubes-core-dom0-4.3.53-1.fc41.noarch ; xen 4.19.6; default template fedora-44-xfce, default net qube sys-firewall
# 1. Create a qube that provides network and a client qube that uses it, and start both
$ qvm-create --class AppVM --label red --prop provides_network=True netqube
$ qvm-create --class AppVM --label red --prop netvm=netqube client
# test system setup, not part of the steps: qvm-prefs netqube qrexec_timeout 1800; qvm-prefs client qrexec_timeout 1800
$ qvm-start netqube client
# 2. In netqube, drop the DNS servers it got from its own net qube, set a first DNS server on eth0 and update the DNS rules
$ qvm-run -u root -p netqube 'printf "" > /etc/resolv.conf && resolvectl dns eth0 192.0.2.53 && sleep 1 && /usr/lib/qubes/qubes-setup-dnat-to-ns && nft list chain ip qubes dnat-dns'
table ip qubes {
	chain dnat-dns {
		type nat hook prerouting priority dstnat; policy accept;
		ip daddr 10.139.1.1 udp dport 53 dnat to 192.0.2.53
		ip daddr 10.139.1.1 tcp dport 53 dnat to 192.0.2.53
		ip daddr 10.139.1.2 udp dport 53 dnat to 192.0.2.53
		ip daddr 10.139.1.2 tcp dport 53 dnat to 192.0.2.53
	}
}
# 3. In client, send a packet to port 53 of 10.139.1.1 every 0.5 s for 40 s, all from one UDP socket
$ qvm-run -p client "python3 -c 'import socket, time; s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); [(s.sendto(b\"q\", (\"10.139.1.1\", 53)), time.sleep(0.5)) for i in range(80)]'" &
# 4. After 5 s, switch netqube to a second DNS server, then show the DNS rules and the tracked connections to port 53 of 10.139.1.1
$ sleep 5; qvm-run -u root -p netqube 'resolvectl dns eth0 198.51.100.53 && sleep 1 && /usr/lib/qubes/qubes-setup-dnat-to-ns && nft list chain ip qubes dnat-dns && conntrack -L -p udp -d 10.139.1.1 --dport 53'
table ip qubes {
	chain dnat-dns {
		type nat hook prerouting priority dstnat; policy accept;
		ip daddr 10.139.1.1 udp dport 53 dnat to 198.51.100.53
		ip daddr 10.139.1.1 tcp dport 53 dnat to 198.51.100.53
		ip daddr 10.139.1.2 udp dport 53 dnat to 198.51.100.53
		ip daddr 10.139.1.2 tcp dport 53 dnat to 198.51.100.53
	}
}
udp      17 src=10.137.0.24 dst=10.139.1.1 sport=52691 dport=53 [UNREPLIED] src=192.0.2.53 dst=10.137.0.23 sport=53 dport=52691 [OFFLOAD] mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=2
conntrack v1.4.9 (conntrack-tools): 1 flow entries have been shown.
# 5. Remove the DNS server, then show the same again
$ sleep 5; qvm-run -u root -p netqube "resolvectl dns eth0 '' && sleep 1 && /usr/lib/qubes/qubes-setup-dnat-to-ns && nft list chain ip qubes dnat-dns && conntrack -L -p udp -d 10.139.1.1 --dport 53"
table ip qubes {
	chain dnat-dns {
		type nat hook prerouting priority dstnat; policy accept;
		ip daddr 10.139.1.1 udp dport 53 drop
		ip daddr 10.139.1.1 tcp dport 53 drop
		ip daddr 10.139.1.2 udp dport 53 drop
		ip daddr 10.139.1.2 tcp dport 53 drop
	}
}
udp      17 src=10.137.0.24 dst=10.139.1.1 sport=52691 dport=53 [UNREPLIED] src=192.0.2.53 dst=10.137.0.23 sport=53 dport=52691 [OFFLOAD] mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=2
conntrack v1.4.9 (conntrack-tools): 1 flow entries have been shown.
# check, not part of the steps: $ qvm-run -u root -p netqube 'rpm -q qubes-core-agent-networking conntrack-tools; resolvectl dns'
qubes-core-agent-networking-4.3.48-1.fc44.noarch
conntrack-tools-1.4.9-2.fc44.x86_64
Global:
Link 2 (eth0):
Link 3 (vif33.0):
# Afterwards: let the client finish, then stop and remove the two qubes
$ sleep 30
$ qvm-kill client netqube
$ qvm-remove -f client netqube
# 2026-12-15T13:59:15Z end
```

The log, the step file and the script that ran it are in [this folder](PROOF_URL).

</details>

Models used: finding by unknown, verification by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and unknown, text by Claude Opus 5.5 and Gemini 4 Neon.

Written with AI assistance.
