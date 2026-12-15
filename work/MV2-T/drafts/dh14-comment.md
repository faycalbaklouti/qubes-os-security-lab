Yes, #14 fixes both points of #12 in my test. A blocked name sent from a reused source port now gets `127.0.0.1`, and a packet with a spoofed source address is dropped at the client's interface.

I ran current main (`2ea93b74`) and this branch (`db3cdc8d`) on bare-metal Qubes OS 4.3.2 (Xen 4.19.6): a Fedora 44 client, the dnshole qube, and a netvm without uplink that answers DNS on 10.139.1.1. The probe resolves `example.com` and then the blocked `tracker.example.com` from the same UDP source port 53111, then sends two queries with the spoofed source address 10.137.0.250:

```text
# main: the blocked name gets its real address, and both kinds of query reach the netvm (10.137.0.15 is dnshole)
3b_sport53111_blocked_reused: OK(rcode=0 an=1 addrs=['198.51.100.99'])
1797178509.960 vif476.0 10.137.0.15 -> 10.139.1.1 ip_id=0x0c84 tot=65 UDP 22106->53 ulen=45 mf=0 dns_q='tracker.example.com'
1797178509.961 vif476.0 10.137.0.15 -> 10.139.1.1 ip_id=0x1337 tot=65 UDP 54749->53 ulen=45 mf=0 dns_q='spoofed.example.com'
[WARNING] [application] 10.137.0.250 does not exist as a client

# #14: localhost for the blocked name, the spoofed packets are dropped, neither query reaches the netvm
3b_sport53111_blocked_reused: OK(rcode=0 an=1 addrs=['127.0.0.1'])
[WARNING] [unikernel] Incorrect source IP 10.137.0.250 in IP packet from 10.137.0.16 (dropping)
```

With `--pass=true`, the same port reuse gave the real address of an unlisted name on main (`93.184.215.14`) and `127.0.0.1` with #14.

Everything else matched on both builds, in both modes: allowed and blocked names, DNS sent to port 5353 of the resolver address, non-DNS UDP and TCP to the resolver address (dropped, and #14 now logs them), ping to the resolver and to another host, and HTTP to another host. I didn't test the notification popup, `--subdomains=true`, or a real uplink.

The image I built from the head with the project's Dockerfile matches the `qubes-dnshole.sha256` in this PR (`ecd2a971...`). I'll close #13 in favour of this PR.

PLACEHOLDER-TRACES

Full record with commands, versions, raw logs and packet captures: PLACEHOLDER-PROOF

Written with AI assistance.
