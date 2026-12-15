import os
import pathlib
import shutil
import subprocess

base = pathlib.Path("$WORK")
src = pathlib.Path("$SRC")
work = base / "work" / "f01_build"
out = base / "out" / "finding-01"

if work.exists():
    shutil.rmtree(work)
if out.exists():
    shutil.rmtree(out)
work.mkdir(parents=True)
(out / "poc").mkdir(parents=True)
(out / "patch").mkdir(parents=True)

for name in ["lwt-dllist", "io-page", "mirage-net", "shared-memory-ring", "mirage-net-xen"]:
    shutil.copytree(src / name, work / name)

free_dune = work / "io-page" / "freestanding" / "dune"
if free_dune.exists():
    free_dune.unlink()

(work / "dune-workspace").write_text("(lang dune 3.0)\n")

shim = work / "mirage-xen-shim"
shim.mkdir()
(shim / "dune-project").write_text("(lang dune 3.0)\n(name mirage-xen)\n")
(shim / "mirage-xen.opam").write_text('opam-version: "2.0"\n')
(shim / "dune").write_text("""(library
 (name mirage_xen_shim)
 (public_name mirage-xen)
 (wrapped false)
 (modules Xen_os Xs_protocol Xs_client_lwt)
 (libraries lwt cstruct io-page shared-memory-ring shared-memory-ring-lwt))
""")

(shim / "xs_protocol.ml").write_text("""exception Eagain
exception Enoent of string
exception Invalid
exception Eexist
""")

(shim / "xs_client_lwt.ml").write_text("""module type S = sig
  type client
  type handle
  val make : unit -> client Lwt.t
  val immediate : client -> (handle -> 'a Lwt.t) -> 'a Lwt.t
  val transaction : client -> (handle -> 'a Lwt.t) -> 'a Lwt.t
  val wait : client -> (handle -> 'a Lwt.t) -> 'a Lwt.t
  val read : handle -> string -> string Lwt.t
  val write : handle -> string -> string -> unit Lwt.t
  val directory : handle -> string -> string list Lwt.t
  val rm : handle -> string -> unit Lwt.t
end
""")

