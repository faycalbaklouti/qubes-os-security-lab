# Context for REPLY-MIRAGE-RING-45 (mirage/shared-memory-ring#45)

## palainp's first comment (maintainer, 7733382373, 2026-12-15T11:30:53Z, verbatim)

```text
Hello,
> The 32-bit wraparound cases were not run live (that would take billions of requests); only the unit tests cover them.
>
While I understand there is a pending integer wrap issue, if that issue will never occurs in practice, I think we're safe.

Am I alone thinking that?
```

## palainp's second and newest comment (7736234122, 2026-12-15T13:17:01Z, verbatim): the reply answers this one first

```text
Thinking twice, the counters in the shared page are `uint32`, and, as you said, Xen uses `uint32` variables (and we use Ocaml `int` variables which are 63b). So I understand there is an issue when we compare internal values against something presented in the page by the other end, and that can be trigger sooner than 2^32 packet as the other end controls the value.
```

## Issue #45 body as posted by us (verbatim; palainp quoted one sentence of it, which must not be rewritten)

````markdown
In `Ring.Rpc.Back` (`unsafe_read` / `ack_requests`) and `Ring.Rpc.Front` (`ack_responses`), pending ring slots are iterated from `cons` up to the peer-controlled `req_prod` / `rsp_prod` without bounding `(prod - cons) <= nr_ents`, and OCaml `Int32` comparisons break once the unsigned 32-bit Xen ring index wraps past `2^31` / `2^32`.

### What breaks

1. If a peer domain writes a `req_prod` (or `rsp_prod`) far ahead of `req_cons` (for example `req_prod = req_cons + 50_000_000` on a 256-slot `mirage-net-xen` ring), `ack_requests` / `ack_responses` loops over all 50 million indices instead of rejecting `pending > nr_ents`. In `qubes-mirage-firewall` this crashes the unikernel: it runs out of memory and aborts, and every client qube behind it loses network (corrected 12 Dec from "freezing" after the live run below).
2. Xen shared rings define `req_prod`, `req_cons`, `rsp_prod`, and `rsp_cons` as unsigned 32-bit counters that wrap modulo `2^32` (after ~4.3 billion packets, or at `0x8000_0000` under signed `Int32` `<` comparisons). Using modular `Int32.sub prod cons` unsigned range checks (`0 <= pending <= nr_ents`) fixes both the wraparound boundary and the peer-supplied overflow loop.

### Verification & reference patch (CC0-1.0 / public domain)

Tested end to end on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, KSM off) with `qubes-mirage-firewall` `1c582c8`, built with its Dockerfile against this library's `main` (`8278e6e`) and against #46 (`7b0bbbc`). A hostile client qube sent 3 valid TX requests, then set `req_prod = 1` while the firewall's `req_cons` was 3. A second, innocent client was pinged before and after. Separately, a hostile netvm set `rsp_prod = 0xfffffff0` on the firewall's RX ring, with the same result. Full record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/879db18236544e602e9d2f84774adcf4c06699a4/proofs/mirage__shared-memory-ring__46/README.md

```text
main, client writes req_prod=1:
  Fatal error: allocation failure during minor GC
  Solo5: solo5_abort() called
  e2e-l6-sfw is an invalid domain identifier (rc=-6)
  [after_attack] ping_198.51.100.7: rc=1 2 packets transmitted, 0 received, 100% packet loss
#46, same attack:
  [ERROR] [net-xen channel] [Backend-RX] Failed to read the ring: Failure("Ring.Rpc.Back.ack_requests: Netif.Backend.TX: impossible req_prod 1 (req_cons 3, 256 slots)")
  [after_attack] ping_198.51.100.7: rc=0 2 packets transmitted, 2 received, 0% packet loss
```

The 32-bit wraparound cases were not run live (that would take billions of requests); only the unit tests cover them.

Unit tests: `dune runtest` (`3/3` in `lwt_test`, `14/14` in `lib_test`) plus four regression tests covering `0x7fff_ffff -> 0x8000_0000` signed wrap, `0xffff_ffff -> 0x0000_0000` 32-bit wrap, and hostile `prod - cons > nr_ents` rejection on both `Ring.Rpc.Back` and `Ring.Rpc.Front`:

- Reference diff: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/patches/verified/full-tcb-20261210/08-mirage-shared-memory-ring-v2-prod-bounds.diff
- Context: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/docs/mirage-firewall-openbsd-flip-audit.md

