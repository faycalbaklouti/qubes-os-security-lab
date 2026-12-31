let failures = ref 0

let check name ok =
  Printf.printf "%s: %s\n" (if ok then "PASS" else "FAIL") name;
  if not ok then incr failures

(* One receive ring slot: id, offset, flags, status *)
let rx_slot ~offset ~status =
  let c = Cstruct.create 8 in
  Cstruct.LE.set_uint16 c 0 1;
  Cstruct.LE.set_uint16 c 2 offset;
  Cstruct.LE.set_uint16 c 4 0;
  Cstruct.LE.set_uint16 c 6 status;
  c

let size_of ~offset ~status =
  match RX.Response.read (rx_slot ~offset ~status) with
  | Ok r -> RX.Response.size r
  | Error msg -> Error min_int

let describe = function Ok n -> Printf.sprintf "Ok %d" n | Error e -> Printf.sprintf "Error %d" e

let rx_checks () =
  let is_error = function Error _ -> true | Ok _ -> false in
  let s = size_of ~offset:0 ~status:0xffff in
  check (Printf.sprintf "status 0xffff (NETIF_RSP_ERROR) is an error, got %s" (describe s)) (s = Error (-1));
  let s = size_of ~offset:0 ~status:0xfffe in
  check (Printf.sprintf "status 0xfffe (NETIF_RSP_DROPPED) is an error, got %s" (describe s)) (s = Error (-2));
  let s = size_of ~offset:14 ~status:1500 in
  check (Printf.sprintf "a 1500 byte response at offset 14 is accepted, got %s" (describe s)) (s = Ok 1500);
  let s = size_of ~offset:0 ~status:4096 in
  check (Printf.sprintf "a response filling the page is accepted, got %s" (describe s)) (s = Ok 4096);
  let s = size_of ~offset:3000 ~status:2000 in
  check (Printf.sprintf "offset 3000 + size 2000 overruns the page and is an error, got %s" (describe s)) (is_error s);
  let s = size_of ~offset:1 ~status:4096 in
  check (Printf.sprintf "offset 1 + size 4096 overruns the page and is an error, got %s" (describe s)) (is_error s)

module XS = Xenstore.Make (Fake_xs)

let mtu_of value =
  Hashtbl.reset Fake_xs.store;
  Hashtbl.replace Fake_xs.store "backend/vif/5/0/frontend" "/local/domain/5/device/vif/0";
  Option.iter (Hashtbl.replace Fake_xs.store "/local/domain/5/device/vif/0/mtu") value;
  Lwt_main.run (XS.read_mtu (`Server (5, 0)))

let mtu_checks () =
  List.iter (fun (value, expected) ->
      let got = mtu_of value in
      check (Printf.sprintf "frontend mtu %s gives %d, got %d"
               (match value with None -> "(absent)" | Some v -> v) expected got)
        (got = expected))
    [ Some "1500", 1500; Some "9000", 9000; Some "68", 68; None, 1500;
      Some "junk", 1500; Some "536870912", 1500; Some "-100", 1500;
      Some "9001", 1500; Some "67", 1500 ]

let () =
  rx_checks ();
  mtu_checks ();
  if !failures > 0 then (Printf.printf "%d check(s) failed\n" !failures; exit 1)
  else print_endline "all checks passed"
