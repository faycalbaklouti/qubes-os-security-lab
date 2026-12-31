(* Stand-in for a mirage-net-xen backend device. *)

module Make (_ : sig end) = struct
  type t = { mac : Macaddr.t }

  let make ~domid:_ ~device_id:_ =
    Lwt.return { mac = Macaddr.of_string_exn "00:16:3e:00:00:02" }

  let frontend_mac t = t.mac
end