(shim / "xen_os.ml").write_text("""open Lwt.Infix

module Device_state = struct
  type t = Unknown | Initialising | InitWait | Initialised | Connected | Closing | Closed | Reconfiguring | Reconfigured
  let to_string = function
    | Unknown -> "0" | Initialising -> "1" | InitWait -> "2" | Initialised -> "3"
    | Connected -> "4" | Closing -> "5" | Closed -> "6" | Reconfiguring -> "7" | Reconfigured -> "8"
  let of_string = function
    | "1" -> Initialising | "2" -> InitWait | "3" -> Initialised | "4" -> Connected
    | "5" -> Closing | "6" -> Closed | "7" -> Reconfiguring | "8" -> Reconfigured | _ -> Unknown
end

module Eventchn = struct
  type handle = unit
  type t = int
  let next_port = ref 10
  let waiters : (int, unit Lwt_condition.t) Hashtbl.t = Hashtbl.create 16
  let gens : (int, int) Hashtbl.t = Hashtbl.create 16
  let get_cond p =
    match Hashtbl.find_opt waiters p with
    | Some c -> c
    | None -> let c = Lwt_condition.create () in Hashtbl.add waiters p c; c
  let get_gen p = Option.value ~default:0 (Hashtbl.find_opt gens p)
  let init () = ()
  let bind_unbound_port () _domid =
    let p = !next_port in incr next_port; Hashtbl.replace gens p 0; ignore (get_cond p); p
  let bind_interdomain () _domid port =
    Hashtbl.replace gens port (get_gen port); ignore (get_cond port); port
  let unmask () _p = ()
  let unbind () _p = ()
  let to_int p = p
  let notify () p =
    Hashtbl.replace gens p (get_gen p + 1);
    Lwt_condition.broadcast (get_cond p) ()
end

module Activations = struct
  type event = int
  let program_start = 0
  let rec after port gen =
    let cur = Eventchn.get_gen port in
    if cur > gen then Lwt.return cur
    else Lwt_condition.wait (Eventchn.get_cond port) >>= fun () -> after port gen
end

module Xen = struct
  module Gntref = struct
    type t = int
    let to_int32 = Int32.of_int
    let of_int32 = Int32.to_int
  end

  let remote_grants : (int * int, Io_page.t) Hashtbl.t = Hashtbl.create 64
  let local_exports : (int, Io_page.t) Hashtbl.t = Hashtbl.create 64
  let next_gref = ref 32

  module Export = struct
    let get () = let g = !next_gref in incr next_gref; Lwt.return g
    let grant_access ~domid:_ ~writable:_ g page = Hashtbl.replace local_exports g page
    let end_access ~release_ref:_ g = Hashtbl.remove local_exports g; Lwt.return_unit
  end

  module Import = struct
    type t = { domid : int; ref : Gntref.t }
    module Local_mapping = struct
      type t = Io_page.t
      let to_buf t = t
      let unmap_exn _ = ()
    end
    let map_exn g ~writable:_ =
      match Hashtbl.find_opt remote_grants (g.domid, g.ref) with
      | Some p -> p
      | None -> failwith "grant not found"
    let copy_from ~domid ~gref ~src_off ~dst ~dst_off ~len =
      if len < 0 || src_off < 0 || dst_off < 0 || src_off + len > 4096 || dst_off + len > 4096 then
        Error (`Msg "bad_copy_arg")
      else match Hashtbl.find_opt remote_grants (domid, gref) with
      | None -> Error (`Msg "invalid gref")
      | Some src ->
        Cstruct.blit (Io_page.to_cstruct src) src_off (Io_page.to_cstruct dst) dst_off len;
        Ok ()
    let copy_to ~src ~src_off ~domid ~gref ~dst_off ~len =
      if len < 0 || src_off < 0 || dst_off < 0 || src_off + len > 4096 || dst_off + len > 4096 then
        Error (`Msg "bad_copy_arg")
      else match Hashtbl.find_opt remote_grants (domid, gref) with
      | None -> Error (`Msg "invalid gref")
      | Some dst ->
        Cstruct.blit (Io_page.to_cstruct src) src_off (Io_page.to_cstruct dst) dst_off len;
        Ok ()
  end
end

module Xs = struct
  type client = unit
  type handle = unit
  let store : (string, string) Hashtbl.t = Hashtbl.create 64
  let cond = Lwt_condition.create ()
  let make () = Lwt.return ()
  let immediate () fn = fn ()
  let transaction () fn = fn ()
  let rec wait () fn =
    Lwt.catch (fun () -> fn ()) (function
      | Xs_protocol.Eagain -> Lwt_condition.wait cond >>= fun () -> wait () fn
      | ex -> Lwt.fail ex)
  let read () k =
    match Hashtbl.find_opt store k with
    | Some v -> Lwt.return v
    | None -> Lwt.fail (Xs_protocol.Enoent k)
  let write () k v =
    Hashtbl.replace store k v;
    Lwt_condition.broadcast cond ();
    Lwt.return_unit
  let directory () _k = Lwt.return []
  let rm () k = Hashtbl.remove store k; Lwt_condition.broadcast cond (); Lwt.return_unit
end
""")

harness = work / "harness"
harness.mkdir()
(harness / "dune-project").write_text("(lang dune 3.0)\n")
(harness / "dune").write_text("""(executable
 (name test_f01)
 (libraries cstruct macaddr lwt lwt.unix logs io-page shared-memory-ring shared-memory-ring-lwt mirage-xen mirage-net mirage-net-xen))
""")

(harness / "test_f01.ml").write_text("""open Lwt.Infix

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
  if cond then Printf.printf "[PASS] %s: %s\n%!" name detail
  else (incr fail_count; Printf.printf "[FAIL] %s: %s\n%!" name detail)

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
  Printf.printf "TOTAL_FAILURES=%d\n%!" !fail_count;
  exit (if !fail_count = 0 then 0 else 1)
""")