Written with AI assistance.
````

## PR #46 (ours, open, no reviews or comments): what its tests cover

Head 7b0bbbc2c1129284c507af2135be08cf0d712c35, base main 8278e6ea61c49438831ec1a18793eb9fc3d81c67. The PR adds two OUnit tests in lwt_test/lwt_test.ml: `back_rejects_bogus_req_prod` and `front_rejects_bogus_rsp_prod`. Each pushes 5 valid requests, then writes an impossible producer index (2 after 5, and 0xffff_fff0 on a fresh ring) and expects `Failure`. Neither test takes a ring across 2^32. The existing lib_test `check_signed_unsigned_read/write` tests cover the int32-based xenstore/console Pipe rings, not Ring.Rpc. The PR body says "32-bit index wraparound is covered only by the unit tests (dune runtest, 3/3)"; the proof README says "The unit tests cover that arithmetic". Both are wrong.

## Code on main (8278e6ea), lib/ring.ml and lib/barrier_stubs.c

```ocaml
  26| (* [load_uint32 c byte_offset] returns an int containing the 32-bit
  27|    word found at [byte_offset] read with a single load instruction. *)
  28| external unsafe_load_uint32: Cstruct.t -> int -> int = "caml_cstruct_unsafe_load_uint32"
  29| 
  30| (* [save_uint32 c byte_offset newval] writes a 32-bit word at
  31|    [byte_offset] using a single store instruction. *)
  32| external unsafe_save_uint32: Cstruct.t -> int -> int -> unit = "caml_cstruct_unsafe_save_uint32"
  33| 
...
  94|   let sring_rsp_prod sring =
  95|     unsafe_load_uint32 sring.buf _rsp_prod
  96|   let sring_req_prod sring =
  97|     unsafe_load_uint32 sring.buf _req_prod
...
 129|   module Front = struct
 130| 
 131|     type ('a,'b) t = {
 132|       mutable req_prod_pvt: int;
 133|       mutable rsp_cons: int;
 134|       sring: sring;
 135|     }
 136| 
 137|     let init ~sring =
 138|       let req_prod_pvt = 0 in
 139|       let rsp_cons = 0 in
 140|       { req_prod_pvt; rsp_cons; sring }
...
 171|     let next_req_id t =
 172|       let s = t.req_prod_pvt in
 173|       t.req_prod_pvt <- t.req_prod_pvt + 1;
 174|       s
 175| 
 176|     let rec ack_responses t fn =
 177|       let rsp_prod = sring_rsp_prod t.sring in
 178|       while t.rsp_cons != rsp_prod do
 179|         let slot_id = t.rsp_cons in
 180|         let slot = slot t slot_id in
 181|         fn slot;
 182|         t.rsp_cons <- t.rsp_cons + 1;
 183|       done;
 184|       if check_for_responses t then ack_responses t fn
...
 204|   module Back = struct
 205| 
 206|     type ('a,'b) t = {
 207|       mutable rsp_prod_pvt: int;
 208|       mutable req_cons: int;
 209|       sring: sring;
 210|     }
 211| 
 212|     let init ~sring =
 213|       let rsp_prod_pvt = 0 in
 214|       let req_cons = 0 in
 215|       { rsp_prod_pvt; req_cons; sring }
...
 271|     let rec ack_requests t fn =
 272|       let req_prod = sring_req_prod t.sring in
 273|       while t.req_cons != req_prod do
 274|         let slot_id = t.req_cons in
 275|         let slot = slot t slot_id in
 276|         t.req_cons <- t.req_cons + 1;
 277|         fn slot;
 278|       done;
 279|       if check_for_requests t then ack_requests t fn
 280|   end
```

```c
CAMLprim value caml_cstruct_unsafe_load_uint32(value vc, value vofs) {
  CAMLparam2(vc, vofs);
  CAMLlocal2(vb, vbofs);
  vb = Field(vc, 0);
  vbofs = Field(vc, 1);
  int ofs = Int_val(vofs);
  int bofs = Int_val(vbofs);
  struct caml_ba_array *b = Caml_ba_array_val(vb);
  uint32_t *data = ((uint32_t*) (b->data + bofs));
  CAMLreturn (Val_int(data[ofs / sizeof(uint32_t)]));
}
```

