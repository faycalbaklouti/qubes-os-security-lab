(* Stand-in for the vchan library: only the port type. *)
module Port = struct
  type t = string
  let of_string s = Ok s
  let to_string s = s
end
