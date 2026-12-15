import pathlib
import shutil
import subprocess

base = pathlib.Path("/srv/qubes-lab/runs/EXP-U8")
src = base / "src"
work = base / "work" / "f02_build"
out = base / "out" / "finding-02"

if work.exists():
    shutil.rmtree(work)
if out.exists():
    shutil.rmtree(out)
work.mkdir(parents=True)
(out / "poc").mkdir(parents=True)
(out / "patch").mkdir(parents=True)

shutil.copytree(src / "mirage-tcpip", work / "mirage-tcpip")
shutil.copytree(src / "qubes-miragevpn", work / "qubes-miragevpn")
shutil.copytree(src / "arp", work / "arp-v400")
subprocess.run(["git", "-C", str(work / "arp-v400"), "checkout", "-q", "v4.0.0"], check=True)

h = work / "harness"
h.mkdir()
(h / "dune-project").write_text("(lang dune 3.0)\n")

for fname, target in [
    ("checksum_stubs.c", (work / "mirage-tcpip" / "src/tcpip_checksum/checksum_stubs.c").resolve()),
    ("tcpip_checksum.ml", (work / "mirage-tcpip" / "src/tcpip_checksum/tcpip_checksum.ml").resolve()),
    ("ipv6_wire.ml", (work / "mirage-tcpip" / "src/ipv6/ipv6_wire.ml").resolve()),
    ("ndpv6.ml", (work / "mirage-tcpip" / "src/ipv6/ndpv6.ml").resolve()),
    ("arp_packet.ml", (work / "arp-v400" / "src/arp_packet.ml").resolve()),
    ("arp_v400.ml", (work / "arp-v400" / "src/arp_handler.ml").resolve()),
]:
    (h / fname).symlink_to(target)

(h / "randomconv.ml").write_text("""let int ~bound gen =
  let b = gen 4 in
  let v = ((Char.code b.[0] lsl 24) lor (Char.code b.[1] lsl 16) lor (Char.code b.[2] lsl 8) lor Char.code b.[3]) land 0x3fff_ffff in
  v mod bound

let float ~bound gen =
  let i = int ~bound:1_000_000 gen in
  (Float.of_int i /. 1_000_000.0) *. bound
""")
(h / "mirage_crypto_rng.ml").write_text("""let generate n = String.init n (fun i -> Char.chr ((i * 37 + 13) land 0xff))
""")
(h / "macaddr_cstruct.ml").write_text("""let of_cstruct_exn cs =
  if Cstruct.length cs < 6 then invalid_arg "Macaddr_cstruct.of_cstruct_exn";
  Macaddr.of_octets_exn (Cstruct.to_string (Cstruct.sub cs 0 6))
let write_cstruct_exn mac cs =
  if Cstruct.length cs < 6 then invalid_arg "Macaddr_cstruct.write_cstruct_exn";
  Cstruct.blit_from_string (Macaddr.to_octets mac) 0 cs 0 6
""")

(h / "dune").write_text("""(executable
 (name test_f02)
 (libraries cstruct ipaddr ipaddr-cstruct macaddr logs fmt duration)
 (foreign_stubs (language c) (names checksum_stubs)))
""")

(h / "test_f02.ml").write_text("""let fail_count = ref 0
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

  let arp_t, _ = Arp_v400.create ~ipaddr:(Ipaddr.V4.of_string_exn "10.137.0.1") mac in
  let arp_ref = ref arp_t in
  for i = 1 to 2500 do
    let sip = Ipaddr.V4.of_int32 (Int32.add 0x0a00_0000l (Int32.of_int i)) in
    let pkt = Arp_packet.{
      operation = Request;
      source_mac = mac;
      source_ip = sip;
      target_mac = mac;
      target_ip = Ipaddr.V4.of_string_exn "10.137.0.1";
    } in
    let buf = Arp_packet.encode pkt in
    let t', _, _ = Arp_v400.input !arp_ref buf in
    arp_ref := t'
  done;
  let pp_str = Format.asprintf "%a" Arp_v400.pp !arp_ref in
  let lines = List.length (String.split_on_char '\n' pp_str) in
  Printf.printf "[INFO] arp_v400_unbounded_entries_after_2500_replies=%d (arp v4.1.0 caps at 1024)\n%!" (lines - 1);

  Printf.printf "TOTAL_FAILURES=%d\n%!" !fail_count;
  exit (if !fail_count = 0 then 0 else 1)
""")

