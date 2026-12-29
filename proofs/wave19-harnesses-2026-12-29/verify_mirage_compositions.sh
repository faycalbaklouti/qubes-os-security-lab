#!/usr/bin/env bash
set -euo pipefail

WORKDIR="./w19-1-net-whonix-mirage"
MIRAGE_REPO="./repos/qubes-mirage-firewall"

QDB_RULE1=$(python3 - <<'PY'
import sys
sys.path.insert(0, "./repos/qubes-core-admin")
import qubes.firewall as qfw

class DummyVM:
    firewall_conf = "firewall.xml"
    dir_path = "/nonexistent"

fw = qfw.Firewall(DummyVM(), load=False)
fw.rules = [
    qfw.Rule(None, action="drop", dsthost="2001:db8::/32"),
    qfw.Rule(None, action="accept"),
]
entries = fw.qdb_entries(addr_family=4)
assert "0000" not in entries and entries.get("0001") == "action=accept", entries
print(entries["0001"])
PY
)

echo "[PY-CORE-ADMIN] Firewall.qdb_entries(addr_family=4) with rule[0]=dst6, rule[1]=accept emitted ONLY key '0001'='$QDB_RULE1' (missing '0000')"

cat > "$WORKDIR/harnesses/verify_mirage_compositions.ml" <<'OCAML'
open Lwt.Infix

