(* Stand-in for mirage-qubes: a QubesDB that is a map the check sets up. *)

module DB = struct
  module KeyMap = Map.Make (String)

  type t = string KeyMap.t ref

  let bindings t = !t
  let after _ _ = fst (Lwt.wait ())
  let write t k v = t := KeyMap.add k v !t; Lwt.return_unit
end