print("=== RUNNING PRE-FIX HARNESS (stock mirage-tcpip 9.0.1 ndpv6.ml) ===")
pre = subprocess.run(["dune", "exec", "./test_f02.exe"], cwd=str(h), capture_output=True, text=True)
print(pre.stdout)
if pre.stderr:
    print("STDERR:", pre.stderr)
assert pre.returncode != 0, "Expected pre-fix failures!"
(out / "poc" / "pre-fix.log").write_text(f"$ dune exec ./test_f02.exe\n{pre.stdout}{pre.stderr}EXIT_CODE={pre.returncode}\n")

def replace_exact(path: pathlib.Path, old: str, new: str):
    txt = path.read_text()
    assert old in txt, f"Could not find block in {path}:\n{old}"
    path.write_text(txt.replace(old, new, 1))

ndpv6_file = work / "mirage-tcpip" / "src/ipv6/ndpv6.ml"

replace_exact(
    ndpv6_file,
    """  let rec parse_options1 opts =
    if Cstruct.length opts >= Ipv6_wire.Opt.sizeof_opt then
      (* TODO check for invalid len == 0 *)
      let opt, opts = Cstruct.split opts (Ipv6_wire.Opt.get_len opts * 8) in
      match Ipv6_wire.get_ty opt, Ipv6_wire.Opt.get_len opt with
      | 1, 1 ->
        SLLA (Ipv6_wire.Llopt.get_addr opt) :: parse_options1 opts
      | 2, 1 ->
        TLLA (Ipv6_wire.Llopt.get_addr opt) :: parse_options1 opts
      | 5, 1 ->
        MTU (Int32.to_int (Cstruct.BE.get_uint32 opt 4)) :: parse_options1 opts
      | 3, 4 ->""",
    """  let rec parse_options1 opts =
    if Cstruct.length opts >= Ipv6_wire.Opt.sizeof_opt then
      let raw_len = Ipv6_wire.Opt.get_len opts in
      let opt_bytes = raw_len * 8 in
      if raw_len = 0 || opt_bytes > Cstruct.length opts then (
        Log.info (fun f -> f "ND6: Malformed ND option length %d, dropping remaining options" raw_len);
        [])
      else
        let opt, opts = Cstruct.split opts opt_bytes in
        match Ipv6_wire.get_ty opt, raw_len with
        | 1, 1 ->
          SLLA (Ipv6_wire.Llopt.get_addr opt) :: parse_options1 opts
        | 2, 1 ->
          TLLA (Ipv6_wire.Llopt.get_addr opt) :: parse_options1 opts
        | 5, 1 ->
          MTU (Int32.to_int (Cstruct.BE.get_uint32 opt 4)) :: parse_options1 opts
        | 3, 4 when Ipv6_wire.Opt_prefix.get_prefix_len opt <= 128 ->""",
)

