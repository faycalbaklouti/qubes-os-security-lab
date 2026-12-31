(* An in-memory XenStore *)

let store : (string, string) Hashtbl.t = Hashtbl.create 16
type client = unit
type handle = unit
let make () = Lwt.return ()
let immediate () f = f ()
let transaction () f = f ()
let wait () f = f ()
let read () k =
  match Hashtbl.find_opt store k with
  | Some v -> Lwt.return v
  | None -> Lwt.fail (Xs_protocol.Enoent k)
let write () k v = Hashtbl.replace store k v; Lwt.return_unit
let rm () k = Hashtbl.remove store k; Lwt.return_unit
let directory () _ = Lwt.return []