OCaml `int` is 63-bit on 64-bit builds, so the library's own counters never wrap on main, while the shared 32-bit fields (written by the peer, or truncated by the save stub) wrap at 2^32. qubes-mirage-firewall is built for x86_64 (Solo5 Xen PVH).

## New in-process test (written and run by this lane, 2026-12-15)

wraptest.ml drives Ring.Rpc.Front and Ring.Rpc.Back on one 4096-byte page (256 slots), 200 requests per round, each slot carrying its sequence number; it checks consumption counts, order, the notify result of every push, and the free-request count. Built with the system ocamlopt 4.14.1 against the real lib/ring.ml and lib/barrier_stubs.c at each commit and cstruct v6.3.0 (the version qubes-mirage-firewall 1c582c8 locks). Both ends run in one process; no Xen. Evidence tier: unit level.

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

Build commands (from build.sh, run in a fresh directory per commit):

```sh
ocamlopt -c cstruct.mli
ocamlopt -c cstruct.ml
ocamlopt -c cstruct_stubs.c
ocamlopt -c ring.mli
ocamlopt -c ring.ml
ocamlopt -c barrier_stubs.c
ocamlopt -o wraptest cstruct.cmx cstruct_stubs.o ring.cmx barrier_stubs.o wraptest.ml
./wraptest
```

### main 8278e6ea output (host line removed)

```text
date_utc: 2026-12-15T13:24:38Z
shared-memory-ring: 8278e6ea61c49438831ec1a18793eb9fc3d81c67 (lib/ring.ml, lib/barrier_stubs.c)
cstruct: v6.3.0 (lib/cstruct.ml, lib/cstruct_stubs.c)
ocamlopt: 4.14.1 (architecture: amd64) gcc: 13.3.0
724451b0b2a0e053dd4f7c359285627dee0e4c3079bbd7ffda9aeb61a3ffef7a  ring.ml
28e63d9f06a194b5f0261594f515a5257ccdf1df22f3286353f4f77ac5ecf3ee  barrier_stubs.c
e8aa060607b9c1110c0a68d76d87f207f695449ee32713a409a177b6c408ba12  wraptest.ml
$ ./wraptest 
nr_ents=256 batch=200 target=4294977296 (2^32=4294967296)
round 21474837, before crossing 2^32 (sent=4294967200):
  front=Front { req_prod = 4294967200; rsp_prod = 4294967200; req_event = 4294967201; rsp_event = 4294967201; rsp_cons = 4294967200; req_prod_pvt = 4294967200; frontend has consumed all responses; 256 free request slots }
  back={ req_prod=4294967200 rsp_prod=4294967200 req_event=4294967201 rsp_event=4294967201 rsp_prod_pvt=4294967200 req_cons=4294967200 }
FAIL in round 21474837 after 4294967400 requests queued: backend kept consuming past the 200 queued requests (cpu 76.3s)
  front=Front { req_prod = 104; rsp_prod = 4294967200; req_event = 4294967201; rsp_event = 4294967201; rsp_cons = 4294967200; req_prod_pvt = 4294967400; frontend has consumed all responses; 56 free request slots }
  back={ req_prod=104 rsp_prod=4294967200 req_event=4294967201 rsp_event=4294967201 rsp_prod_pvt=4294967200 req_cons=4294967401 }
exit: 1
```

### PR #46 7b0bbbc2 output (host line removed)

