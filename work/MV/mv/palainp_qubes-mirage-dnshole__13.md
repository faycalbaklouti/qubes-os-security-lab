# palainp/qubes-mirage-dnshole#13 (anti-spoofing + DNS check before NAT lookup) — maintainer-view pre-review

Base read: `main@2ea93b74`, `unikernel.ml` (693 lines: `nat_and_forward`, `translate`, `handle_private`,
`add_vif`), mirage-nat `Mirage_nat_lru` (`insert` returns `` `Overlap `` when one side of a mapping already
exists). PR head `7781c7e8` (2 commits). palainp reviewed `880c609f` at 10:05Z (keep the TODO; no behaviour
change on non-53 ports; anti-spoofing "fine"). We pushed `7781c7e8` and replied at 13:29Z, including an open
question to him about the TCP path. He has not answered yet.

## Verdict: simplify (in the next revision, after palainp answers; no push before then)

## Reasoning

Anti-spoofing hunk in `add_vif`: right place (per-VIF ingress, the one spot where the client's assigned IP
is known), small, and the maintainer already approved it. Keep it.

DNS-before-NAT: the fix is right in substance (inspect every packet to the resolvers, not only new flows),
and `7781c7e8` fixed the port-53 regression palainp flagged. The shape is the problem, from a maintainer's
seat:

- The diff is a 128 -> 111 line rewrite of `handle_private`. Most of it is the DNS block moving out one
  indentation level. A reviewer has to diff it by eye to confirm the allow/deny logic, notification and
  reply building are unchanged. This is the "lot of code lines focused on the issue" pattern palainp described.
- It changes TCP behaviour (explicit drop + warning, and deletes the TCP reply-encoding branch). That was not
  asked for and is not needed for the issue. On `main` a TCP SYN to a resolver fails DNS decode and is dropped,
  so a reorder alone keeps TCP exactly as it is. Whether to remove the dead TCP branch is the maintainer's
  decision (we already asked him); it should not ride along.
- The new `forward_via_nat` helper is needed for one reason: once an allowed query is re-inspected, its flow may
  already be in the NAT table, and `Mirage_nat_lru.add` would return `` `Overlap ``. That need is real.

A smaller patch gets the same effect without moving the DNS block and without touching TCP:

```diff
   let nat_and_forward t packet =
+    (* the flow may already be known, e.g. a client reusing its DNS socket *)
+    match translate t packet with
+    | Some packet -> to_upstream t packet
+    | None -> (
     match
       Mirage_nat_lru.add t.table packet t.uplink.ip
 ...
-        | None -> Lwt.return_unit)
+        | None -> Lwt.return_unit))

   (* clients packets to upstream *)
   let handle_private t primary_t vif packet =
     let _ = Qubes.Misc.check_memory ~fraction:20 () in
     (* TODO: do something when Memory_critical is returned *)
-    match Mirage_nat_lru.translate t.table packet with
+    let (`IPv4 (hdr, _)) = packet in
+    let dns0, dns1 = t.dns in
+    (* packets to the resolvers are always inspected, even on a known flow *)
+    match
+      if compare dns0 hdr.Ipv4_packet.dst || compare dns1 hdr.Ipv4_packet.dst
+      then Error `Untranslated
+      else Mirage_nat_lru.translate t.table packet
+    with
     | Ok packet -> to_upstream t packet
```

(ocamlformat will re-indent the `Mirage_nat_lru.add` match inside `nat_and_forward`, about 12 lines, still far
less than moving the DNS block. The `(* A new flow packet *)` comment should become "a new flow, or a packet to
the resolvers".)

Trade-offs to state honestly: non-DNS new flows call `translate` twice (once in `handle_private`, once in
`nat_and_forward`); that is a hash lookup and a debug log. A TTL-exceeded packet to a resolver goes to
`nat_and_forward` instead of being dropped up front; `translate` logs and returns `None`, then `add` runs. If the
maintainer dislikes that, keep the PR's dedicated `forward_via_nat` used only from the DNS arm; the key point is
leaving the DNS block where it is.

Whether this is worth a third shape: palainp has seen two revisions in one day and said our fast pushes made him
doubt his own review distance. The current branch works and is tested. So: do not push on our own initiative.
In the next reply (after he answers the TCP question, and at least a day after his review) offer the smaller
diff as an option and let him choose. If he is happy with `7781c7e8` apart from TCP, only restore the TCP path.

Other notes: the hairpin check (`dst = client's own IP`) is extra relative to #12 but small, mirrors
qubes-mirage-firewall, and was not objected to. The second commit mixes review feedback, ocamlformat and the hash;
offer to squash at merge time, do not force-push for it now.

## Questions for the maintainer

1. TCP to the resolver IPs: keep the `main` decode path as it is (a SYN never decodes, so it's dropped anyway),
   or drop TCP explicitly and remove the unused TCP reply branch? (Already asked in our 13:29Z reply; wait for it.)
2. Would you prefer a smaller diff that leaves the DNS block in place and only skips the NAT lookup for packets to
   the resolvers (NAT lookup moved into `nat_and_forward`), over the current reorganised `handle_private`?
3. Squash the two commits before merge?
