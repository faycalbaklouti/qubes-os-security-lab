(* Stand-in for the Xen OS library: an empty XenStore. *)

module Xs = struct
  type client = unit
  type handle = unit

  let make () = Lwt.return ()
  let immediate () f = f ()
  let directory () _ = Lwt.return []
  let read () key = Lwt.fail (Xs_protocol.Enoent key)
  let wait () f = f ()
end