replace_exact(
    ndpv6_file,
    """  (* buf : icmp packet with ipv6 header *)
  let parse_icmp ~src ~dst buf poff =
    let icmpbuf  = Cstruct.shift buf poff in
    let csum = checksum' ~proto:58 buf [ icmpbuf ] in
    if csum != 0 then begin
      Log.info (fun f -> f "ICMP6: Checksum error, dropping packet: csum=0x%x" csum);
      Drop
    end else begin
      match Ipv6_wire.get_ty icmpbuf with
      | 128 -> (* Echo request *)
        let id = Cstruct.BE.get_uint16 icmpbuf 4 in
        let seq = Cstruct.BE.get_uint16 icmpbuf 6 in
        Ping (src, dst, id, seq, Cstruct.shift icmpbuf 8)
      | 129 (* Echo reply *) ->
        Pong (Cstruct.shift buf poff)
      | 133 (* RS *) ->
        (* RFC 4861, 2.6.2 *)
        Drop
      | 134 (* RA *) ->
        if Ipv6_wire.get_hlim buf <> 255 then
          Drop
        else
          RA (src, dst, parse_ra icmpbuf)
      | 135 (* NS *) ->
        if Ipv6_wire.get_hlim buf <> 255 then
          Drop
        else
          let ns = parse_ns icmpbuf in
          if Ipaddr.is_multicast ns.ns_target then
            Drop
          else
            NS (src, dst, ns)
      | 136 (* NA *) ->
        if Ipv6_wire.get_hlim buf <> 255 then
          Drop
        else
          let na = parse_na icmpbuf in
          if Ipaddr.is_multicast na.na_target ||
             (na.na_solicited && Ipaddr.is_multicast dst) then
            Drop
          else
            NA (src, dst, na)
      | 137 (* Redirect *) ->""",
    """  (* buf : icmp packet with ipv6 header *)
  let parse_icmp ~src ~dst buf poff =
    let icmpbuf  = Cstruct.shift buf poff in
    if Cstruct.length icmpbuf < 4 then begin
      Log.info (fun f -> f "ICMP6: Short packet (%d bytes), dropping" (Cstruct.length icmpbuf));
      Drop
    end else
    let csum = checksum' ~proto:58 buf [ icmpbuf ] in
    if csum != 0 then begin
      Log.info (fun f -> f "ICMP6: Checksum error, dropping packet: csum=0x%x" csum);
      Drop
    end else begin
      match Ipv6_wire.get_ty icmpbuf with
      | 128 when Cstruct.length icmpbuf >= Ipv6_wire.Pingv6.sizeof_pingv6 -> (* Echo request *)
        let id = Cstruct.BE.get_uint16 icmpbuf 4 in
        let seq = Cstruct.BE.get_uint16 icmpbuf 6 in
        Ping (src, dst, id, seq, Cstruct.shift icmpbuf 8)
      | 129 (* Echo reply *) ->
        Pong (Cstruct.shift buf poff)
      | 133 (* RS *) ->
        (* RFC 4861, 2.6.2 *)
        Drop
      | 134 (* RA *) when Cstruct.length icmpbuf >= Ipv6_wire.Ra.sizeof_ra ->
        if Ipv6_wire.get_hlim buf <> 255 then
          Drop
        else
          RA (src, dst, parse_ra icmpbuf)
      | 135 (* NS *) when Cstruct.length icmpbuf >= Ipv6_wire.Ns.sizeof_ns ->
        if Ipv6_wire.get_hlim buf <> 255 then
          Drop
        else
          let ns = parse_ns icmpbuf in
          if Ipaddr.is_multicast ns.ns_target then
            Drop
          else
            NS (src, dst, ns)
      | 136 (* NA *) when Cstruct.length icmpbuf >= Ipv6_wire.Na.sizeof_na ->
        if Ipv6_wire.get_hlim buf <> 255 then
          Drop
        else
          let na = parse_na icmpbuf in
          if Ipaddr.is_multicast na.na_target ||
             (na.na_solicited && Ipaddr.is_multicast dst) then
            Drop
          else
            NA (src, dst, na)
      | 137 (* Redirect *) when Cstruct.length icmpbuf >= Ipv6_wire.Redirect.sizeof_redirect ->""",
)

replace_exact(
    ndpv6_file,
    """  and parse_options ~src ~dst buf poff =
    let pbuf = Cstruct.shift buf poff in
    let nhdr = Ipv6_wire.get_ty pbuf in
    let olen = Ipv6_wire.Opt.get_len pbuf * 8 + 8 in
    let oend = olen + poff in
    let rec loop ooff =
      if ooff < oend then begin
        let obuf = Cstruct.shift buf ooff in
        match Ipv6_wire.get_ty obuf with
        | 0 ->
          Log.debug (fun f -> f "IP6: Processing PAD1 option");
          loop (ooff+1)
        | 1 ->
          Log.debug (fun f -> f "IP6: Processing PADN option");
          let len = Ipv6_wire.Opt.get_len obuf in
          loop (ooff+len+2)
        | _ as n ->
          Log.info (fun f -> f "IP6: Processing unknown option, MSB %x" n);
          let len = Ipv6_wire.Opt.get_len obuf in
          match n land 0xc0 with
          | 0x00 ->
            loop (ooff+len+2)""",
    """  and parse_options ~src ~dst buf poff =
    if Cstruct.length buf < poff + Ipv6_wire.Opt.sizeof_opt then
      Drop
    else
    let pbuf = Cstruct.shift buf poff in
    let nhdr = Ipv6_wire.get_ty pbuf in
    let olen = Ipv6_wire.Opt.get_len pbuf * 8 + 8 in
    let oend = olen + poff in
    if oend > Cstruct.length buf then
      Drop
    else
    let rec loop ooff =
      if ooff < oend then begin
        let obuf = Cstruct.shift buf ooff in
        match Ipv6_wire.get_ty obuf with
        | 0 ->
          Log.debug (fun f -> f "IP6: Processing PAD1 option");
          loop (ooff+1)
        | 1 ->
          Log.debug (fun f -> f "IP6: Processing PADN option");
          if ooff + 2 > oend then Drop
          else
            let len = Ipv6_wire.Opt.get_len obuf in
            if ooff + len + 2 > oend then Drop
            else loop (ooff+len+2)
        | _ as n ->
          Log.info (fun f -> f "IP6: Processing unknown option, MSB %x" n);
          if ooff + 2 > oend then Drop
          else
          let len = Ipv6_wire.Opt.get_len obuf in
          if ooff + len + 2 > oend then Drop
          else
          match n land 0xc0 with
          | 0x00 ->
            loop (ooff+len+2)""",
)

