I also have a smaller version of the DNS part, if you prefer it. It leaves the DNS block in `handle_private` where it is and only skips the NAT lookup for packets to `dns0`/`dns1`, so every packet to the resolvers goes through the DNS check, on any port, including packets of a flow already in the NAT table. `nat_and_forward` reuses an existing NAT entry instead of failing to add a second one (that's what a client reusing its DNS source port hits). TCP is untouched: it goes through the same decode-or-drop path as on `main`. The anti-spoofing hunk is the same as now. The DNS change is +15/-7 lines in `unikernel.ml`, with no re-indent of the DNS block:

<details><summary>DNS part of the diff against main</summary>

```diff
diff --git a/unikernel.ml b/unikernel.ml
index 28a4a4e..4248290 100644
--- a/unikernel.ml
+++ b/unikernel.ml
@@ -299,9 +299,12 @@ module Main (KV : Mirage_kv.RO) = struct
   (* Add the packet to the NAT table, and forward uplink it afterward *)
   let nat_and_forward t packet =
     match
-      Mirage_nat_lru.add t.table packet t.uplink.ip
-        (fun () -> Some (Randomconv.int16 Mirage_crypto_rng.generate))
-        `NAT
+      (* the flow may already be known, e.g. a client reusing its DNS socket *)
+      if Result.is_ok (Mirage_nat_lru.translate t.table packet) then Ok ()
+      else
+        Mirage_nat_lru.add t.table packet t.uplink.ip
+          (fun () -> Some (Randomconv.int16 Mirage_crypto_rng.generate))
+          `NAT
     with
     | Error err ->
         Logs.warn (fun m ->
@@ -317,15 +320,20 @@ module Main (KV : Mirage_kv.RO) = struct
   let handle_private t primary_t vif packet =
     let _ = Qubes.Misc.check_memory ~fraction:20 () in
     (* TODO: do something when Memory_critical is returned *)
-    match Mirage_nat_lru.translate t.table packet with
+    let (`IPv4 (hdr, payload)) = packet in
+    let dns0, dns1 = t.dns in
+    (* packets to the resolvers are always inspected, even on a known flow *)
+    match
+      if compare dns0 hdr.Ipv4_packet.dst || compare dns1 hdr.Ipv4_packet.dst
+      then Error `Untranslated
+      else Mirage_nat_lru.translate t.table packet
+    with
     | Ok packet -> to_upstream t packet
     | Error `TTL_exceeded ->
         Logs.warn (fun m -> m "TTL exceeded");
         Lwt.return_unit
     | Error `Untranslated ->
-        (* A new flow packet *)
-        let (`IPv4 (hdr, payload)) = packet in
-        let dns0, dns1 = t.dns in
+        (* A new flow, or a packet to the resolvers *)
         (* Let's check if we have a DNS packet, otherwise forward it upstream *)
         if compare dns0 hdr.Ipv4_packet.dst || compare dns1 hdr.Ipv4_packet.dst
         then
```

</details>

The trade-off: a packet on a new non-DNS flow is looked up in the NAT table twice (once in `handle_private`, once in `nat_and_forward`).

I ran it on bare-metal Qubes 4.3.2 with the same probes as before. A blocked name sent from a reused UDP source port gets `127.0.0.1` (on `main` it gets the real address), non-DNS UDP and TCP to the resolvers are dropped as on `main`, spoofed packets are dropped, and ping and HTTP still work. Logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0017c2be7d4b197ffffd770ff8ef942de654af20/proofs/palainp__qubes-mirage-dnshole__13-mv2/README.md

Which do you prefer, the current branch or this one? If this one, I'll replace the branch with it (the code commit plus a hash update).

Written with AI assistance.
