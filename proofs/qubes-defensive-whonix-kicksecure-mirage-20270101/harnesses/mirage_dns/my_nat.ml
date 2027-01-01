(* Stand-in for the NAT table: it only tracks which UDP ports are reserved. *)
type t = { mutable reserved : int list; mutable next : int }

let create () = { reserved = []; next = 1024 }

let free_udp_port t ~src:_ ~dst:_ ~dst_port:_ =
  let port = t.next in
  t.next <- t.next + 1;
  t.reserved <- port :: t.reserved;
  (port, fun () -> t.reserved <- List.filter (( <> ) port) t.reserved)
