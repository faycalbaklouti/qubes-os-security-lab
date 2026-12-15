Yes, the other end controls the shared producer index, so it doesn't need a wrap. In the live runs in #46, a client qube crashed the firewall on main with one impossible `req_prod`, and the net qube did the same with `rsp_prod`. With #46, the firewall logged an error for the impossible index and kept running.

An honest peer only wraps the shared index after 2^32 requests on one ring. That many requests take about 50 days at a steady 1,000 per second, or 5 days at 10,000. The counters also restart at 0 on every reconnect. I was wrong about `Int32` and 2^31. `Ring.Rpc` uses OCaml ints, which hold the full unsigned 32-bit range on 64-bit builds, so its comparisons still work at 2^31.

I was also wrong, here and in #46, to say the unit tests covered the wraparound. The existing tests don't take `Ring.Rpc` across 2^32, and the two new tests in #46 only check that the ring rejects impossible indices. I've since run a separate test that pushed just over 2^32 requests through `Ring.Rpc.Front` and `Ring.Rpc.Back` in one process, without Xen. At the wrap, the backend on main kept calling its request callback after the last of 200 queued requests, until the test stopped it at the 201st call. With #46, every request and response arrived once and in order.

<details><summary>Test program, commands and output on main and with #46</summary>

`wraptest.ml`:

```ocaml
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
```

Run the commands below once per commit, in a fresh directory that contains only `wraptest.ml`. I used OCaml 4.14.1 on amd64 and cstruct v6.3.0.

```sh
sha=8278e6ea61c49438831ec1a18793eb9fc3d81c67  # main; 7b0bbbc2c1129284c507af2135be08cf0d712c35 for #46
for f in ring.ml ring.mli barrier_stubs.c barrier.h; do
  curl -fsS -o "$f" "https://raw.githubusercontent.com/mirage/shared-memory-ring/$sha/lib/$f"
done
for f in cstruct.ml cstruct.mli cstruct_stubs.c; do
  curl -fsS -o "$f" "https://raw.githubusercontent.com/mirage/ocaml-cstruct/v6.3.0/lib/$f"
done
ocamlopt -c cstruct.mli
ocamlopt -c cstruct.ml
ocamlopt -c cstruct_stubs.c
ocamlopt -c ring.mli
ocamlopt -c ring.ml
ocamlopt -c barrier_stubs.c
ocamlopt -o wraptest cstruct.cmx cstruct_stubs.o ring.cmx barrier_stubs.o wraptest.ml
./wraptest; echo "exit: $?"
```

Output on main (`8278e6ea`):

```text
nr_ents=256 batch=200 target=4294977296 (2^32=4294967296)
round 21474837, before crossing 2^32 (sent=4294967200):
  front=Front { req_prod = 4294967200; rsp_prod = 4294967200; req_event = 4294967201; rsp_event = 4294967201; rsp_cons = 4294967200; req_prod_pvt = 4294967200; frontend has consumed all responses; 256 free request slots }
  back={ req_prod=4294967200 rsp_prod=4294967200 req_event=4294967201 rsp_event=4294967201 rsp_prod_pvt=4294967200 req_cons=4294967200 }
FAIL in round 21474837 after 4294967400 requests queued: backend kept consuming past the 200 queued requests (cpu 92.1s)
  front=Front { req_prod = 104; rsp_prod = 4294967200; req_event = 4294967201; rsp_event = 4294967201; rsp_cons = 4294967200; req_prod_pvt = 4294967400; frontend has consumed all responses; 56 free request slots }
  back={ req_prod=104 rsp_prod=4294967200 req_event=4294967201 rsp_event=4294967201 rsp_prod_pvt=4294967200 req_cons=4294967401 }
exit: 1
```

Output with #46 (`7b0bbbc2`):

```text
nr_ents=256 batch=200 target=4294977296 (2^32=4294967296)
round 21474837, before crossing 2^32 (sent=4294967200):
  front=Front { req_prod = 4294967200; rsp_prod = 4294967200; req_event = 4294967201; rsp_event = 4294967201; rsp_cons = 4294967200; req_prod_pvt = 4294967200; frontend has consumed all responses; 256 free request slots }
  back={ req_prod=4294967200 rsp_prod=4294967200 req_event=4294967201 rsp_event=4294967201 rsp_prod_pvt=4294967200 req_cons=4294967200 }
round 21474837, after crossing 2^32 (sent=4294967400):
  front=Front { req_prod = 104; rsp_prod = 104; req_event = 105; rsp_event = 105; rsp_cons = 104; req_prod_pvt = 104; frontend has consumed all responses; 256 free request slots }
  back={ req_prod=104 rsp_prod=104 req_event=105 rsp_event=105 rsp_prod_pvt=104 req_cons=104 }
OK: 4294977400 requests and 4294977400 responses in 21474887 rounds, all in order (cpu 94.4s)
  front=Front { req_prod = 10104; rsp_prod = 10104; req_event = 10105; rsp_event = 10105; rsp_cons = 10104; req_prod_pvt = 10104; frontend has consumed all responses; 256 free request slots }
  back={ req_prod=10104 rsp_prod=10104 req_event=10105 rsp_event=10105 rsp_prod_pvt=10104 req_cons=10104 }
exit: 0
```

</details>

Written with AI assistance (numbers, test and reply by Claude Opus 5.5, reviewed by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon).
