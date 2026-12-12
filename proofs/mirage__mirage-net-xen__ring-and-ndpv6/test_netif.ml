open Lwt.Infix

module MockConfig = struct
  open S
  let peer_tx_gref = ref 100l
  let peer_rx_gref = ref 101l
  let peer_evtchn = ref 50
  let closing_cond = Lwt_condition.create ()

  let read_frontend_mac _ = Lwt.return (Macaddr.of_string_exn "00:16:3e:11:22:33")
  let read_backend_mac _ = Lwt.return (Macaddr.of_string_exn "fe:ff:ff:ff:ff:ff")
  let read_mtu _ = Lwt.return 1500
  let write_frontend_configuration _ (f : frontend_configuration) =
    peer_tx_gref := f.tx_ring_ref;
    peer_rx_gref := f.rx_ring_ref;
    peer_evtchn := int_of_string f.event_channel;
    Lwt.return_unit
  let read_frontend_configuration _ =
    Lwt.return {
      tx_ring_ref = !peer_tx_gref;
      rx_ring_ref = !peer_rx_gref;
      event_channel = string_of_int !peer_evtchn;
      feature_requests = Features.supported;
    }
  let enumerate () = Lwt.return ["0"]
  let connect _ = Lwt.return_unit
  let disconnect_frontend _ = Lwt.return_unit
  let disconnect_backend _ = Lwt.return_unit
  let wait_until_backend_connected _ = Lwt.return_unit
  let read_backend _ =
    Lwt.return {
      frontend_id = 2;
      backend_id = 1;
      backend = "backend/vif/2/0";
      features_available = { Features.supported with gso_tcpv4 = false };
    }
  let init_backend id features =
    match id with
    | `Server (domid, _) ->
      Lwt.return { frontend_id = domid; backend_id = 0; backend = "backend"; features_available = features }
    | `Client _ -> assert false
  let description = "mock"
  let wait_for_frontend_closing _ = Lwt_condition.wait closing_cond
  let wait_for_backend_closing _ = Lwt_condition.wait closing_cond
end

module N = Netif.Make(MockConfig)

let fail_count = ref 0
let check name cond detail =
  if cond then Printf.printf "[PASS] %s: %s
