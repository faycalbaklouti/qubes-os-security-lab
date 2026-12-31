(* Stand-in for the arp library: a responder that answers for the addresses it was given. *)

module Make (_ : sig type t end) = struct
  type t = { mutable ips : Ipaddr.V4.t list }
  type error = unit

  let pp_error ppf () = Fmt.string ppf "arp error"
  let connect _ = Lwt.return { ips = [] }
  let get_ips t = t.ips
  let set_ips t ips = t.ips <- ips; Lwt.return_unit
  let remove_ip t ip = t.ips <- List.filter (fun i -> Ipaddr.V4.compare i ip <> 0) t.ips; Lwt.return_unit
  let add_ip t ip = t.ips <- ip :: t.ips; Lwt.return_unit
  let input _ _ = Lwt.return_unit
end
