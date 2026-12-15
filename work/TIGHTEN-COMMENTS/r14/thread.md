# Thread https://github.com/palainp/qubes-mirage-dnshole/pull/14 as read on 2026-12-14T15:51Z (GitHub API)

Pull request "Fixes #12" by palainp, open, created 2026-12-13T10:25:19Z, last update 2026-12-13T16:55:45Z. Labels: none.

## Opening text by palainp

This PR should superseed #13. @faycalbaklouti, the first commit is mostly yours, taken from #13; I’ve removed the destination address check on the private side (a client shouldn’t send a packet with its own address as the destination).
Regarding point 2 of #12, I’ve rewritten the logic to make it easier to maintain and improve readability.
Would you mind to test it (or your LLM) and check whether the issue is now fixed?

## comment 7676368626 by faycalbaklouti (ours), 2026-12-13T16:55:45Z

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

Full traces of the runs above (verbatim; only lab host names removed):

[[FOLD: main 2ea93b74 (qubes-dnshole.xen 59ae6ee6...), deny mode and <code>--pass=true</code> | 22655 chars, 228 lines]]

[[FOLD: #14 db3cdc8d (qubes-dnshole.xen ecd2a971...), deny mode and <code>--pass=true</code> | 19944 chars, 195 lines]]

Full record with commands, versions, raw logs and packet captures: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/08047201c706a216017d33145d4b82902788787a/proofs/palainp__qubes-mirage-dnshole__14/README.md

Written with AI assistance.

