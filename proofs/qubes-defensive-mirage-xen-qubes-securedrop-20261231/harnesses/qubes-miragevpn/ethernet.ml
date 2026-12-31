(* Stand-in for the ethernet library. *)

module Packet = struct
  let sizeof_ethernet = 14
end

module Make (B : sig type t end) = struct
  type t = { mac : Macaddr.t }

  let connect (_ : B.t) = Lwt.return { mac = Macaddr.of_string_exn "fe:ff:ff:ff:ff:ff" }
  let mac t = t.mac
end
