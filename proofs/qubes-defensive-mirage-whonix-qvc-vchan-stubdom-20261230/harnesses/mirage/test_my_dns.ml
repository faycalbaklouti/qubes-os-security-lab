(* Runs the real my_dns.ml against the stand-in modules next to it. *)
open Lwt.Infix

let nameserver = (Ipaddr.V4.of_string_exn "10.139.1.1", 53)
let timeout_ns = 2_000_000_000L
let failures = ref 0

let check name ok =
  Printf.printf "%s %s\n%!" (if ok then "ok  " else "FAIL") name;
  if not ok then incr failures

let query id =
  let b = Bytes.make 12 'q' in
  Bytes.set_uint16_be b 0 id;
  Bytes.to_string b

let response id tag =
  let b = Bytes.make 12 'r' in
  Bytes.set_uint16_be b 0 id;
  Bytes.set b 2 tag;
  Bytes.to_string b

type env = {
  dns : My_dns.t;
  nat : My_nat.t;
  answers : (Udp_packet.t * string) Lwt_mvar.t;
  sent : (int * string) list ref;
}

let setup () =
  let nat = My_nat.create () in
  let router =
    { Dispatcher.nat; config = { our_ip = Ipaddr.V4.of_string_exn "10.137.0.1" } }
  in
  let sent = ref [] in
  let answers = Lwt_mvar.create_empty () in
  let send_udp ~src_port ~dst:_ ~dst_port:_ buf =
    sent := !sent @ [ (src_port, buf) ];
    Lwt.return (Ok ())
  in
  let dns =
    My_dns.create ~nameservers:(`Udp, [ nameserver ]) ~timeout:timeout_ns
      (router, send_udp, answers)
  in
  { dns; nat; answers; sent }

let answer env ~src_port ~dst_port data =
  Lwt_mvar.put env.answers ({ Udp_packet.src_port; dst_port }, data)

(* Let the reader thread and the sleeping queries run. *)
let settle () = Lwt_unix.sleep 0.05

let pending p = Lwt.state p = Lwt.Sleep

let test_wrong_port_is_ignored () =
  let env = setup () in
  let p = My_dns.send_recv env.dns (query 0x1234) in
  settle () >>= fun () ->
  let port = fst (List.hd !(env.sent)) in
  answer env ~src_port:53 ~dst_port:(port + 7) (response 0x1234 'A') >>= fun () ->
  settle () >>= fun () ->
  check "a response to another port does not answer the query" (pending p);
  answer env ~src_port:53 ~dst_port:port (response 0x1234 'B') >>= fun () ->
  p >|= fun r ->
  check "the response to the query port does"
    (r = Ok (response 0x1234 'B'))

let test_wrong_source_port_is_ignored () =
  let env = setup () in
  let p = My_dns.send_recv env.dns (query 0x2222) in
  settle () >>= fun () ->
  let port = fst (List.hd !(env.sent)) in
  answer env ~src_port:5353 ~dst_port:port (response 0x2222 'A') >>= fun () ->
  settle () >>= fun () ->
  check "a response not from the nameserver port is ignored" (pending p);
  answer env ~src_port:53 ~dst_port:port (response 0x2222 'B') >>= fun () ->
  p >|= fun _ -> ()

let test_same_id_two_queries () =
  let env = setup () in
  let p1 = My_dns.send_recv env.dns (query 0xbeef) in
  let p2 = My_dns.send_recv env.dns (query 0xbeef) in
  settle () >>= fun () ->
  let port1, port2 =
    match !(env.sent) with
    | [ (a, _); (b, _) ] -> (a, b)
    | _ -> failwith "two queries expected"
  in
  answer env ~src_port:53 ~dst_port:port2 (response 0xbeef '2') >>= fun () ->
  answer env ~src_port:53 ~dst_port:port1 (response 0xbeef '1') >>= fun () ->
  p1 >>= fun r1 ->
  p2 >|= fun r2 ->
  check "two queries with the same id get their own responses"
    (r1 = Ok (response 0xbeef '1') && r2 = Ok (response 0xbeef '2'))

let test_cancel_releases_the_query () =
  let env = setup () in
  let p = My_dns.send_recv env.dns (query 0x7777) in
  settle () >>= fun () ->
  check "the port is in use while the query waits" (My_nat.in_use env.nat <> []);
  Lwt.cancel p;
  settle () >|= fun () ->
  check "a cancelled query releases its port" (My_nat.in_use env.nat = []);
  check "a cancelled query leaves no pending entry"
    (My_dns.IM.is_empty env.dns.My_dns.requests)

let test_timeout_releases_the_query () =
  let env = setup () in
  let dns = { env.dns with My_dns.timeout_ns = 100_000_000L } in
  My_dns.send_recv dns (query 0x4242) >|= fun r ->
  check "an unanswered query times out"
    (match r with Error (`Msg _) -> true | _ -> false);
  check "and releases its port" (My_nat.in_use env.nat = [])

let () =
  Lwt_main.run
    ( test_wrong_port_is_ignored () >>= fun () ->
      test_wrong_source_port_is_ignored () >>= fun () ->
      test_same_id_two_queries () >>= fun () ->
      test_cancel_releases_the_query () >>= fun () ->
      test_timeout_releases_the_query () );
  exit (if !failures = 0 then 0 else 1)
