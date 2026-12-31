open Lwt.Infix

let failures = ref 0

let check name ok =
  Printf.printf "%s: %s\n" (if ok then "PASS" else "FAIL") name;
  if not ok then incr failures

let ip = Ipaddr.V4.of_string_exn
let ips l = String.concat "," (List.map Ipaddr.V4.to_string l)
let config =
  { Dao.ip = ip "10.138.1.10"; gateway = ip "10.137.0.1"; dns = (ip "10.139.1.1", ip "10.139.1.2") }

let make_vif ~domid clients client_ip =
  let gateway = Clients.default_gateway clients in
  Vif.Netbackend.make ~domid ~device_id:0 >>= fun backend ->
  Vif.make backend { Dao.Client_vif.domid; device_id = 0 } ~gateway client_ip

(* A restarted qube can appear before the old interface is seen to be gone *)
let clients_checks () =
  Lwt_main.run begin
    let clients = Clients.create config in
    let client_ip = ip "10.137.0.20" in
    make_vif ~domid:10 clients client_ip >>= fun old_vif ->
    make_vif ~domid:11 clients client_ip >>= fun new_vif ->
    Clients.add_client clients old_vif >>= fun () ->
    let added = Clients.add_client clients new_vif in
    check "a client that reuses the address of one still present is added without waiting"
      (Lwt.state added <> Lwt.Sleep);
    check "the new client owns the address"
      (match Clients.lookup clients client_ip with Some v -> v == new_vif | None -> false);
    (try Clients.rem_client clients old_vif with _ -> ());
    check "removing the old client leaves the new one in place"
      (match Clients.lookup clients client_ip with Some v -> v == new_vif | None -> false);
    (try Clients.rem_client clients new_vif with _ -> ());
    check "removing the new client frees the address" (Clients.lookup clients client_ip = None);
    Lwt.return_unit
  end

let arp_checks () =
  Lwt_main.run begin
    let clients = Clients.create config in
    make_vif ~domid:20 clients (ip "10.137.0.21") >|= fun vif ->
    let bound = Vif.Client_arp.get_ips vif.Vif.arp in
    check (Printf.sprintf "the ARP responder answers for the gateway only (bound to %s)" (ips bound))
      (bound = [ Clients.default_gateway clients ])
  end

let db_with secondary =
  let open Qubes.DB in
  let db = ref KeyMap.empty in
  List.iter (fun (k, v) -> db := KeyMap.add k v !db)
    ([ "/qubes-ip", "10.138.1.10"; "/qubes-gateway", "10.137.0.1";
       "/qubes-primary-dns", "10.139.1.1" ]
     @ (match secondary with Some v -> [ "/qubes-secondary-dns", v ] | None -> []));
  db

let dao_checks () =
  let dns secondary =
    match Lwt_main.run (Dao.read_network_config (db_with secondary)) with
    | cfg -> Some cfg.Dao.dns
    | exception _ -> None
  in
  check "an empty secondary resolver falls back to the primary"
    (dns (Some "") = Some (ip "10.139.1.1", ip "10.139.1.1"));
  check "a secondary resolver is kept"
    (dns (Some "10.139.1.2") = Some (ip "10.139.1.1", ip "10.139.1.2"));
  let p = Dao.read_network_config (db_with None) in
  check "a missing secondary resolver is still waited for" (Lwt.state p = Lwt.Sleep)

let () =
  clients_checks ();
  arp_checks ();
  dao_checks ();
  if !failures > 0 then (Printf.printf "%d check(s) failed\n" !failures; exit 1)
  else print_endline "all checks passed"
