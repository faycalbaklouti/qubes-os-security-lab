(* Stand-in for the vchan library. *)

module Port = struct
  type t = string

  let of_string s =
    match int_of_string_opt s with
    | Some n when n >= 0 -> Ok s
    | _ -> Error (`Msg ("invalid port: " ^ s))

  let to_string t = t
end