%!" name detail
  else (incr fail_count; Printf.printf "[FAIL] %s: %s
%!" name detail)

let test_t1_ring_rsp_prod_bound () =
  let page = Io_page.get 1 in
  let buf = Io_page.to_cstruct page in
  let sring = Ring.Rpc.of_buf ~buf ~idx_size:8 ~name:"rx-ring" in
  let back = Ring.Rpc.Back.init ~sring in
  let nr = Ring.Rpc.Back.nr_ents back in
  let consumed = ref 0 in
  Ring.unsafe_save_uint32 buf 0 nr;
  Ring.Rpc.Back.ack_requests back (fun _ -> incr consumed);
  Ring.unsafe_save_uint32 buf 0 (2 * nr);
  let rejected =
    try
      Ring.Rpc.Back.ack_requests back (fun _ -> incr consumed);
      false
    with Failure _ -> true
  in
  check "T1_ring_rsp_prod_overflow"
    (rejected && !consumed = nr)
    (Printf.sprintf "nr_ents=%d consumed=%d rejected_second_unresponded_batch=%b" nr !consumed rejected);
  Lwt.return_unit

let test_t2_t3_frontend_uplink () =
  N.connect "0" >>= fun front_nf ->
  let tx_gref = Int32.to_int !MockConfig.peer_tx_gref in
  let evtchn = !MockConfig.peer_evtchn in
  let tx_page = Hashtbl.find Xen_os.Xen.local_exports tx_gref in
  let tx_buf = Io_page.to_cstruct tx_page in
  let async_exns = ref [] in
  let old_hook = !Lwt.async_exception_hook in
  Lwt.async_exception_hook := (fun ex -> async_exns := ex :: !async_exns);

  let listen_exn = ref None in
  let listener =
    Lwt.catch
      (fun () -> N.listen front_nf ~header_size:14 (fun _ -> Lwt.return_unit) >|= ignore)
      (fun ex -> listen_exn := Some ex; Lwt.return_unit)
  in
  Lwt.pause () >>= fun () ->

  N.write front_nf ~size:60 (fun cs -> Cstruct.memset cs 0x41; 60) >>= fun _ ->
  let req_prod = Cstruct.LE.get_uint32 tx_buf 0 |> Int32.to_int in
  let slot0 = Cstruct.sub tx_buf 64 12 in
  let req_id = Cstruct.LE.get_uint16 slot0 8 in

  Cstruct.LE.set_uint16 slot0 0 req_id;
  Cstruct.LE.set_uint16 slot0 2 0xfffe;
  Cstruct.LE.set_uint32 tx_buf 8 (Int32.of_int req_prod);
  Xen_os.Eventchn.notify () evtchn;
  Lwt.pause () >>= fun () ->
  Lwt.pause () >>= fun () ->

  check "T2_uplink_dropped_no_async_crash"
    (!async_exns = [])
    (Printf.sprintf "async_exceptions=%d (%s)"
      (List.length !async_exns)
      (String.concat "; " (List.map Printexc.to_string !async_exns)));

  N.write front_nf ~size:60 (fun cs -> Cstruct.memset cs 0x42; 60) >>= fun _ ->
  let req_prod2 = Cstruct.LE.get_uint32 tx_buf 0 |> Int32.to_int in
  let slot1 = Cstruct.sub tx_buf (64 + 12) 12 in
  let req_id2 = Cstruct.LE.get_uint16 slot1 8 in
  Cstruct.LE.set_uint16 slot1 0 req_id2;
  Cstruct.LE.set_uint16 slot1 2 0x0002;
  Cstruct.LE.set_uint32 tx_buf 8 (Int32.of_int req_prod2);
  Xen_os.Eventchn.notify () evtchn;
  Lwt.pause () >>= fun () ->
  Lwt.pause () >>= fun () ->

  Lwt.async_exception_hook := old_hook;
  check "T3_uplink_unknown_status_listen_alive"
    (!listen_exn = None)
    (Printf.sprintf "listen_exn=%s"
      (match !listen_exn with None -> "None" | Some e -> Printexc.to_string e));
  Lwt.cancel listener;
  Lwt.return_unit

let test_t4_t5_t6_backend_client () =
  let domid = 7 in
  let tx_ring_page = Io_page.get 1 in
  let rx_ring_page = Io_page.get 1 in
  let tx_buf = Io_page.to_cstruct tx_ring_page in
  let rx_buf = Io_page.to_cstruct rx_ring_page in
  ignore (Ring.Rpc.of_buf ~buf:tx_buf ~idx_size:12 ~name:"client-tx");
  ignore (Ring.Rpc.of_buf ~buf:rx_buf ~idx_size:8 ~name:"client-rx");
  Hashtbl.replace Xen_os.Xen.remote_grants (domid, 200) tx_ring_page;
  Hashtbl.replace Xen_os.Xen.remote_grants (domid, 201) rx_ring_page;
  MockConfig.peer_tx_gref := 200l;
  MockConfig.peer_rx_gref := 201l;
  MockConfig.peer_evtchn := 77;

  N.make_backend ~domid ~device_id:0 >>= fun back_nf ->
  let received = ref [] in
  let listen_exn = ref None in
  let listener =
    Lwt.catch
      (fun () ->
        N.listen back_nf ~header_size:14 (fun cs ->
          received := Cstruct.to_string cs :: !received;
          Lwt.return_unit) >|= ignore)
      (fun ex -> listen_exn := Some ex; Lwt.return_unit)
  in
  Lwt.pause () >>= fun () ->

  Cstruct.LE.set_uint32 rx_buf 0 9999l;
  Xen_os.Eventchn.notify () 77;
  Lwt.pause () >>= fun () ->
  Lwt.pause () >>= fun () ->
  Cstruct.LE.set_uint32 rx_buf 0 0l;

  check "T4_client_corrupt_rx_ring_listen_alive"
    (!listen_exn = None)
    (Printf.sprintf "listen_exn=%s"
      (match !listen_exn with None -> "None" | Some e -> Printexc.to_string e));

  let listener =
    if !listen_exn <> None then
      Lwt.catch
        (fun () ->
          N.listen back_nf ~header_size:14 (fun cs ->
            received := Cstruct.to_string cs :: !received;
            Lwt.return_unit) >|= ignore)
        (fun _ -> Lwt.return_unit)
    else listener
  in
  Lwt.pause () >>= fun () ->

  let data_page = Io_page.get 1 in
  let data_cs = Io_page.to_cstruct data_page in
  Cstruct.blit_from_string "HELLO_WORLD_FRAG" 0 data_cs 0 16;
  Hashtbl.replace Xen_os.Xen.remote_grants (domid, 300) data_page;

  let write_tx_req slot_idx ~gref ~off ~flags ~id ~size =
    let s = Cstruct.sub tx_buf (64 + (slot_idx mod 341) * 12) 12 in
    Cstruct.LE.set_uint32 s 0 (Int32.of_int gref);
    Cstruct.LE.set_uint16 s 4 off;
    Cstruct.LE.set_uint16 s 6 flags;
    Cstruct.LE.set_uint16 s 8 id;
    Cstruct.LE.set_uint16 s 10 size
  in
  write_tx_req 0 ~gref:999 ~off:0 ~flags:4 ~id:10 ~size:16;
  write_tx_req 1 ~gref:300 ~off:8 ~flags:0 ~id:11 ~size:8;
  Cstruct.LE.set_uint32 tx_buf 0 2l;
  Xen_os.Eventchn.notify () 77;
  Lwt.pause () >>= fun () ->
  Lwt.pause () >>= fun () ->

  let rsp_prod_after_bad = Cstruct.LE.get_uint32 tx_buf 8 |> Int32.to_int in
  check "T5_multifrag_bad_gref_tx_rsp_sync"
    (rsp_prod_after_bad = 2 && !received = [])
    (Printf.sprintf "req_prod=2 rsp_prod=%d delivered=%d" rsp_prod_after_bad (List.length !received));

  write_tx_req 2 ~gref:300 ~off:0 ~flags:4 ~id:12 ~size:16;
  write_tx_req 3 ~gref:300 ~off:8 ~flags:0 ~id:13 ~size:8;
  Cstruct.LE.set_uint32 tx_buf 0 4l;
  Xen_os.Eventchn.notify () 77;
  Lwt.pause () >>= fun () ->
  Lwt.pause () >>= fun () ->

  let rsp_prod_after_ok = Cstruct.LE.get_uint32 tx_buf 8 |> Int32.to_int in
  let ok_payload = (!received = ["HELLO_WORLD_FRAG"]) in
  Lwt.cancel listener;
  check "T6_regression_valid_multifrag_tx"
    (rsp_prod_after_ok = 4 && ok_payload)
    (Printf.sprintf "req_prod=4 rsp_prod=%d payload=%S"
      rsp_prod_after_ok (match !received with x :: _ -> x | [] -> "<none>"));
  Lwt.return_unit

let () =
  Lwt_main.run (
    test_t1_ring_rsp_prod_bound () >>= fun () ->
    test_t2_t3_frontend_uplink () >>= fun () ->
    test_t4_t5_t6_backend_client ()
  );
  Printf.printf "TOTAL_FAILURES=%d
%!" !fail_count;
  exit (if !fail_count = 0 then 0 else 1)
