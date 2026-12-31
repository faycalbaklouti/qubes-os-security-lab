open Lwt.Infix

let failures = ref 0

let check name ok =
  Printf.printf "%s: %s\n" (if ok then "PASS" else "FAIL") name;
  if not ok then incr failures

let run p = Lwt_main.run (Lwt_unix.with_timeout 10. (fun () -> p))

(* QubesDB *)

let qdb ty path data =
  Formats.QubesDB.make_msg_header ~ty ~path ~data_len:(String.length data) ^ data

let settle () = Lwt.pause () >>= Lwt.pause >>= Lwt.pause

let db_checks () =
  let open Formats.QubesDB in
  let key = "/qubes-firewall/10.137.0.5" and other = "/qubes-firewall/10.137.0.6" in
  run begin
    let vchan = ref None in
    Vchan_xen.script := (fun role f ->
        if role = `Client then begin
          vchan := Some f;
          Vchan_xen.queue f (qdb QDB_RESP_MULTIREAD (key ^ "/0000") "action=accept");
          Vchan_xen.queue f (qdb QDB_RESP_MULTIREAD key "");
          Vchan_xen.queue f (qdb QDB_RESP_MULTIREAD "" "")
        end);
    DB.connect ~domid:0 () >>= fun db ->
    let f = Option.get !vchan in
    DB.got_new_commit db key DB.KeyMap.empty >>= fun committed ->
    let waiter = DB.got_new_commit db key committed in
    (* the first message written was the request for the whole database *)
    (* qubesd replaces the rules of one qube: remove, write, commit *)
    Vchan_xen.queue f (qdb QDB_CMD_RM (key ^ "/") "");
    Vchan_xen.wait_written f 2 >>= settle >>= fun () ->
    (* meanwhile another qube commits its rules *)
    Vchan_xen.queue f (qdb QDB_CMD_WRITE (other ^ "/0000") "action=accept");
    Vchan_xen.queue f (qdb QDB_CMD_WRITE other "");
    Vchan_xen.wait_written f 4 >>= settle >>= fun () ->
    check "an unrelated commit in the middle of a rule update does not release the waiter"
      (Lwt.state waiter = Lwt.Sleep);
    Vchan_xen.queue f (qdb QDB_CMD_WRITE (key ^ "/0000") "action=drop");
    Vchan_xen.queue f (qdb QDB_CMD_WRITE key "");
    Vchan_xen.wait_written f 6 >>= settle >>= fun () ->
    (match Lwt.state waiter with
     | Lwt.Return rules ->
       check "the commit of the updated rules releases the waiter with the new rules"
         (DB.KeyMap.bindings rules = [ (key ^ "/0000", "action=drop") ])
     | _ -> check "the commit of the updated rules releases the waiter" false);
    Lwt.return_unit
  end;
  let header path = ignore (make_msg_header ~ty:QDB_CMD_WRITE ~path ~data_len:0) in
  check "a 63 character path fits a header" (try header (String.make 63 'a'); true with _ -> false);
  check "a 64 character path, which leaves no room for the NUL, is refused"
    (try header (String.make 64 'a'); false with Assert_failure _ -> true)

(* GUI messages *)

let gui_checks () =
  let open Formats.GUI in
  let body msg = String.sub msg sizeof_msg_header (String.length msg - sizeof_msg_header) in
  let create = body (make_msg_create ~window:1l ~width:800l ~height:600l ~x:10l ~y:20l
                       ~override_redirect:1l ~parent:99l) in
  let words = List.init 6 (fun i -> Int32.to_int (String.get_int32_le create (4 * i))) in
  check (Printf.sprintf "msg_create is x, y, width, height, parent, override_redirect (got %s)"
           (String.concat "," (List.map string_of_int words)))
    (words = [ 10; 20; 800; 600; 99; 1 ]);
  let map = body (make_msg_map_info ~window:1l ~override_redirect:1l ~transient_for:7l) in
  let words = List.init 2 (fun i -> Int32.to_int (String.get_int32_le map (4 * i))) in
  check (Printf.sprintf "msg_map_info is transient_for, override_redirect (got %s)"
           (String.concat "," (List.map string_of_int words)))
    (words = [ 7; 1 ]);
  let title = body (make_msg_wmname ~window:1l ~wmname:"xterm") in
  check "a short title is padded to 128 bytes"
    (String.length title = 128 && String.sub title 0 5 = "xterm" && title.[5] = '\000');
  match make_msg_wmname ~window:1l ~wmname:(String.make 200 'a') with
  | msg ->
    let title = body msg in
    check "a title longer than 128 bytes is cut and stays NUL terminated"
      (String.length title = 128 && String.sub title 0 127 = String.make 127 'a' && title.[127] = '\000')
  | exception Invalid_argument _ -> check "a title longer than 128 bytes is accepted" false

(* qrexec calls started by the unikernel *)

let packet ty data =
  Formats.of_int32_le (Formats.Qrexec.int_of_type ty)
  ^ Formats.of_int32_le (Int32.of_int (String.length data)) ^ data

let rexec_checks () =
  let hello = packet `Hello (Formats.of_int32_le 4l) in
  run begin
    let control = ref None and data = ref None in
    Vchan_xen.script := (fun role f ->
        if f.Vchan_xen.port = "512" then begin
          control := Some f;
          Vchan_xen.queue f hello
        end else begin
          data := Some f;
          Vchan_xen.queue f hello;
          Vchan_xen.queue f (packet `Data_exit_code (Formats.of_int32_le 0l))
        end);
    RExec.connect ~domid:0 () >>= fun rexec ->
    let control = Option.get !control in
    Lwt.async (fun () -> RExec.listen rexec ());
    let flow_p, wake = Lwt.wait () in
    RExec.qrexec rexec ~vm:"vault" ~service:"test.Service"
      (function `Ok flow -> Lwt.wakeup_later wake flow; Lwt.return_unit | _ -> Lwt.return_unit)
    >>= fun _ ->
    let request_id = Printf.sprintf "MIRAGE%025u\000" 0 in
    Vchan_xen.queue control
      (packet `Service_connect
         (Formats.of_int32_le 2l ^ Formats.of_int32_le 513l ^ request_id));
    flow_p >>= fun flow ->
    let data = Option.get !data in
    let stdin_frames () =
      List.filter (fun m -> String.get_int32_le m 0 = 0x190l) data.Vchan_xen.written in
    RExec.Client_flow.write flow "" >>= fun _ ->
    check "writing an empty string sends no DATA_STDIN message, which would close stdin"
      (stdin_frames () = []);
    RExec.Client_flow.write flow "ls\n" >>= fun _ ->
    check "writing data still sends it" (List.length (stdin_frames ()) = 1);
    RExec.Client_flow.read flow >|= fun ev ->
    check "the exit code of the service is returned" (ev = `Exit_code 0l);
    check "the vchan of the call is closed once the service has exited" data.Vchan_xen.closed
  end

let () =
  db_checks ();
  gui_checks ();
  rexec_checks ();
  if !failures > 0 then (Printf.printf "%d check(s) failed\n" !failures; exit 1)
  else print_endline "all checks passed"
