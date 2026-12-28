
set -euo pipefail
eval $(opam env)
mkdir -p /tmp/verify
cp /src/fw_utils.ml /src/packet.mli /src/packet.ml /src/my_nat.mli /src/my_nat.ml /src/client_eth.mli /src/client_eth.ml /src/rules.ml /tmp/verify/

opam install -y mirage-nat.3.1.0 pf-qubes.0.1.2 mirage-crypto-rng-lwt arp ethernet lwt randomconv 2>&1 | tail -n 10

cat > /tmp/verify/qubes.ml <<'EOF'
module DB = struct
  module KeyMap = Map.Make (String)
end
EOF

cat > /tmp/verify/dao.ml <<'EOF'
type network_config = {
  from_cmdline : bool;
  netvm_ip : Ipaddr.V4.t;
  our_ip : Ipaddr.V4.t;
  dns : Ipaddr.V4.t;
  dns2 : Ipaddr.V4.t;
}
EOF

cat > /tmp/verify/dune-project <<'EOF'
(lang dune 3.0)
EOF

cat > /tmp/verify/dune <<'EOF'
(executable
 (name verify_neon)
 (libraries
  lwt
  lwt.unix
  logs
  fmt
  cstruct
  ipaddr
  macaddr
  ethernet
  arp
  tcpip
  tcpip.ipv4
  tcpip.icmpv4
  tcpip.udp
  tcpip.tcp
  mirage-nat
  pf-qubes
  domain-name
  mirage-crypto-rng
  mirage-crypto-rng.unix
  randomconv))
EOF

cat > /tmp/verify/verify_neon.ml <<'EOF'
open Lwt.Infix

let ip4 = Ipaddr.V4.of_string_exn
let mac = Macaddr.of_string_exn

class mock_client ~domid ~my_ip ~other_ip ~my_mac ~other_mac ~rule_strs :
  Fw_utils.client_link =
  let parsed_rules =
    List.mapi
      (fun i s ->
        match Pf_qubes.Parse_qubes.parse_qubes ~number:i s with
        | Ok r -> r
        | Error e -> failwith ("rule parse error: " ^ e))
      rule_strs
  in
  object
    method my_mac = my_mac
    method other_mac = other_mac
    method max_frame_size = 1514
    method mtu = 1500
    method my_ip = my_ip
    method other_ip = other_ip
    method log_header = Printf.sprintf "dom%d:%s" domid (Ipaddr.V4.to_string other_ip)
    method get_rules = parsed_rules
    method set_rules _ = ()
    method writev ?size:_ _proto _fill = Lwt.return_unit
  end

