open Lwt.Infix
open Cmdliner

let src = Logs.Src.create "unikernel" ~doc:"mq84 peer test unikernel"
module Log = (val Logs.src_log src : Logs.LOG)

let peer_domid =
  let doc = Arg.info ~doc:"Peer Linux VM domid." [ "peer-domid" ] in
  Mirage_runtime.register_arg Arg.(value & opt int 0 doc)

let mode =
  let doc = Arg.info ~doc:"Test mode: all|db|gui|rexec." [ "mode" ] in
  Mirage_runtime.register_arg Arg.(value & opt string "all" doc)

let read_lines_handler flow =
  let rec loop n =
    if n >= 6 then (
      Log.warn (fun f -> f "[MQ84-REXEC] read_line loop hit cap=6 (stuck on newline)");
      Qubes.RExec.Flow.writef flow "STUCK_CAP_6" >|= fun () -> 2
    ) else
      Lwt.catch
        (fun () ->
          Qubes.RExec.Flow.read_line flow >>= function
          | `Eof ->
              Log.info (fun f -> f "[MQ84-REXEC] read_line #%d -> EOF" n);
              Qubes.RExec.Flow.writef flow "EOF:%d" n >|= fun () -> 0
          | `Ok line ->
              let preview =
                if String.length line > 32 then String.sub line 0 32 ^ "..."
                else line
              in
              Log.info (fun f ->
                  f "[MQ84-REXEC] read_line #%d -> len=%d preview=%S" n
                    (String.length line) preview);
              Qubes.RExec.Flow.writef flow "LINE:%d:%d:%s" n
                (String.length line) preview
              >>= fun () -> loop (n + 1))
        (fun ex ->
          Log.warn (fun f ->
              f "[MQ84-REXEC] read_line exn: %s" (Printexc.to_string ex));
          Qubes.RExec.Flow.ewritef flow "EXN:%s" (Printexc.to_string ex)
          >|= fun () -> 1)
  in
  loop 0

let outbound_handler rexec flow =
  Log.info (fun f -> f "[MQ84-REXEC] initiating outbound qrexec call");
  let waiter, wakener = Lwt.wait () in
  let client_cb = function
    | `Closed ->
        Log.warn (fun f -> f "[MQ84-REXEC] outbound client: Closed");
        Lwt.wakeup_later wakener "CLOSED";
        Lwt.return_unit
    | `Permission_denied ->
        Log.warn (fun f -> f "[MQ84-REXEC] outbound client: Permission_denied");
        Lwt.wakeup_later wakener "DENIED";
        Lwt.return_unit
    | `Error msg ->
        Log.warn (fun f -> f "[MQ84-REXEC] outbound client: Error %s" msg);
        Lwt.wakeup_later wakener ("ERROR:" ^ msg);
        Lwt.return_unit
    | `Ok cflow ->
        Lwt.catch
          (fun () ->
            Qubes.RExec.Client_flow.read cflow >|= function
            | `Stdout s -> Printf.sprintf "STDOUT:%d" (String.length s)
            | `Stderr s -> Printf.sprintf "STDERR:%d" (String.length s)
            | `Eof -> "CLIENT_EOF"
            | `Exit_code rc -> Printf.sprintf "EXIT:%ld" rc)
          (fun ex ->
            Lwt.return ("CLIENT_EXN:" ^ Printexc.to_string ex))
        >|= fun res ->
        Log.info (fun f -> f "[MQ84-REXEC] outbound result: %s" res);
        Lwt.wakeup_later wakener res
  in
  Qubes.RExec.qrexec rexec ~vm:"peer" ~service:"test.ExitZeroLen" client_cb
  >>= function
  | `Closed ->
      Qubes.RExec.Flow.writef flow "TRIGGER_CLOSED" >|= fun () -> 1
  | `Ok ->
      waiter >>= fun res ->
      Qubes.RExec.Flow.writef flow "OUTBOUND:%s" res >|= fun () -> 0

