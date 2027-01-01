(* Drives the real My_dns.send_recv with stand-ins for everything around it. *)
open Lwt.Infix

let fail fmt = Printf.ksprintf (fun m -> prerr_endline m; exit 1) fmt

let make_ctx ~send_udp ~timeout =
  let nat = My_nat.create () in
  let router =
    { Dispatcher.nat; config = { our_ip = Ipaddr.V4.of_string_exn "10.0.0.1" } }
  in
  let answers = Lwt_mvar.create_empty () in
  let ctx =
    My_dns.
      {
        protocol = `Udp;
        nameserver = (Ipaddr.V4.of_string_exn "10.0.0.2", 53);
        stack = (router, send_udp, answers);
        timeout_ns = timeout;
        requests = IM.empty;
      }
  in
  (nat, ctx)

let query = "\x12\x34\x01\x00"
let never_sent ~src_port:_ ~dst:_ ~dst_port:_ _ = Lwt.return (Ok ())

let cancelled_request_frees_its_port () =
  let nat, ctx = make_ctx ~send_udp:never_sent ~timeout:5_000_000_000L in
  let pending = My_dns.send_recv ctx query in
  Lwt.pause () >>= fun () ->
  if nat.My_nat.reserved = [] then fail "the port was not reserved";
  Lwt.cancel pending;
  (pending >|= fun _ -> ()) |> fun p ->
  Lwt.catch (fun () -> p) (function Lwt.Canceled -> Lwt.return_unit | e -> Lwt.fail e)
  >|= fun () ->
  if nat.My_nat.reserved <> [] then fail "a cancelled request kept its port";
  if not (My_dns.IM.is_empty ctx.My_dns.requests) then
    fail "a cancelled request kept its reply waiter"

let timed_out_request_frees_its_port () =
  let nat, ctx = make_ctx ~send_udp:never_sent ~timeout:50_000_000L in
  My_dns.send_recv ctx query >|= fun result ->
  (match result with
  | Error (`Msg _) -> ()
  | Ok _ -> fail "a request without an answer succeeded");
  if nat.My_nat.reserved <> [] then fail "a timed-out request kept its port";
  if not (My_dns.IM.is_empty ctx.My_dns.requests) then
    fail "a timed-out request kept its reply waiter"

let answered_request_frees_its_port () =
  let nat, ctx = make_ctx ~send_udp:never_sent ~timeout:5_000_000_000L in
  let pending = My_dns.send_recv ctx query in
  Lwt.pause () >>= fun () ->
  (match My_dns.IM.find_opt 0x1234 ctx.My_dns.requests with
  | Some cond -> Lwt_condition.broadcast cond "\x12\x34answer"
  | None -> fail "the request was not registered");
  pending >|= fun result ->
  (match result with
  | Ok "\x12\x34answer" -> ()
  | _ -> fail "the answer did not come back");
  if nat.My_nat.reserved <> [] then fail "an answered request kept its port"

let () =
  let arm = Sys.argv.(1) in
  Lwt_main.run
    (match arm with
    | "cancelled-request-frees-its-port" -> cancelled_request_frees_its_port ()
    | "timed-out-request-frees-its-port" -> timed_out_request_frees_its_port ()
    | "answered-request-frees-its-port" -> answered_request_frees_its_port ()
    | _ -> prerr_endline "unknown arm"; exit 2);
  print_endline ("ok " ^ arm)
