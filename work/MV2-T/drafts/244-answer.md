On your question about the last point of #239: close, but the leak goes the other way. A DNS reply can't reach a different client; what can reach a client is a reply to the firewall's own lookup.

`My_nat.free_udp_port` asks `Nat.is_port_free` about `our_ip:port -> resolver:53`, but mirage-nat stores a client's flow under the reply tuple `resolver:53 -> our_ip:port`. So the check passes even when a client's DNS flow to the same resolver already uses that port. While the firewall's lookup runs, `uplink_listen` (and the new branch in `client_handle_ipv4` here) hands every reply on that port to the resolver, and `My_dns.read` drops the client's reply because its DNS ID matches no pending query. That client just sees a timeout. When the lookup ends (answer, or the 5 s timeout), the port is released. A reply to the firewall's query that arrives later goes through NAT to the client holding the port, which then sees a `dsthost=` name, possibly from another qube's rules, and its address. A reply can't move from one client to another, because mirage-nat refuses a second flow with the same reply tuple.

So "very low probability" fits. Only client UDP flows to the same resolver on port 53 can collide, the UDP table holds at most 625 entries with the default `--nat-table-size`, and the leak also needs a reply that comes after the 5 s timeout. I checked the port check, the late-reply path and the refusal against the real mirage-nat 3.1.0 from this build (output below). I didn't try the collision live, since that needs a client holding hundreds of DNS flows and a resolver that answers late.

<details><summary>mirage-nat 3.1.0 check (harness built with this project's Dockerfile image, not a live run)</summary>

```text
1. client A 10.137.0.5:40000 -> 10.139.1.1:53, NAT picks external port 50000: Ok
2. is_port_free with the tuple My_nat.free_udp_port passes (src=10.137.0.4 dst=10.139.1.1 50000->53): true
3. is_port_free with the reply tuple the NAT table uses (src=10.139.1.1 dst=10.137.0.4 53->50000): false
4. a reply 10.139.1.1:53 -> 10.137.0.4:50000 that is not taken by the firewall's resolver is translated to 10.137.0.5:40000
5. client B 10.137.0.6:40001 -> 10.139.1.1:53, port generator always returns 50000: Error Overlap
```

</details>
