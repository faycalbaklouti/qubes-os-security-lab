(* MV2-T harness: what My_nat.free_udp_port's check sees when a client's DNS
   flow already holds an external port (qubes-mirage-firewall main 80bdb884,
   mirage-nat 3.1.0 from the same build's duniverse). *)
let ip = Ipaddr.V4.of_string_exn
let our_ip = ip "10.137.0.4" (* firewall address towards its netvm *)
let client_a = ip "10.137.0.5"
let client_b = ip "10.137.0.6"
let dns = ip "10.139.1.1"

let udp ~src ~dst ~src_port ~dst_port =
  let h =
    { Ipv4_packet.src; dst; id = 0; off = 0; ttl = 64;
      proto = Ipv4_packet.Marshal.protocol_to_int `UDP; options = Cstruct.empty }
  in
  `IPv4 (h, `UDP ({ Udp_packet.src_port; dst_port }, Cstruct.of_string "q"))

let pp_res = function Ok () -> "Ok" | Error `Overlap -> "Error Overlap" | Error `Cannot_NAT -> "Error Cannot_NAT"

let () =
  (* same sizes as My_nat.create ~max_entries:5000 (the default --nat-table-size) *)
  let t = Mirage_nat_lru.empty ~tcp_size:4375 ~udp_size:625 ~icmp_size:100 in
  let qa = udp ~src:client_a ~dst:dns ~src_port:40000 ~dst_port:53 in
  Printf.printf "1. client A 10.137.0.5:40000 -> 10.139.1.1:53, NAT picks external port 50000: %s\n"
    (pp_res (Mirage_nat_lru.add t qa our_ip (fun () -> Some 50000) `NAT));
  Printf.printf "2. is_port_free with the tuple My_nat.free_udp_port passes (src=10.137.0.4 dst=10.139.1.1 50000->53): %b\n"
    (Mirage_nat_lru.is_port_free t `Udp ~src:our_ip ~dst:dns ~src_port:50000 ~dst_port:53);
  Printf.printf "3. is_port_free with the reply tuple the NAT table uses (src=10.139.1.1 dst=10.137.0.4 53->50000): %b\n"
    (Mirage_nat_lru.is_port_free t `Udp ~src:dns ~dst:our_ip ~src_port:53 ~dst_port:50000);
  let reply = udp ~src:dns ~dst:our_ip ~src_port:53 ~dst_port:50000 in
  (match Mirage_nat_lru.translate t reply with
   | Ok (`IPv4 (h, `UDP (u, _))) ->
     Printf.printf "4. a reply 10.139.1.1:53 -> 10.137.0.4:50000 that is not taken by the firewall's resolver is translated to %s:%d\n"
       (Ipaddr.V4.to_string h.Ipv4_packet.dst) u.Udp_packet.dst_port
   | Ok _ -> print_endline "4. translated to something else"
   | Error _ -> print_endline "4. reply not translated");
  let qb = udp ~src:client_b ~dst:dns ~src_port:40001 ~dst_port:53 in
  Printf.printf "5. client B 10.137.0.6:40001 -> 10.139.1.1:53, port generator always returns 50000: %s\n"
    (pp_res (Mirage_nat_lru.add t qb our_ip (fun () -> Some 50000) `NAT))