let dummy_dns_client _name =
  Lwt.return (Error (`Msg "no external DNS lookup expected"))

let roundtrip_wire pkt =
  let raw = List.hd (Result.get_ok (Nat_packet.to_cstruct pkt)) in
  let cache = Fragments.Cache.empty (64 * 1024) in
  match Nat_packet.of_ipv4_packet cache ~now:1L raw with
  | _, Ok (Some parsed) -> parsed
  | _ -> failwith "Nat_packet.of_ipv4_packet failed to parse wire packet"

let check_transmit_marshal pkt =
  let buf = Cstruct.create 1500 in
  match Nat_packet.into_cstruct pkt buf with
  | Ok (n, frags) ->
      assert (frags = []);
      let wire = Cstruct.sub buf 0 n in
      let cache = Fragments.Cache.empty (64 * 1024) in
      (match Nat_packet.of_ipv4_packet cache ~now:2L wire with
       | _, Ok (Some reparsed) -> (n, reparsed)
       | _ -> failwith "re-parse after into_cstruct failed")
  | Error e ->
      failwith (Fmt.str "into_cstruct failed: %a" Nat_packet.pp_error e)

let contains_sub haystack needle =
  let hlen = String.length haystack and nlen = String.length needle in
  let rec loop i =
    if i + nlen > hlen then false
    else if String.sub haystack i nlen = needle then true
    else loop (i + 1)
  in
  loop 0

let run () =
  Mirage_crypto_rng_unix.use_default ();
  let fw_ip = ip4 "10.137.0.5" in
  let netvm_ip = ip4 "10.137.0.4" in
  let dns1 = ip4 "10.139.1.1" in
  let dns2 = ip4 "10.139.1.2" in
  let client_a_ip = ip4 "10.137.0.20" in
  let client_b_ip = ip4 "10.137.0.21" in
  let client_c_ip = ip4 "10.137.0.22" in
  let client_d_ip = ip4 "10.137.0.23" in
  let ext_ip = ip4 "93.184.216.34" in
  let fw_mac = mac "fe:ff:ff:ff:ff:ff" in
  let client_mac = mac "00:16:3e:5e:6c:00" in

  let config : Dao.network_config =
    { from_cmdline = false; netvm_ip; our_ip = fw_ip; dns = dns1; dns2 }
  in
  Client_eth.create config >>= fun clients ->
  let client_a = new mock_client ~domid:10 ~my_ip:fw_ip ~other_ip:client_a_ip ~my_mac:fw_mac ~other_mac:client_mac ~rule_strs:[ "action=accept" ] in
  let client_b = new mock_client ~domid:11 ~my_ip:fw_ip ~other_ip:client_b_ip ~my_mac:fw_mac ~other_mac:client_mac ~rule_strs:[ "action=drop" ] in
  let client_c = new mock_client ~domid:12 ~my_ip:fw_ip ~other_ip:client_c_ip ~my_mac:fw_mac ~other_mac:client_mac ~rule_strs:[ "action=drop" ] in
  let client_d = new mock_client ~domid:13 ~my_ip:fw_ip ~other_ip:client_d_ip ~my_mac:fw_mac ~other_mac:client_mac ~rule_strs:[ "action=accept" ] in
  let client_e_blocked_b = new mock_client ~domid:14 ~my_ip:fw_ip ~other_ip:(ip4 "10.137.0.24") ~my_mac:fw_mac ~other_mac:client_mac ~rule_strs:[ "action=drop dst4=10.137.0.21/32"; "action=accept" ] in
  Client_eth.add_client clients client_a >>= fun () ->
  Client_eth.add_client clients client_b >>= fun () ->
  Client_eth.add_client clients client_c >>= fun () ->
  Client_eth.add_client clients client_d >>= fun () ->
  Client_eth.add_client clients client_e_blocked_b >>= fun () ->

  (* PART 1: ARP + Rules.from_client TCP/UDP/ICMP *)
  let arp_a = Client_eth.ARP.create ~net:clients client_a in
  let arp_req = {
    Arp_packet.operation = Arp_packet.Request;
    source_mac = client_mac; source_ip = client_a_ip;
    target_mac = mac "00:00:00:00:00:00"; target_ip = client_b_ip;
  } in
  (match Client_eth.ARP.input arp_a arp_req with
   | Some rep ->
       assert (Ipaddr.V4.compare rep.source_ip client_b_ip = 0);
       assert (Macaddr.compare rep.source_mac fw_mac = 0);
       Printf.printf "[P1-ARP] PASS: ARP who-has %s -> Reply %s\n"
         (Ipaddr.V4.to_string client_b_ip) (Macaddr.to_string rep.source_mac)
   | None -> failwith "P1-ARP failed");

  let dst_b = match Client_eth.classify clients (Ipaddr.V4 client_b_ip) with
    | `Client l -> (`Client l :> Packet.host)
    | _ -> failwith "expected `Client" in
  let mk_ip src dst proto = { Ipv4_packet.src; dst; id = 1; off = 0; ttl = 64; proto; options = Cstruct.empty } in
  let tcp_syn_443 = {
    Tcp.Tcp_packet.urg=false; ack=false; psh=false; rst=false; syn=true; fin=false;
    window=64240; options=[]; sequence=Tcp.Sequence.of_int32 1000l; ack_number=Tcp.Sequence.zero;
    src_port=50000; dst_port=443;
  } in
  let udp_hdr = { Udp_packet.src_port=40000; dst_port=50000 } in
  let icmp_echo = { Icmpv4_packet.code=0; ty=Icmpv4_wire.Echo_request; subheader=Icmpv4_packet.Id_and_seq (0x1234, 1) } in

  let check_from_client label sender transport proto =
    let pkt : ([ `Client of Fw_utils.client_link ], Packet.host) Packet.t = {
      ipv4_header = mk_ip sender#other_ip client_b_ip proto;
      transport_header = transport;
      transport_payload = Cstruct.of_string "hello";
      src = `Client sender;
      dst = dst_b;
    } in
    Rules.from_client dummy_dns_client [dns1; dns2] pkt >|= fun v ->
    match v with
    | `Accept -> Printf.printf "[P1-%s] `Accept\n" label; `Accept
    | `Drop r -> Printf.printf "[P1-%s] `Drop (%s)\n" label r; `Drop r
    | _ -> Printf.printf "[P1-%s] other\n" label; `Other
  in
  check_from_client "A->B-TCP" client_a (`TCP tcp_syn_443) 6 >>= fun v1 -> assert (v1 = `Accept);
  check_from_client "A->B-UDP" client_a (`UDP udp_hdr) 17 >>= fun v2 -> assert (v2 = `Accept);
  check_from_client "A->B-ICMP" client_a (`ICMP icmp_echo) 1 >>= fun v3 -> assert (v3 = `Accept);
  check_from_client "C(drop)->B-TCP" client_c (`TCP tcp_syn_443) 6 >>= fun v4 -> (match v4 with `Drop _ -> () | _ -> failwith "expected drop");
  check_from_client "E(drop-B)->B-TCP" client_e_blocked_b (`TCP tcp_syn_443) 6 >>= fun v5 -> (match v5 with `Drop _ -> () | _ -> failwith "expected drop");

  (* PART 2: Wire-level My_nat.translate cross-client ICMPv4 error from action=drop Client C *)
  let nat = My_nat.create ~max_entries:5000 in

  (* 2A: TCP flow *)
  let d_tcp_orig = `IPv4 (mk_ip client_d_ip ext_ip 6, `TCP (tcp_syn_443, Cstruct.of_string "NEON-EXFIL-TCP-ACTION-DROP!!")) in
  let xl_tcp_port, xl_tcp_wire =
    match My_nat.add_nat_rule_and_translate nat ~xl_host:fw_ip `NAT d_tcp_orig with
    | Ok (`IPv4 (_, `TCP (t, _)) as xlp) ->
        (t.src_port, List.hd (Result.get_ok (Nat_packet.to_cstruct xlp)))
    | _ -> failwith "TCP NAT add failed"
  in
  let c_icmp_tcp_raw =
    let icmp_hdr = { Icmpv4_packet.code=4; ty=Icmpv4_wire.Destination_unreachable; subheader=Icmpv4_packet.Next_hop_mtu 68 } in
    roundtrip_wire (`IPv4 (mk_ip client_c_ip (ip4 "1.1.1.1") 1, `ICMP (icmp_hdr, xl_tcp_wire)))
  in
  (match My_nat.translate nat c_icmp_tcp_raw with
   | Some (`IPv4 (oip, `ICMP (_, payload)) as translated) ->
       let (n, reparsed) = check_transmit_marshal translated in
       assert (Ipaddr.V4.compare oip.src client_c_ip = 0);
       assert (Ipaddr.V4.compare oip.dst client_d_ip = 0);
       assert (oip.ttl = 63);
       assert (Option.is_some (Client_eth.lookup clients oip.dst));
       let inner_ip, off = Result.get_ok (Ipv4_packet.Unmarshal.header_of_cstruct payload) in
       let inner_l4 = Cstruct.shift payload off in
       assert (Ipaddr.V4.compare inner_ip.src client_d_ip = 0);
       assert (Ipaddr.V4.compare inner_ip.dst ext_ip = 0);
       assert (Tcp.Tcp_wire.get_src_port inner_l4 = 50000);
       assert (Tcp.Tcp_wire.get_dst_port inner_l4 = 443);
       let payload_str = Cstruct.to_string payload in
       assert (contains_sub payload_str "NEON-EXFIL-TCP-ACTION-DROP!!");
       let _ = reparsed in
       Printf.printf "[P2-TCP] CONFIRMED wire-level: C(drop)->1.1.1.1 (xl_port=%d) rewritten to outer_dst=%s (Client D VIF), inner=%s:50000->%s:443, marshaled=%dB, covert_marker=INTACT\n"
         xl_tcp_port (Ipaddr.V4.to_string oip.dst) (Ipaddr.V4.to_string inner_ip.src) (Ipaddr.V4.to_string inner_ip.dst) n
   | _ -> failwith "P2-TCP translate failed");

  (* 2B: UDP flow + 4 ICMP error types *)
  let d_udp_orig = `IPv4 (mk_ip client_d_ip ext_ip 17, `UDP ({ Udp_packet.src_port=41234; dst_port=443 }, Cstruct.of_string "NEON-EXFIL-UDP-DROP!")) in
  let xl_udp_port, xl_udp_wire =
    match My_nat.add_nat_rule_and_translate nat ~xl_host:fw_ip `NAT d_udp_orig with
    | Ok (`IPv4 (_, `UDP (u, _)) as xlp) ->
        (u.src_port, List.hd (Result.get_ok (Nat_packet.to_cstruct xlp)))
    | _ -> failwith "UDP NAT add failed"
  in
  let err_types = [
    ("DestUnreach-Port", { Icmpv4_packet.code=3; ty=Icmpv4_wire.Destination_unreachable; subheader=Icmpv4_packet.Unused });
    ("TimeExceeded",     { Icmpv4_packet.code=0; ty=Icmpv4_wire.Time_exceeded; subheader=Icmpv4_packet.Unused });
    ("ParamProblem",     { Icmpv4_packet.code=0; ty=Icmpv4_wire.Parameter_problem; subheader=Icmpv4_packet.Pointer 8 });
    ("Redirect",         { Icmpv4_packet.code=1; ty=Icmpv4_wire.Redirect; subheader=Icmpv4_packet.Unused });
  ] in
  List.iter (fun (name, hdr) ->
    let wire_pkt = roundtrip_wire (`IPv4 (mk_ip client_c_ip fw_ip 1, `ICMP (hdr, xl_udp_wire))) in
    match My_nat.translate nat wire_pkt with
    | Some (`IPv4 (oip, `ICMP (_, payload)) as tr) ->
        let (n, _) = check_transmit_marshal tr in
        assert (Ipaddr.V4.compare oip.dst client_d_ip = 0);
        assert (contains_sub (Cstruct.to_string payload) "NEON-EXFIL-UDP-DROP!");
        Printf.printf "[P2-UDP-%s] CONFIRMED wire-level: xl_port=%d -> outer_dst=%s, marshaled=%dB, marker=INTACT\n"
          name xl_udp_port (Ipaddr.V4.to_string oip.dst) n
    | _ -> failwith ("P2-UDP failed for " ^ name)
  ) err_types;

  (* 2C: ICMP Echo flow *)
  let d_icmp_orig = `IPv4 (mk_ip client_d_ip ext_ip 1, `ICMP (icmp_echo, Cstruct.of_string "NEON-EXFIL-ICMP!")) in
  let xl_icmp_id, xl_icmp_wire =
    match My_nat.add_nat_rule_and_translate nat ~xl_host:fw_ip `NAT d_icmp_orig with
    | Ok (`IPv4 (_, `ICMP (h, _)) as xlp) ->
        let id = match h.subheader with Icmpv4_packet.Id_and_seq (id, _) -> id | _ -> failwith "no id" in
        (id, List.hd (Result.get_ok (Nat_packet.to_cstruct xlp)))
    | _ -> failwith "ICMP NAT add failed"
  in
  let c_icmp_icmp = roundtrip_wire (`IPv4 (mk_ip client_c_ip fw_ip 1, `ICMP ({ Icmpv4_packet.code=0; ty=Icmpv4_wire.Time_exceeded; subheader=Icmpv4_packet.Unused }, xl_icmp_wire))) in
  (match My_nat.translate nat c_icmp_icmp with
   | Some (`IPv4 (oip, `ICMP (_, payload)) as tr) ->
       let (n, _) = check_transmit_marshal tr in
       assert (Ipaddr.V4.compare oip.dst client_d_ip = 0);
       let inner_ip, off = Result.get_ok (Ipv4_packet.Unmarshal.header_of_cstruct payload) in
       let inner_l4 = Cstruct.shift payload off in
       assert (Ipaddr.V4.compare inner_ip.src client_d_ip = 0);
       assert (Cstruct.BE.get_uint16 inner_l4 4 = 0x1234);
       Printf.printf "[P2-ICMP] CONFIRMED wire-level: xl_id=0x%04x -> outer_dst=%s, inner_id=0x%04x, marshaled=%dB\n"
         xl_icmp_id (Ipaddr.V4.to_string oip.dst) (Cstruct.BE.get_uint16 inner_l4 4) n
   | _ -> failwith "P2-ICMP failed");

  (* 2D: request_mapping reverse direction check *)
  let rev_inner_wire =
    List.hd (Result.get_ok (Nat_packet.to_cstruct
      (`IPv4 (mk_ip ext_ip client_d_ip 17, `UDP ({ Udp_packet.src_port=443; dst_port=41234 }, Cstruct.of_string "REV-REQ-MAP!")))))
  in
  let c_icmp_rev = roundtrip_wire (`IPv4 (mk_ip client_c_ip fw_ip 1, `ICMP ({ Icmpv4_packet.code=3; ty=Icmpv4_wire.Destination_unreachable; subheader=Icmpv4_packet.Unused }, rev_inner_wire))) in
  (match My_nat.translate nat c_icmp_rev with
   | Some (`IPv4 (oip, _)) ->
       Printf.printf "[P2-REQMAP] CONFIRMED extra direction: C(drop) matched request_mapping -> outer_src=%s (un-NATted!) outer_dst=%s (uplink, dropped by sys-net qubes-antispoof)\n"
         (Ipaddr.V4.to_string oip.src) (Ipaddr.V4.to_string oip.dst)
   | None ->
       Printf.printf "[P2-REQMAP] Did not match request_mapping\n");

  (* 2E: Negative check - wrong xl_port *)
  let wrong_port_wire =
    List.hd (Result.get_ok (Nat_packet.to_cstruct
      (`IPv4 (mk_ip fw_ip ext_ip 17, `UDP ({ Udp_packet.src_port=(if xl_udp_port = 65534 then 1024 else xl_udp_port + 1); dst_port=443 }, Cstruct.of_string "MISS")))))
  in
  let c_icmp_miss = roundtrip_wire (`IPv4 (mk_ip client_c_ip fw_ip 1, `ICMP ({ Icmpv4_packet.code=3; ty=Icmpv4_wire.Destination_unreachable; subheader=Icmpv4_packet.Unused }, wrong_port_wire))) in
  (match My_nat.translate nat c_icmp_miss with
   | None -> Printf.printf "[P2-NEG] PASS: wrong xl_port returns None (falls through to Rules.from_client -> Drop)\n"
   | Some _ -> failwith "unexpected match for wrong xl_port");

  Lwt.return_unit

let () = Lwt_main.run (run ())
EOF

cd /tmp/verify
dune exec ./verify_neon.exe
