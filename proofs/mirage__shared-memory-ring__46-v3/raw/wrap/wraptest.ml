(* Push more than 2^32 requests and responses through Ring.Rpc.Front and
   Ring.Rpc.Back sharing one page, like a netfront/netback pair that stays
   connected long enough for the 32-bit ring indices to wrap.

   Each round the frontend queues [batch] requests (each slot holds its
   request number), the backend consumes and answers them, and the frontend
   consumes the answers. A round fails if either side consumes a different
   number of slots than were queued, reads a slot out of order, if a push
   does not ask for a notification, or if the free request count does not
   return to nr_ents. *)

exception Fail of string

let mask = 0xffff_ffff
let wrap = 1 lsl 32
let batch = 200

let () =
  let target =
    if Array.length Sys.argv > 1 then int_of_string Sys.argv.(1) else wrap + 10_000
  in
  let buf = Cstruct.create 4096 in
  let sring = Ring.Rpc.of_buf ~buf ~idx_size:12 ~name:"wraptest" in
  let front = Ring.Rpc.Front.init ~sring in
  let back = Ring.Rpc.Back.init ~sring in
  let nr_ents = Ring.Rpc.Front.nr_ents front in
  Printf.printf "nr_ents=%d batch=%d target=%d (2^32=%d)\n%!" nr_ents batch target wrap;
  let sent = ref 0 and answered = ref 0 and got_req = ref 0 and got_rsp = ref 0 in
  let round = ref 0 in
  let state () =
    Printf.sprintf "front=%s\n  back=%s"
      (Ring.Rpc.Front.to_string front) (Ring.Rpc.Back.to_string back)
  in
  try
    while !sent < target do
      incr round;
      let crossing = !sent < wrap && !sent + batch >= wrap in
      if crossing then
        Printf.printf "round %d, before crossing 2^32 (sent=%d):\n  %s\n%!" !round !sent (state ());
      for _ = 1 to batch do
        let id = Ring.Rpc.Front.next_req_id front in
        Cstruct.LE.set_uint32 (Ring.Rpc.Front.slot front id) 0 (Int32.of_int (!sent land mask));
        incr sent
      done;
      if not (Ring.Rpc.Front.push_requests_and_check_notify front) then
        raise (Fail "frontend push did not ask for a notification");
      let n = ref 0 in
      Ring.Rpc.Back.ack_requests back (fun slot ->
        incr n;
        if !n > batch then
          raise (Fail (Printf.sprintf "backend kept consuming past the %d queued requests" batch));
        let v = Int32.to_int (Cstruct.LE.get_uint32 slot 0) land mask in
        if v <> !got_req land mask then
          raise (Fail (Printf.sprintf "backend read request %d, expected %d" v (!got_req land mask)));
        incr got_req);
      if !n <> batch then
        raise (Fail (Printf.sprintf "backend consumed %d of %d queued requests" !n batch));
      for _ = 1 to batch do
        let id = Ring.Rpc.Back.next_res_id back in
        Cstruct.LE.set_uint32 (Ring.Rpc.Back.slot back id) 0 (Int32.of_int (!answered land mask));
        incr answered
      done;
      if not (Ring.Rpc.Back.push_responses_and_check_notify back) then
        raise (Fail "backend push did not ask for a notification");
      let n = ref 0 in
      Ring.Rpc.Front.ack_responses front (fun slot ->
        incr n;
        if !n > batch then
          raise (Fail (Printf.sprintf "frontend kept consuming past the %d queued responses" batch));
        let v = Int32.to_int (Cstruct.LE.get_uint32 slot 0) land mask in
        if v <> !got_rsp land mask then
          raise (Fail (Printf.sprintf "frontend read response %d, expected %d" v (!got_rsp land mask)));
        incr got_rsp);
      if !n <> batch then
        raise (Fail (Printf.sprintf "frontend consumed %d of %d queued responses" !n batch));
      if Ring.Rpc.Front.get_free_requests front <> nr_ents then
        raise (Fail (Printf.sprintf "free requests %d, expected %d"
                       (Ring.Rpc.Front.get_free_requests front) nr_ents));
      if crossing then
        Printf.printf "round %d, after crossing 2^32 (sent=%d):\n  %s\n%!" !round !sent (state ())
    done;
    Printf.printf "OK: %d requests and %d responses in %d rounds, all in order (cpu %.1fs)\n  %s\n"
      !got_req !got_rsp !round (Sys.time ()) (state ())
  with Fail msg ->
    Printf.printf "FAIL in round %d after %d requests queued: %s (cpu %.1fs)\n  %s\n"
      !round !sent msg (Sys.time ()) (state ());
    exit 1
