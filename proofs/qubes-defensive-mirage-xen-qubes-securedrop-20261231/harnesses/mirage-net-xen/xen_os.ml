(* Stand-in for the Xen library of the same name. *)

module Device_state = struct
  type t = Unknown | Initialising | InitWait | Initialised | Connected
         | Closing | Closed | Reconfiguring | Reconfigured
  let of_string = function
    | "1" -> Initialising | "2" -> InitWait | "3" -> Initialised
    | "4" -> Connected | "5" -> Closing | "6" -> Closed
    | "7" -> Reconfiguring | "8" -> Reconfigured | _ -> Unknown
  let to_string = function
    | Unknown -> "0" | Initialising -> "1" | InitWait -> "2"
    | Initialised -> "3" | Connected -> "4" | Closing -> "5"
    | Closed -> "6" | Reconfiguring -> "7" | Reconfigured -> "8"
end
