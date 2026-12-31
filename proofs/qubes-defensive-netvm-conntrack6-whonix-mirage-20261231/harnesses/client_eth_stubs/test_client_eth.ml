(* Replays a client VM restart that reuses the IP address of the client that is
   still going away: A holds the IP, B arrives with the same IP and waits in
   Client_eth.add_client, then B and A are cleaned up.

   Usage: test_client_eth (guard|noguard)
   guard   - the dispatcher cancels the waiting add_client when the client
             goes away (what Dispatcher.add_client does after the fix).
   noguard - the waiting add_client is left running (the old behaviour). *)

let ip = Ipaddr.V4.of_string_exn "10.137.0.10"
let mac n = Macaddr.of_string_exn (Printf.sprintf "00:16:3e:00:00:%02x" n)

class link (name : string) (n : int) =
  object
    method my_mac = mac 1
    method other_mac = mac n
    method other_ip = ip
    method log_header = name
  end

let net =
  match
    Lwt.state
      (Client_eth.create { Dao.our_ip = Ipaddr.V4.of_string_exn "10.137.0.1" })
  with
  | Lwt.Return t -> t
  | _ -> failwith "Client_eth.create"

(* Same shape as the code in Dispatcher.add_client. *)
let attach ~guard iface =
  let add_task =
    Lwt.catch
      (fun () -> Client_eth.add_client net iface)
      (function Lwt.Canceled -> Lwt.return_unit | e -> Lwt.fail e)
  in
  fun () ->
    if guard then Lwt.cancel add_task;
    Client_eth.remove_client net iface

let owner () =
  match Client_eth.lookup net ip with
  | None -> "none"
  | Some c -> c#log_header

let () =
  let guard = Sys.argv.(1) = "guard" in
  let a = new link "A" 10 and b = new link "B" 11 in
  let cleanup_a = attach ~guard (a :> Fw_utils.client_link) in
  Printf.printf "A attached, ip owner: %s\n" (owner ());
  let cleanup_b = attach ~guard (b :> Fw_utils.client_link) in
  Printf.printf "B attached (waits for A), ip owner: %s\n" (owner ());
  let crashed = ref false in
  let step name f =
    match f () with
    | () -> Printf.printf "%s: ok, ip owner: %s\n" name (owner ())
    | exception Assert_failure _ ->
        crashed := true;
        Printf.printf "%s: ASSERT_FAILURE, ip owner: %s\n" name (owner ())
  in
  step "B goes away first" cleanup_b;
  (* A is still connected, so it must still own the address. *)
  let after_b = owner () in
  step "A goes away" cleanup_a;
  let final = owner () in
  let problems =
    (if !crashed then [ "Assert_failure" ] else [])
    @ (if after_b <> "A" then [ "owner after B left was " ^ after_b ] else [])
    @ if final <> "none" then [ "owner at the end was " ^ final ] else []
  in
  Printf.printf "RESULT %s: %s\n" Sys.argv.(1)
    (if problems = [] then "PASS"
     else "FAIL (" ^ String.concat ", " problems ^ ")")
