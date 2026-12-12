let fail_count = ref 0
let check name cond detail =
  if cond then Printf.printf "[PASS] %s: %s\n%!" name detail
  else (incr fail_count; Printf.printf "[FAIL] %s: %s\n%!" name detail)

let make_ipv6 ~nhdr ~hlim payload =
  let plen = Cstruct.length payload in
  let buf = Cstruct.create (40 + plen) in
  Cstruct.BE.set_uint32 buf 0 0x6000_0000l;
  Cstruct.BE.set_uint16 buf 4 plen;
  Cstruct.set_uint8 buf 6 nhdr;
  Cstruct.set_uint8 buf 7 hlim;
  let src = Ipaddr.V6.of_string_exn "fe80::1234" in
  let dst = Ipaddr.V6.of_string_exn "ff02::1" in
  Ipv6_wire.set_src buf src;
  Ipv6_wire.set_dst buf dst;
  Cstruct.blit payload 0 buf 40 plen;
  buf

let fill_icmpv6_csum pkt =
  let plen = Cstruct.length pkt - 40 in
  let ph = Cstruct.create 40 in
  Cstruct.blit pkt 8 ph 0 32;
  Cstruct.BE.set_uint32 ph 32 (Int32.of_int plen);
  Cstruct.set_uint8 ph 39 58;
  let icmp = Cstruct.shift pkt 40 in
  Cstruct.BE.set_uint16 icmp 2 0;
  let csum = Tcpip_checksum.ones_complement_list [ph; icmp] in
  Cstruct.BE.set_uint16 icmp 2 csum

let run_ndp ctx pkt =
  try
    let _ctx', _outs, _evs = Ndpv6.handle ~now:1_000_000_000L ctx pkt in
    Ok ()
  with ex -> Error (Printexc.to_string ex)

let () =
  let mac = Macaddr.of_string_exn "00:16:3e:aa:bb:cc" in
  let ctx, _ = Ndpv6.local ~handle_ra:true ~now:0L mac in

  let p1 = make_ipv6 ~nhdr:0 ~hlim:64 Cstruct.empty in
  (match run_ndp ctx p1 with
   | Ok () -> check "T1_ipv6_empty_hopopt" true "cleanly dropped"
   | Error e -> check "T1_ipv6_empty_hopopt" false ("raised " ^ e));

  let ext2 = Cstruct.create 8 in
  Cstruct.set_uint8 ext2 0 59;
  Cstruct.set_uint8 ext2 1 10;
  let p2 = make_ipv6 ~nhdr:0 ~hlim:64 ext2 in
  (match run_ndp ctx p2 with
   | Ok () -> check "T2_ipv6_oversized_hopopt_len" true "cleanly dropped"
   | Error e -> check "T2_ipv6_oversized_hopopt_len" false ("raised " ^ e));

  let ext3 = Cstruct.create 8 in
  Cstruct.set_uint8 ext3 0 59;
  Cstruct.set_uint8 ext3 1 0;
  Cstruct.set_uint8 ext3 7 1;
  let p3 = make_ipv6 ~nhdr:60 ~hlim:64 ext3 in
  (match run_ndp ctx p3 with
   | Ok () -> check "T3_ipv6_truncated_padn_at_oend" true "cleanly dropped"
   | Error e -> check "T3_ipv6_truncated_padn_at_oend" false ("raised " ^ e));

  let ra4 = Cstruct.create (16 + 8) in
  Cstruct.set_uint8 ra4 0 134;
  Cstruct.set_uint8 ra4 16 1;
  Cstruct.set_uint8 ra4 17 0;
  let p4 = make_ipv6 ~nhdr:58 ~hlim:255 ra4 in
  fill_icmpv6_csum p4;
  (match run_ndp ctx p4 with
   | Ok () -> check "T4_icmpv6_ra_ndp_opt_len_zero" true "cleanly dropped"
   | Error e -> check "T4_icmpv6_ra_ndp_opt_len_zero" false ("raised " ^ e));

  let ns5 = Cstruct.create (24 + 8) in
  Cstruct.set_uint8 ns5 0 135;
  Ipv6_wire.set_ip ns5 8 (Ipaddr.V6.of_string_exn "fe80::9999");
  Cstruct.set_uint8 ns5 24 1;
  Cstruct.set_uint8 ns5 25 32;
  let p5 = make_ipv6 ~nhdr:58 ~hlim:255 ns5 in
  fill_icmpv6_csum p5;
  (match run_ndp ctx p5 with
   | Ok () -> check "T5_icmpv6_ns_ndp_opt_len_overflow" true "cleanly dropped"
   | Error e -> check "T5_icmpv6_ns_ndp_opt_len_overflow" false ("raised " ^ e));

  let echo7 = Cstruct.create 4 in
  Cstruct.set_uint8 echo7 0 128;
  let p7a = make_ipv6 ~nhdr:58 ~hlim:64 echo7 in
  fill_icmpv6_csum p7a;
  let ra7 = Cstruct.create 8 in
  Cstruct.set_uint8 ra7 0 134;
  let p7b = make_ipv6 ~nhdr:58 ~hlim:255 ra7 in
  fill_icmpv6_csum p7b;
  (match run_ndp ctx p7a, run_ndp ctx p7b with
   | Ok (), Ok () -> check "T6_truncated_icmpv6_echo_and_ra" true "cleanly dropped"
   | Error e, _ | _, Error e -> check "T6_truncated_icmpv6_echo_and_ra" false ("raised " ^ e));

  let ctx_ready, _ = Ndpv6.tick ~now:2_000_000_000L ctx in
  let my_ll = List.hd (Ndpv6.get_ip ctx_ready) in
  let ping8 = Cstruct.create 12 in
  Cstruct.set_uint8 ping8 0 128;
  Cstruct.BE.set_uint16 ping8 4 0x1234;
  Cstruct.BE.set_uint16 ping8 6 0x0001;
  Cstruct.blit_from_string "PING" 0 ping8 8 4;
  let p8 = make_ipv6 ~nhdr:58 ~hlim:64 ping8 in
  Ipv6_wire.set_dst p8 my_ll;
  fill_icmpv6_csum p8;
  let ping_ok =
    try
      let _ctx', outs, _ = Ndpv6.handle ~now:3_000_000_000L ctx_ready p8 in
      List.length outs >= 1
    with _ -> false
  in
  check "T7_regression_valid_icmpv6_ping" ping_ok "valid Ping handled and queued reply";


  Printf.printf "TOTAL_FAILURES=%d\n%!" !fail_count;
  exit (if !fail_count = 0 then 0 else 1)
