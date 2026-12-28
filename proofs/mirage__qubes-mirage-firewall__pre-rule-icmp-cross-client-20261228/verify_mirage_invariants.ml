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

let run_tests () =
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

  let config : Dao.network_config =
    { from_cmdline = false; netvm_ip; our_ip = fw_ip; dns = dns1; dns2 }
  in
  Client_eth.create config >>= fun clients ->
  let fw_mac = mac "fe:ff:ff:ff:ff:ff" in
  let client_mac = mac "00:16:3e:5e:6c:00" in

  let client_a_default_accept =
    new mock_client
      ~domid:10 ~my_ip:fw_ip ~other_ip:client_a_ip ~my_mac:fw_mac
      ~other_mac:client_mac ~rule_strs:[ "action=accept" ]
  in
  let client_b_drop_all =
    new mock_client
      ~domid:11 ~my_ip:fw_ip ~other_ip:client_b_ip ~my_mac:fw_mac
      ~other_mac:client_mac ~rule_strs:[ "action=drop" ]
  in
  let client_c_drop_all =
    new mock_client
      ~domid:12 ~my_ip:fw_ip ~other_ip:client_c_ip ~my_mac:fw_mac
      ~other_mac:client_mac ~rule_strs:[ "action=drop" ]
  in
  let client_d_default_accept =
    new mock_client
      ~domid:13 ~my_ip:fw_ip ~other_ip:client_d_ip ~my_mac:fw_mac
      ~other_mac:client_mac ~rule_strs:[ "action=accept" ]
  in

  Client_eth.add_client clients client_a_default_accept >>= fun () ->
  Client_eth.add_client clients client_b_drop_all >>= fun () ->
  Client_eth.add_client clients client_c_drop_all >>= fun () ->
  Client_eth.add_client clients client_d_default_accept >>= fun () ->

  let fixed_arp_a = Client_eth.ARP.create ~net:clients client_a_default_accept in
  let arp_req =
    {
      Arp_packet.operation = Arp_packet.Request;
      source_mac = client_mac;
      source_ip = client_a_ip;
      target_mac = mac "00:00:00:00:00:00";
      target_ip = client_b_ip;
    }
  in
  (match Client_eth.ARP.input fixed_arp_a arp_req with
  | Some reply ->
      assert (Ipaddr.V4.compare reply.Arp_packet.source_ip client_b_ip = 0);
      assert (Macaddr.compare reply.Arp_packet.source_mac fw_mac = 0);
      Printf.printf
        "[CHECK 1a] Client_eth.ARP.input replies to ARP who-has %s with firewall MAC %s\n"
        (Ipaddr.V4.to_string client_b_ip)
        (Macaddr.to_string reply.Arp_packet.source_mac)
  | None -> failwith "expected ARP reply for sibling client IP");

  let dst_class =
    match Client_eth.classify clients (Ipaddr.V4 client_b_ip) with
    | `Client link ->
        assert (Ipaddr.V4.compare link#other_ip client_b_ip = 0);
        `Client link
    | _ -> failwith "expected `Client classification for sibling client IP"
  in
  let tcp_syn : Tcp.Tcp_packet.t =
    {
      urg = false;
      ack = false;
      psh = false;
      rst = false;
      syn = true;
      fin = false;
      window = 64240;
      options = [];
      sequence = Tcp.Sequence.of_int32 1000l;
      ack_number = Tcp.Sequence.zero;
      src_port = 50000;
      dst_port = 22;
    }
  in
  let ipv4_a_to_b : Ipv4_packet.t =
    {
      src = client_a_ip;
      dst = client_b_ip;
      id = 1;
      off = 0;
      ttl = 64;
      proto = 6;
      options = Cstruct.empty;
    }
  in
  let pkt_a_to_b : ([ `Client of Fw_utils.client_link ], Packet.host) Packet.t =
    {
      ipv4_header = ipv4_a_to_b;
      transport_header = `TCP tcp_syn;
      transport_payload = Cstruct.of_string "inter-client-test";
      src = `Client client_a_default_accept;
      dst = (dst_class :> Packet.host);
    }
  in
  Rules.from_client dummy_dns_client [ dns1; dns2 ] pkt_a_to_b
  >>= fun verdict ->
  (match verdict with
  | `Accept ->
      Printf.printf
        "[CHECK 1b] CONFIRMED: Rules.from_client returned `Accept (raw inter-client forwarding) for Client A (%s, default action=accept) -> Client B (%s, action=drop)\n"
        (Ipaddr.V4.to_string client_a_ip)
        (Ipaddr.V4.to_string client_b_ip)
  | _ -> failwith "expected `Accept from Rules.from_client on { dst = `Client _ }");

  let nat = My_nat.create ~max_entries:5000 in
  let client_d_syn =
    `IPv4
      ( {
          Ipv4_packet.src = client_d_ip;
          dst = ext_ip;
          id = 10;
          off = 0;
          ttl = 64;
          proto = 6;
          options = Cstruct.empty;
        },
        `TCP (tcp_syn, Cstruct.empty) )
  in
  let xl_port, translated_syn_raw =
    match My_nat.add_nat_rule_and_translate nat ~xl_host:fw_ip `NAT client_d_syn with
    | Ok (`IPv4 (xl_ip, `TCP (xl_tcp, _)) as xl_pkt) ->
        assert (Ipaddr.V4.compare xl_ip.src fw_ip = 0);
        let raw = List.hd (Result.get_ok (Nat_packet.to_cstruct xl_pkt)) in
        (xl_tcp.src_port, raw)
    | _ -> failwith "failed to add NAT entry for Client D"
  in
  Printf.printf
    "[CHECK 2a] Client D (%s:50000 -> %s:443) NATted via %s:%d\n"
    (Ipaddr.V4.to_string client_d_ip)
    (Ipaddr.V4.to_string ext_ip)
    (Ipaddr.V4.to_string fw_ip)
    xl_port;

  let icmp_err_hdr : Icmpv4_packet.t =
    {
      code = 4;
      ty = Icmpv4_wire.Destination_unreachable;
      subheader = Icmpv4_packet.Next_hop_mtu 1280;
    }
  in
  let icmp_from_blocked_client_c =
    `IPv4
      ( {
          Ipv4_packet.src = client_c_ip;
          dst = ext_ip;
          id = 99;
          off = 0;
          ttl = 64;
          proto = 1;
          options = Cstruct.empty;
        },
        `ICMP (icmp_err_hdr, translated_syn_raw) )
  in

  let pkt_c_for_rules :
      ([ `Client of Fw_utils.client_link ], Packet.host) Packet.t =
    {
      ipv4_header =
        {
          Ipv4_packet.src = client_c_ip;
          dst = ext_ip;
          id = 99;
          off = 0;
          ttl = 64;
          proto = 1;
          options = Cstruct.empty;
        };
      transport_header = `ICMP icmp_err_hdr;
      transport_payload = translated_syn_raw;
      src = `Client client_c_drop_all;
      dst = `External (Ipaddr.V4 ext_ip);
    }
  in
  Rules.from_client dummy_dns_client [ dns1; dns2 ] pkt_c_for_rules
  >>= fun c_rule_verdict ->
  (match c_rule_verdict with
  | `Drop reason ->
      Printf.printf
        "[CHECK 2b] Client C (%s) QubesDB ruleset denies outbound traffic (%s)\n"
        (Ipaddr.V4.to_string client_c_ip)
        reason
  | _ -> failwith "expected Client C ruleset to drop");

  (match My_nat.translate nat icmp_from_blocked_client_c with
  | Some (`IPv4 (translated_outer, `ICMP (_, translated_payload))) -> (
      assert (Ipaddr.V4.compare translated_outer.src client_c_ip = 0);
      assert (Ipaddr.V4.compare translated_outer.dst client_d_ip = 0);
      match Client_eth.lookup clients translated_outer.dst with
      | Some target_vif ->
          assert (Ipaddr.V4.compare target_vif#other_ip client_d_ip = 0);
          let inner_parsed, off =
            Result.get_ok (Ipv4_packet.Unmarshal.header_of_cstruct translated_payload)
          in
          let inner_sport =
            Tcp.Tcp_wire.get_src_port (Cstruct.shift translated_payload off)
          in
          assert (Ipaddr.V4.compare inner_parsed.src client_d_ip = 0);
          assert (inner_sport = 50000);
          Printf.printf
            "[CHECK 2c] CONFIRMED: Pre-rule My_nat.translate rewrote blocked Client C (%s, action=drop) ICMP error -> outer dst=%s (Client D VIF), inner=%s:%d->%s:443 (ct state related)\n"
            (Ipaddr.V4.to_string client_c_ip)
            (Ipaddr.V4.to_string translated_outer.dst)
            (Ipaddr.V4.to_string inner_parsed.src)
            inner_sport
            (Ipaddr.V4.to_string inner_parsed.dst)
      | None -> failwith "expected Client_eth.lookup to match Client D")
  | _ -> failwith "expected My_nat.translate to match Client D's NAT response entry");

  Printf.printf "ALL MIRAGE UNIT INVARIANT CHECKS COMPLETED DETERMINISTICALLY.\n";
  Lwt.return_unit

let () = Lwt_main.run (run_tests ())