```text
date_utc: 2026-12-15T13:24:38Z
shared-memory-ring: 7b0bbbc2c1129284c507af2135be08cf0d712c35 (lib/ring.ml, lib/barrier_stubs.c)
cstruct: v6.3.0 (lib/cstruct.ml, lib/cstruct_stubs.c)
ocamlopt: 4.14.1 (architecture: amd64) gcc: 13.3.0
2e53e17ba7f349148a5609f09359bedd7510e76809ec6e58628d5a43f9631f77  ring.ml
28e63d9f06a194b5f0261594f515a5257ccdf1df22f3286353f4f77ac5ecf3ee  barrier_stubs.c
e8aa060607b9c1110c0a68d76d87f207f695449ee32713a409a177b6c408ba12  wraptest.ml
$ ./wraptest 
nr_ents=256 batch=200 target=4294977296 (2^32=4294967296)
round 21474837, before crossing 2^32 (sent=4294967200):
  front=Front { req_prod = 4294967200; rsp_prod = 4294967200; req_event = 4294967201; rsp_event = 4294967201; rsp_cons = 4294967200; req_prod_pvt = 4294967200; frontend has consumed all responses; 256 free request slots }
  back={ req_prod=4294967200 rsp_prod=4294967200 req_event=4294967201 rsp_event=4294967201 rsp_prod_pvt=4294967200 req_cons=4294967200 }
round 21474837, after crossing 2^32 (sent=4294967400):
  front=Front { req_prod = 104; rsp_prod = 104; req_event = 105; rsp_event = 105; rsp_cons = 104; req_prod_pvt = 104; frontend has consumed all responses; 256 free request slots }
  back={ req_prod=104 rsp_prod=104 req_event=105 rsp_event=105 rsp_prod_pvt=104 req_cons=104 }
OK: 4294977400 requests and 4294977400 responses in 21474887 rounds, all in order (cpu 78.5s)
  front=Front { req_prod = 10104; rsp_prod = 10104; req_event = 10105; rsp_event = 10105; rsp_cons = 10104; req_prod_pvt = 10104; frontend has consumed all responses; 256 free request slots }
  back={ req_prod=10104 rsp_prod=10104 req_event=10105 rsp_event=10105 rsp_prod_pvt=10104 req_cons=10104 }
exit: 0
```

## Numbers (2^32 = 4,294,967,296 requests on one ring; counters restart at 0 on every ring connection)

| steady rate | time to 2^31 | time to 2^32 |
|---|---|---|
| 100 pkt/s | 2^31: 248.6 days | 2^32: 497.1 days |
| 1,000 pkt/s | 2^31: 24.9 days | 2^32: 49.7 days |
| 2,000 pkt/s | 2^31: 12.4 days | 2^32: 24.9 days |
| 10,000 pkt/s | 2^31: 2.5 days | 2^32: 5.0 days |
| 83,333 pkt/s | 2^31: 7.2 h | 2^32: 14.3 h |
| 100,000 pkt/s | 2^31: 6.0 h | 2^32: 11.9 h |
| 500,000 pkt/s | 2^31: 1.2 h | 2^32: 2.4 h |

2^32 requests x 1500 bytes = 6.44 TB (5.86 TiB); x 64 bytes = 275 GB. mirage-net-xen negotiates feature-sg and feature-gso-tcpv4 (lib/features.ml: `sg = true; gso_tcpv4 = true`), so one request carries at most one 4 KiB page and a 1500-byte packet takes one or two requests; a GSO TCP packet takes one request per page plus one extra-info slot.

## Live evidence for the hostile-index case (already public)

PR #46 body and proof https://github.com/faycalbaklouti/qubes-os-security-lab/blob/879db18236544e602e9d2f84774adcf4c06699a4/proofs/mirage__shared-memory-ring__46/README.md : bare-metal Qubes OS 4.3.2, Xen 4.19.6, KSM off, qubes-mirage-firewall 1c582c8. A hostile client qube wrote req_prod=1 behind req_cons=3; a hostile netvm wrote rsp_prod=0xfffffff0. On main the firewall aborted (`Fatal error: allocation failure during minor GC`) and an innocent client lost its network; with #46 the firewall logged `Failure("Ring.Rpc.Back.ack_requests: Netif.Backend.TX: impossible req_prod 1 (req_cons 3, 256 slots)")` and the client kept working.

## Maintainer preferences on record

- palainp, Qubes forum https://forum.qubes-os.org/t/ongoing-public-mass-llm-security-analysis-of-qubes-os/44428/101 (12 Dec): our PRs had "no 'bird's-eye view' of the project", leaving "a future maintenance burden with a lot of code lines that are very focused on issues", and quick fix pushes after a review left him "wondering if I took enough distance from the issue and the PR to give an approval".
- reynir (Mirage ecosystem), https://github.com/reynir/qubes-mirage-ssh-agent/issues/19 : "Could you provide a reference to documentation for this?"
- Our standing rules: never inflate impact, never argue with a maintainer, accept his decision, retract wrong claims visibly, never rewrite text a maintainer quoted; comments end with `Written with AI assistance (<steps and models>).`

## Writer

Analysis, test and text: Claude Opus 5.5 (the writer gate fell back from Fable). Critics are chosen by council.py from other models.
