# palainp's question on mirage/qubes-mirage-firewall#244 about the last point of #239

palainp asked: "It seems the issue would be that a client may not received a dns reply (and another will), so it can disclose a dns request from a client to another with a very low probability. Right?"

Short answer: close, but the leak goes the other way. A DNS reply can't move from one client to another. What can reach a client, when its DNS flow and the firewall's own lookup use the same external port, is a late reply to the firewall's lookup; meanwhile that client's own reply can be swallowed by the firewall's resolver. Very low probability is right.

Evidence tier: harness. A small OCaml program linked against the real mirage-nat 3.1.0 from the
duniverse of the current-main firewall build (commit 80bdb884), built and run with the same opam switch as the
unikernel (podman image built from the project's Dockerfile). It is not a live run.

It reproduces the call `My_nat.free_udp_port` makes (`my_nat.ml`, ``Nat.is_port_free t.table `Udp ~src ~dst ~src_port ~dst_port``,
with `~src:our_ip ~dst:<resolver> ~dst_port:53` from `my_dns.ml`) while a client qube's DNS flow to the same resolver
already holds that external port, and shows where a reply on that port goes once the firewall's resolver no longer
owns it.

Output (verbatim from `logs/nat-harness.log`):

```text
1. client A 10.137.0.5:40000 -> 10.139.1.1:53, NAT picks external port 50000: Ok
2. is_port_free with the tuple My_nat.free_udp_port passes (src=10.137.0.4 dst=10.139.1.1 50000->53): true
3. is_port_free with the reply tuple the NAT table uses (src=10.139.1.1 dst=10.137.0.4 53->50000): false
4. a reply 10.139.1.1:53 -> 10.137.0.4:50000 that is not taken by the firewall's resolver is translated to 10.137.0.5:40000
5. client B 10.137.0.6:40001 -> 10.139.1.1:53, port generator always returns 50000: Error Overlap
```

Reading of the code around it (main 80bdb884 and #244 head 60482a73):
- `mirage-nat` stores a NAT flow under the request key `(client, dst, client_port -> dst_port)` and the reply key
  `(dst, our_ip, dst_port -> xl_port)` (`nat_rewrite.ml`, `add_mapping`). Nothing is stored under
  `(our_ip, dst, xl_port -> 53)`, so line 2 is `true` while the port is in use.
- `Dispatcher.uplink_listen` (and, with #244, the new branch in `client_handle_ipv4` for the OpenBSD-like gateway)
  hands every UDP packet whose destination port is in `My_nat.dns_port` to the firewall's resolver before NAT.
  While the firewall's lookup runs, a reply meant for the client on that port goes to `My_dns.read`, which drops it
  because its DNS ID matches no pending request. The client sees a timeout.
- `My_dns.send_recv` releases the port (`evict`) when the lookup ends: answer or the 5 s default timeout of
  `Dns_client.create`. A reply to the firewall's query that arrives after that goes through NAT (line 4) to the
  client holding the port.
- A reply can't move from one client to another: line 5, mirage-nat refuses a second flow with the same reply key.
- Only client UDP flows to the same resolver on port 53 can collide. With the default `--nat-table-size` 5000, the UDP
  table holds at most 625 entries (`My_nat.create`), against about 64,500 ports from `pick_port`.

Files: `harness/nat-harness.sh` (build and run), `harness/nat-t.ml` (harness), `harness/nat-dune`, `harness/logs/nat-harness.log`.

Not run live: a live reproduction would need a client holding hundreds of DNS flows to the resolver plus a resolver that answers after the 5 s timeout.