let peer_rexec_handler rexec_ref ~user cmd flow =
  Log.info (fun f -> f "[MQ84-REXEC] cmd user=%S cmd=%S" user cmd);
  match cmd with
  | "QUBESRPC test.Ping peer" ->
      Qubes.RExec.Flow.writef flow "PONG" >|= fun () -> 0
  | "QUBESRPC test.ReadLines peer" -> read_lines_handler flow
  | "QUBESRPC test.Outbound peer" -> (
      match !rexec_ref with
      | Some r -> outbound_handler r flow
      | None -> Lwt.return 1)
  | _ ->
      Qubes.RExec.Flow.ewritef flow "UNKNOWN:%s" cmd >|= fun () -> 1

let run_peer_db domid =
  Lwt.catch
    (fun () ->
      Log.info (fun f -> f "[MQ84-DB] connecting to peer domid=%d" domid);
      Qubes.DB.connect ~domid () >>= fun db ->
      let b = Qubes.DB.bindings db in
      Qubes.DB.KeyMap.iter
        (fun k v ->
          Log.info (fun f ->
              f "[MQ84-DB] synced key_len=%d key=%S val=%S" (String.length k) k v))
        b;
      let rec watch prev =
        Qubes.DB.after db prev >>= fun cur ->
        Qubes.DB.KeyMap.iter
          (fun k v ->
            if Qubes.DB.KeyMap.find_opt k prev <> Some v then
              Log.info (fun f ->
                  f "[MQ84-DB] update key_len=%d key=%S val=%S"
                    (String.length k) k v))
          cur;
        watch cur
      in
      watch b)
    (fun ex ->
      Log.err (fun f -> f "[MQ84-DB] failed: %s" (Printexc.to_string ex));
      Lwt.return_unit)

let run_peer_gui domid =
  Lwt.catch
    (fun () ->
      Log.info (fun f -> f "[MQ84-GUI] waiting for peer domid=%d" domid);
      Qubes.GUI.connect ~domid () >>= fun gui ->
      Log.info (fun f -> f "[MQ84-GUI] connected to peer domid=%d" domid);
      Qubes.GUI.listen gui ())
    (fun ex ->
      Log.err (fun f -> f "[MQ84-GUI] failed: %s" (Printexc.to_string ex));
      Lwt.return_unit)

let run_peer_rexec domid =
  Lwt.catch
    (fun () ->
      Log.info (fun f -> f "[MQ84-REXEC] waiting for peer domid=%d" domid);
      let rref = ref None in
      Qubes.RExec.connect ~domid () >>= fun r ->
      rref := Some r;
      Log.info (fun f -> f "[MQ84-REXEC] connected to peer domid=%d" domid);
      Qubes.RExec.listen r ~handler:(peer_rexec_handler rref) () >|= fun () ->
      Log.info (fun f -> f "[MQ84-REXEC] listen ended normally"))
    (fun ex ->
      Log.err (fun f -> f "[MQ84-REXEC] failed: %s" (Printexc.to_string ex));
      Lwt.return_unit)

let start () =
  Qubes.RExec.connect ~domid:0 () >>= fun dom0_rexec ->
  Qubes.DB.connect ~domid:0 () >>= fun _dom0_db ->
  let dom0_loop = Qubes.RExec.listen dom0_rexec () in
  let p = peer_domid () in
  let m = mode () in
  Log.info (fun f -> f "[MQ84-BOOT] dom0 connected; peer_domid=%d mode=%s" p m);
  let tasks =
    if p <= 0 then []
    else
      match m with
      | "db" -> [ run_peer_db p ]
      | "gui" -> [ run_peer_gui p ]
      | "rexec" -> [ run_peer_rexec p ]
      | _ -> [ run_peer_db p; run_peer_gui p; run_peer_rexec p ]
  in
  Lwt.join (tasks @ [ Lwt.choose [ dom0_loop; Qubes.Misc.shutdown ] ])
  >>= fun () -> Mirage_sleep.ns 1_000_000_000L
