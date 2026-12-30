(* Stand-in for vchan-xen: a flow that replays the chunks scripted for a domain. *)
type port = Vchan.Port.t
type flow = { mutable inbox : string list }
type error = [ `Read ]
type write_error = [ `Closed | `Write ]

let pp_error ppf _ = Format.pp_print_string ppf "read error"
let pp_write_error ppf _ = Format.pp_print_string ppf "write error"

let script : (int, string list) Hashtbl.t = Hashtbl.create 4

let read t =
  match t.inbox with
  | [] -> Lwt.return (Ok `Eof)
  | x :: rest ->
      t.inbox <- rest;
      Lwt.return (Ok (`Data (Cstruct.of_string x)))

let writev _ _ = Lwt.return (Ok ())
let close _ = Lwt.return_unit

let connect ~domid =
  let inbox = try Hashtbl.find script domid with Not_found -> [] in
  Lwt.return { inbox }

let server ~domid ~port:_ () = connect ~domid
let client ~domid ~port:_ () = connect ~domid
