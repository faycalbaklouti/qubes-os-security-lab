(* Stand-in for my_nat.ml: hands out ports and records which were released. *)
type t = { mutable next_port : int; mutable in_use : int list }

let create () = { next_port = 40000; in_use = [] }
let in_use t = t.in_use

let free_udp_port t ~src:_ ~dst:_ ~dst_port:_ =
  let port = t.next_port in
  t.next_port <- port + 1;
  t.in_use <- port :: t.in_use;
  (port, fun () -> t.in_use <- List.filter (fun p -> p <> port) t.in_use)
