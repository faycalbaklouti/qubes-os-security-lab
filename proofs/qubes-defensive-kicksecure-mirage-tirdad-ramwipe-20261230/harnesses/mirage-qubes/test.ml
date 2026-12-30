(* Runs the real Formats and RExec modules of mirage-qubes against a scripted vchan. *)
let failures = ref 0

let check name ok detail =
  Printf.printf "%s: %s%s\n" (if ok then "ok" else "FAIL") name
    (if ok then "" else " (" ^ detail ^ ")");
  if not ok then incr failures

let le32 = Formats.of_int32_le
let frame ty body = le32 ty ^ le32 (Int32.of_int (String.length body)) ^ body

(* The qrexec control channel is domain 1 and the data channel is domain 5. *)
let data_domain = 5l

(* Returns what Client_flow.read of the data channel does with the given frames. *)
let read_client_flow frames =
  Hashtbl.reset Vchan_xen.script;
  let hello = frame 0x300l (le32 4l) in
  let request_id = Printf.sprintf "MIRAGE%025u\000" 0 in
  let connect = frame 0x202l (le32 data_domain ^ le32 7l ^ request_id) in
  Hashtbl.replace Vchan_xen.script 1 [ hello; connect ];
  Hashtbl.replace Vchan_xen.script 5 (hello :: frames);
  let result, wake = Lwt.wait () in
  let client = function
    | `Ok flow ->
        let rec loop acc =
          Lwt.catch
            (fun () ->
              let open Lwt.Infix in
              RExec.Client_flow.read flow >>= function
              | `Stdout s -> loop (acc ^ "stdout:" ^ s ^ " ")
              | `Stderr _ -> loop acc
              | `Eof -> Lwt.return (acc ^ "eof")
              | `Exit_code c -> Lwt.return (acc ^ "exit_code:" ^ Int32.to_string c))
            (fun ex -> Lwt.return (acc ^ "exception:" ^ Printexc.to_string ex))
        in
        Lwt.bind (loop "") (fun r -> Lwt.wakeup_later wake r; Lwt.return_unit)
    | _ -> Lwt.wakeup_later wake "no flow"; Lwt.return_unit
  in
  Lwt_main.run
    (let open Lwt.Infix in
     RExec.connect ~domid:1 () >>= fun t ->
     RExec.qrexec t ~vm:"" ~service:"test" client >>= fun _ ->
     Lwt.async (fun () -> RExec.listen t ());
     Lwt.pick [ result; Lwt_unix.sleep 5. >|= fun () -> "timeout" ])

let () =
  let exit_frame body = frame 0x193l body in
  let r = read_client_flow [ exit_frame (le32 3l) ] in
  check "a 4 byte exit status is returned" (r = "exit_code:3") r;
  List.iter
    (fun n ->
      let r = read_client_flow [ exit_frame (String.make n 'x') ] in
      check
        (Printf.sprintf "an exit status of %d bytes ends the flow without an exception" n)
        (r = "eof") r)
    [ 0; 1; 3; 5 ];
  (* Every GUI message must carry the length of its own body in the header. *)
  let declared msg = Int32.to_int (Formats.GUI.get_msg_header_untrusted_len msg) in
  let actual msg = String.length msg - Formats.GUI.sizeof_msg_header in
  let window = 3l in
  List.iter
    (fun (name, msg) ->
      check
        (Printf.sprintf "%s declares %d bytes and carries %d" name (declared msg) (actual msg))
        (declared msg = actual msg) "header and body differ")
    [
      ("CONFIGURE", Formats.GUI.make_msg_configure ~window ~x:1l ~y:2l ~width:3l ~height:4l);
      ("WINDOW_HINTS", Formats.GUI.make_msg_window_hints ~window ~width:3l ~height:4l);
      ("CREATE", Formats.GUI.make_msg_create ~window ~width:3l ~height:4l ~x:1l ~y:2l ~override_redirect:0l ~parent:0l);
      ("MAP", Formats.GUI.make_msg_map_info ~window ~override_redirect:0l ~transient_for:0l);
      ("SHMIMAGE", Formats.GUI.make_msg_shmimage ~window ~x:0l ~y:0l ~width:3l ~height:4l);
      ("WMNAME", Formats.GUI.make_msg_wmname ~window ~wmname:"title");
    ];
  if !failures > 0 then (Printf.printf "%d checks failed\n" !failures; exit 1)
  else print_endline "all checks passed"