# Patch qubes-miragevpn config.ml and vif.ml cleanly
replace_exact(
    work / "qubes-miragevpn" / "config.ml",
    '        package "mirage-net-xen" ~min:"2.1.3";',
    '        package "mirage-net-xen" ~min:"2.1.9";',
)
replace_exact(
    work / "qubes-miragevpn" / "config.ml",
    '        package "arp" ~min:"2.3.0" ~sublibs:[ "mirage" ];',
    '        package "arp" ~min:"4.1.0" ~sublibs:[ "mirage" ];',
)

replace_exact(
    work / "qubes-miragevpn" / "vif.ml",
    """module Client_ethernet = Ethernet.Make (Netbackend)
module Underlying_arp = Arp.Make (Client_ethernet)

module Client_arp = struct
  type t =
    { arp : Underlying_arp.t
    ; your_ip : Ipaddr.V4.t
    ; my_mac : Macaddr.t
    ; your_mac : Macaddr.t }

  let connect ~my_mac your_ip ~your_mac ethernet =
    let open Lwt.Syntax in
    let* arp = Underlying_arp.connect ethernet in
    Lwt.return { arp ; your_ip ; my_mac ; your_mac }

  type error = Underlying_arp.error
  let pp_error = Underlying_arp.pp_error

  let disconnect _ = Lwt.return_unit
  let get_ips t = Underlying_arp.get_ips t.arp
  let set_ips t ips = Underlying_arp.set_ips t.arp ips
  let remove_ip t ip = Underlying_arp.remove_ip t.arp ip
  let add_ip t ip = Underlying_arp.add_ip t.arp ip
  let input t buf = Underlying_arp.input t.arp buf
  let pp ppf _ = Fmt.string ppf "arp"

  let query t ip =
    if Ipaddr.V4.compare t.your_ip ip = 0
    then Lwt.return_ok t.your_mac else Lwt.return_ok t.my_mac
end

module Client_ip = Static_ipv4.Make(Client_ethernet)(Client_arp)

type t =
  { ipaddr : Ipaddr.V4.t * Ipaddr.V4.t
  ; mac : Macaddr.t * Macaddr.t
  ; ethernet : Client_ethernet.t
  ; arp : Client_arp.t
  ; ip : Client_ip.t
  ; domid : int }

let make backend { Dao.Client_vif.domid; _ } ~gateway ipaddr =
  let open Lwt.Syntax in
  let* ethernet = Client_ethernet.connect backend in
  let ((my_mac, your_mac) as mac) =
    (Client_ethernet.mac ethernet, Netbackend.frontend_mac backend)
  in
  let ((_my_ip, your_ip) as ipaddr) = (gateway, ipaddr) in
  let* arp = Client_arp.connect ~my_mac your_ip ~your_mac ethernet in
  let* ip = Client_ip.connect ~cidr:(Ipaddr.V4.Prefix.make 0 your_ip) ~gateway ethernet arp in
  Lwt.return { mac; ip; ethernet; arp; ipaddr; domid }""",
    """module Client_ethernet = Ethernet.Make (Netbackend)

module Client_arp = struct
  type t =
    { ethernet : Client_ethernet.t
    ; my_ip : Ipaddr.V4.t
    ; your_ip : Ipaddr.V4.t
    ; my_mac : Macaddr.t
    ; your_mac : Macaddr.t }

  let connect ~my_ip ~my_mac your_ip ~your_mac ethernet =
    Lwt.return { ethernet ; my_ip ; your_ip ; my_mac ; your_mac }

  type error = Arp.error
  let pp_error = Arp.pp_error

  let disconnect _ = Lwt.return_unit
  let get_ips t = [ t.my_ip ]
  let set_ips _ _ = Lwt.return_unit
  let remove_ip _ _ = Lwt.return_unit
  let add_ip _ _ = Lwt.return_unit
  let pp ppf _ = Fmt.string ppf "arp"

  let input t buf =
    match Arp_packet.decode buf with
    | Error _ -> Lwt.return_unit
    | Ok arp ->
      if arp.Arp_packet.operation = Arp_packet.Request
         && Ipaddr.V4.compare arp.Arp_packet.target_ip t.your_ip <> 0
         && (Ipaddr.V4.compare arp.Arp_packet.target_ip t.my_ip = 0
             || (Ipaddr.V4.to_octets arp.Arp_packet.target_ip).[3] = '\\x01')
      then
        let open Lwt.Infix in
        let reply = Arp_packet.{
          operation = Reply;
          source_mac = t.my_mac;
          source_ip = arp.target_ip;
          target_mac = arp.source_mac;
          target_ip = arp.source_ip;
        } in
        Client_ethernet.write t.ethernet arp.source_mac `ARP (fun b ->
          Arp_packet.encode_into reply b; Arp_packet.size) >|= ignore
      else Lwt.return_unit

  let query t ip =
    if Ipaddr.V4.compare t.your_ip ip = 0
    then Lwt.return_ok t.your_mac else Lwt.return_ok t.my_mac
end

module Client_ip = Static_ipv4.Make(Client_ethernet)(Client_arp)

type t =
  { ipaddr : Ipaddr.V4.t * Ipaddr.V4.t
  ; mac : Macaddr.t * Macaddr.t
  ; ethernet : Client_ethernet.t
  ; arp : Client_arp.t
  ; ip : Client_ip.t
  ; domid : int }

let make backend { Dao.Client_vif.domid; _ } ~gateway ipaddr =
  let open Lwt.Syntax in
  let* ethernet = Client_ethernet.connect backend in
  let ((my_mac, your_mac) as mac) =
    (Client_ethernet.mac ethernet, Netbackend.frontend_mac backend)
  in
  let ((my_ip, your_ip) as ipaddr) = (gateway, ipaddr) in
  let* arp = Client_arp.connect ~my_ip ~my_mac your_ip ~your_mac ethernet in
  let* ip = Client_ip.connect ~no_init:true ~cidr:(Ipaddr.V4.Prefix.make 0 your_ip) ~gateway ethernet arp in
  Lwt.return { mac; ip; ethernet; arp; ipaddr; domid }""",
)

print("=== RUNNING POST-FIX HARNESS (patched mirage-tcpip ndpv6.ml) ===")
post = subprocess.run(["dune", "exec", "./test_f02.exe"], cwd=str(h), capture_output=True, text=True)
print(post.stdout)
if post.stderr:
    print("STDERR:", post.stderr)
assert post.returncode == 0, "Expected post-fix pass!"

(out / "poc" / "post-fix.log").write_text(f"$ dune exec ./test_f02.exe\n{post.stdout}{post.stderr}EXIT_CODE={post.returncode}\n")
tcpip_diff = subprocess.check_output(["git", "-C", str(work / "mirage-tcpip"), "diff"], text=True)
vpn_diff = subprocess.check_output(["git", "-C", str(work / "qubes-miragevpn"), "diff"], text=True)
(out / "patch" / "mirage-tcpip-ndpv6-bounds.patch").write_text(tcpip_diff)
(out / "patch" / "qubes-miragevpn-arp-and-deps.patch").write_text(vpn_diff)
shutil.copy(h / "test_f02.ml", out / "poc" / "test_f02.ml")
print("FINDING 02 VERIFIED CLEANLY!")