let run_w19_1_01_nat_remove_connections_survival client_ip fw_ip ext_ip =
  let nat = My_nat.create ~max_entries:1000 in
  let udp_out =
    `IPv4
      ( { Ipv4_packet.src = client_ip; dst = ext_ip; id = 0x1001; off = 0;
          ttl = 64; proto = 17; options = Cstruct.empty },
        `UDP ({ Udp_packet.src_port = 51000; dst_port = 443 }, Cstruct.of_string "client-hello") )
  in
  let udp_xl =
    match My_nat.add_nat_rule_and_translate nat ~xl_host:fw_ip `NAT udp_out with
    | Ok (`IPv4 (_, `UDP (uh, _))) -> uh.Udp_packet.src_port
    | _ -> failwith "UDP NAT add failed"
  in
  let tcp_hdr =
    { Tcp.Tcp_packet.urg = false; ack = true; psh = true; rst = false;
      syn = false; fin = false; window = 64240; options = [];
      sequence = Tcp.Sequence.of_int32 1000l; ack_number = Tcp.Sequence.of_int32 2000l;
      src_port = 52000; dst_port = 443 }
  in
  let tcp_out =
    `IPv4
      ( { Ipv4_packet.src = client_ip; dst = ext_ip; id = 0x1002; off = 0;
          ttl = 64; proto = 6; options = Cstruct.empty },
        `TCP (tcp_hdr, Cstruct.of_string "GET /") )
  in
  let tcp_xl =
    match My_nat.add_nat_rule_and_translate nat ~xl_host:fw_ip `NAT tcp_out with
    | Ok (`IPv4 (_, `TCP (th, _))) -> th.Tcp.Tcp_packet.src_port
    | _ -> failwith "TCP NAT add failed"
  in
  let icmp_out =
    `IPv4
      ( { Ipv4_packet.src = client_ip; dst = ext_ip; id = 0x1003; off = 0;
          ttl = 64; proto = 1; options = Cstruct.empty },
        `ICMP
          ( { Icmpv4_packet.code = 0; ty = Icmpv4_wire.Echo_request;
              subheader = Icmpv4_packet.Id_and_seq (0x4242, 1) },
            Cstruct.of_string "ping" ) )
  in
  let icmp_xl =
    match My_nat.add_nat_rule_and_translate nat ~xl_host:fw_ip `NAT icmp_out with
    | Ok (`IPv4 (_, `ICMP ({ subheader = Icmpv4_packet.Id_and_seq (xid, _); _ }, _))) -> xid
    | _ -> failwith "ICMP NAT add failed"
  in
  My_nat.remove_connections nat client_ip;
  assert (My_nat.translate nat udp_out = None);
  assert (My_nat.translate nat tcp_out = None);
  assert (My_nat.translate nat icmp_out = None);
  let udp_in =
    `IPv4
      ( { Ipv4_packet.src = ext_ip; dst = fw_ip; id = 0x2001; off = 0;
          ttl = 55; proto = 17; options = Cstruct.empty },
        `UDP ({ Udp_packet.src_port = 443; dst_port = udp_xl },
              Cstruct.of_string "POST_DROP_INBOUND_UDP_STREAM") )
  in
  let tcp_in =
    `IPv4
      ( { Ipv4_packet.src = ext_ip; dst = fw_ip; id = 0x2002; off = 0;
          ttl = 55; proto = 6; options = Cstruct.empty },
        `TCP ({ tcp_hdr with src_port = 443; dst_port = tcp_xl },
              Cstruct.of_string "POST_DROP_INBOUND_TCP_STREAM") )
  in
  let icmp_in =
    `IPv4
      ( { Ipv4_packet.src = ext_ip; dst = fw_ip; id = 0x2003; off = 0;
          ttl = 55; proto = 1; options = Cstruct.empty },
        `ICMP
          ( { Icmpv4_packet.code = 0; ty = Icmpv4_wire.Echo_reply;
              subheader = Icmpv4_packet.Id_and_seq (icmp_xl, 1) },
            Cstruct.of_string "POST_DROP_INBOUND_ICMP" ) )
  in
  (match My_nat.translate nat udp_in with
   | Some (`IPv4 (ip', `UDP (uh', pay'))) ->
       assert (Ipaddr.V4.compare ip'.dst client_ip = 0 && uh'.dst_port = 51000);
       Printf.printf "[W19-1-01-UDP] CONFIRMED: inbound UDP response_mapping survived remove_connections -> delivered to %s:%d (%s)\n"
         (Ipaddr.V4.to_string ip'.dst) uh'.dst_port (Cstruct.to_string pay')
   | _ -> failwith "Expected surviving UDP response_mapping");
  (match My_nat.translate nat tcp_in with
   | Some (`IPv4 (ip', `TCP (th', pay'))) ->
       assert (Ipaddr.V4.compare ip'.dst client_ip = 0 && th'.dst_port = 52000);
       Printf.printf "[W19-1-01-TCP] CONFIRMED: inbound TCP response_mapping survived remove_connections -> delivered to %s:%d (%s)\n"
         (Ipaddr.V4.to_string ip'.dst) th'.dst_port (Cstruct.to_string pay')
   | _ -> failwith "Expected surviving TCP response_mapping");
  (match My_nat.translate nat icmp_in with
   | Some (`IPv4 (ip', `ICMP ({ subheader = Icmpv4_packet.Id_and_seq (id', _); _ }, pay'))) ->
       assert (Ipaddr.V4.compare ip'.dst client_ip = 0 && id' = 0x4242);
       Printf.printf "[W19-1-01-ICMP] CONFIRMED: inbound ICMP response_mapping survived remove_connections -> delivered to %s id=0x%x (%s)\n"
         (Ipaddr.V4.to_string ip'.dst) id' (Cstruct.to_string pay')
   | _ -> failwith "Expected surviving ICMP response_mapping")

let run_w19_1_04a_dao_rule_gap_truncation client_ip =
  let qdb_map =
    Qubes.DB.KeyMap.empty
    |> Qubes.DB.KeyMap.add "/qubes-firewall/10.137.0.20/policy" "drop"
    |> Qubes.DB.KeyMap.add "/qubes-firewall/10.137.0.20/0001" "action=accept"
  in
  let parsed_rules = Dao.read_rules qdb_map client_ip in
  assert (parsed_rules = []);
  Printf.printf "[W19-1-04a] CONFIRMED: Dao.read_rules returned %d rules (truncated '0001=action=accept' to deny-all [])!\n"
    (List.length parsed_rules)

let run_w19_1_07a_client_eth_same_ip_overlap client_ip fw_ip =
  let mk_dummy_client dom_label ip : Fw_utils.client_link =
    object
      method my_mac = Macaddr.of_string_exn "fe:ff:ff:ff:ff:ff"
      method other_mac = Macaddr.of_string_exn "00:16:3e:5e:6c:00"
      method my_ip = fw_ip
      method other_ip = ip
      method mtu = 1500
      method max_frame_size = 1514
      method writev ?size:_ _ _ = Lwt.return_unit
      method log_header = dom_label
      method get_rules = []
      method set_rules _ = ()
    end
  in
  Lwt_main.run (
    let cfg = { Dao.from_cmdline = true; netvm_ip = Ipaddr.V4.of_string_exn "10.138.0.1";
                our_ip = fw_ip; dns = Ipaddr.V4.of_string_exn "10.139.1.1";
                dns2 = Ipaddr.V4.of_string_exn "10.139.1.2" } in
    Client_eth.create cfg >>= fun ceth ->
    let iface1 = mk_dummy_client "dom10:10.137.0.20" client_ip in
    let iface2 = mk_dummy_client "dom11:10.137.0.20" client_ip in
    Client_eth.add_client ceth iface1 >>= fun () ->
    Lwt.async (fun () -> Client_eth.add_client ceth iface2);
    Lwt.pause () >>= fun () ->
    Client_eth.remove_client ceth iface2;
    Lwt.pause () >>= fun () ->
    (match Client_eth.lookup ceth client_ip with
     | Some cur ->
         assert (cur#log_header = "dom11:10.137.0.20");
         Printf.printf "[W19-1-07a-POISON] CONFIRMED: remove_client(iface2) evicted live %s and installed dead %s!\n"
           iface1#log_header cur#log_header
     | None -> failwith "unexpected empty map");
    Client_eth.remove_client ceth iface1;
    let crashed_assert =
      try
        Client_eth.remove_client ceth iface1;
        false
      with Assert_failure (file, line, _) ->
        Printf.printf "[W19-1-07a-CRASH] CONFIRMED: Client_eth.remove_client raised Assert_failure(%S, %d)!\n" file line;
        true
    in
    assert crashed_assert;
    Lwt.return_unit
  )

let run_w19_1_07b_ipv4_options_refragment_overlap fw_ip ext_ip =
  let ip_opts_4b = Cstruct.of_hex "01010101" in
  let big_udp =
    `IPv4
      ( { Ipv4_packet.src = fw_ip; dst = ext_ip; id = 0x7777; off = 0;
          ttl = 63; proto = 17; options = ip_opts_4b },
        `UDP ({ Udp_packet.src_port = 40000; dst_port = 53 }, Cstruct.create 1900) )
  in
  let mtu_buf = Cstruct.create 1500 in
  match Nat_packet.into_cstruct big_udp mtu_buf with
  | Error _ -> failwith "into_cstruct failed"
  | Ok (n1, more_frags) ->
      let frag1 = Cstruct.sub mtu_buf 0 n1 in
      let frag2 = List.hd more_frags in
      let h1, p1 = Result.get_ok (Ipv4_packet.Unmarshal.of_cstruct frag1) in
      let h2, p2 = Result.get_ok (Ipv4_packet.Unmarshal.of_cstruct frag2) in
      let f1_end = ((h1.off land 0x1fff) * 8) + Cstruct.length p1 in
      let f2_off = (h2.off land 0x1fff) * 8 in
      assert (f1_end = 1476 && f2_off = 1472);
      let cache0 = Fragments.Cache.empty (256 * 1024) in
      let cache1, r1 = Fragments.process cache0 0L h1 p1 in
      assert (r1 = None);
      let _cache2, r2 = Fragments.process cache1 0L h2 p2 in
      assert (r2 = None);
      Printf.printf "[W19-1-07b] CONFIRMED: Fragment 1 payload=[0..%d) overlaps Fragment 2 offset=%d (4-byte overlap -> reassembly DROPPED)!\n"
        f1_end f2_off

let () =
  Mirage_crypto_rng_unix.use_default ();
  let client_ip = Ipaddr.V4.of_string_exn "10.137.0.20" in
  let fw_ip = Ipaddr.V4.of_string_exn "10.137.0.5" in
  let ext_ip = Ipaddr.V4.of_string_exn "93.184.216.34" in
  run_w19_1_01_nat_remove_connections_survival client_ip fw_ip ext_ip;
  run_w19_1_04a_dao_rule_gap_truncation client_ip;
  run_w19_1_07a_client_eth_same_ip_overlap client_ip fw_ip;
  run_w19_1_07b_ipv4_options_refragment_overlap fw_ip ext_ip;
  Printf.printf "ALL W19-1 MIRAGE COMPOSITIONAL CHECKS PASSED DETERMINISTICALLY.\n"
OCAML

podman run --rm \
  -v "$MIRAGE_REPO:/mirage-ro:ro" \
  -v "$WORKDIR/harnesses:/work:Z" \
  localhost/mv2-fw-builder:latest \
  bash -lc '
    set -euo pipefail
    eval $(opam env)
    opam install -y mirage-nat.3.1.0 pf-qubes.0.1.2 mirage-crypto-rng-lwt arp ethernet lwt randomconv >/dev/null 2>&1
    TMPB=$(mktemp -d)
    cp /mirage-ro/fw_utils.ml /mirage-ro/packet.mli /mirage-ro/packet.ml \
       /mirage-ro/my_nat.mli /mirage-ro/my_nat.ml \
       /mirage-ro/client_eth.mli /mirage-ro/client_eth.ml \
       /mirage-ro/dao.mli /mirage-ro/dao.ml \
       /work/verify_mirage_compositions.ml "$TMPB/"
    cd "$TMPB"

    cat > xen_os.ml << "SHIM"
module Xs = struct
  type client = unit
  type handle = unit
  let make () = Lwt.return ()
  let immediate () f = f ()
  let wait () f = f ()
  let directory () _ = Lwt.return []
  let read () _ = Lwt.return ""
end
SHIM

    cat > xs_protocol.ml << "SHIM"
exception Enoent of string
exception Eagain
exception Error of string
SHIM

    cat > qubes.ml << "SHIM"
module DB = struct
  module KeyMap = Map.Make (String)
  type t = string KeyMap.t
  let bindings t = t
  let after _ t = Lwt.return t
  let write _ _ _ = Lwt.return_unit
end
SHIM

    cat > dune-project << "EOF"
(lang dune 3.0)
EOF

    cat > dune << "EOF"
(executable
 (name verify_mirage_compositions)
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

    dune exec ./verify_mirage_compositions.exe
    rm -rf "$TMPB"
  '
