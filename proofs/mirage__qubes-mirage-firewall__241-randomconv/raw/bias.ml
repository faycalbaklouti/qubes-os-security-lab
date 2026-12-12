(* Port distribution of the old and new pick_port, with randomconv 0.2.0
   (the version vendored by the build) and a fixed-seed byte generator
   standing in for Mirage_crypto_rng.generate. *)
let st = Random.State.make [| 241 |]
let generate n = String.init n (fun _ -> Char.chr (Random.State.int st 256))

let old_pick () =
  let buf = generate 2 in
  1024 + (String.get_uint16_be buf 0 mod (0xffff - 1024))

let new_pick () = 1024 + Randomconv.int ~bound:(0xffff - 1024) generate

let run name pick =
  let n = 0xffff - 1024 in
  let draws = n * 200 in
  let c = Array.make 65536 0 in
  for _ = 1 to draws do
    let p = pick () in
    c.(p) <- c.(p) + 1
  done;
  let mean lo hi =
    let s = ref 0 in
    for p = lo to hi do s := !s + c.(p) done;
    float !s /. float (hi - lo + 1)
  in
  let lo = ref 65536 and hi = ref 0 in
  Array.iteri (fun p k -> if k > 0 then (lo := min !lo p; hi := max !hi p)) c;
  Printf.printf
    "%s: %d draws, ports seen %d..%d, mean hits per port: 1024-2048 %.1f, 2049-65534 %.1f, ratio %.2f\n"
    name draws !lo !hi (mean 1024 2048) (mean 2049 65534)
    (mean 1024 2048 /. mean 2049 65534)

let () =
  run "old (generate 2, mod 64511)" old_pick;
  run "new (Randomconv.int ~bound:64511)" new_pick
