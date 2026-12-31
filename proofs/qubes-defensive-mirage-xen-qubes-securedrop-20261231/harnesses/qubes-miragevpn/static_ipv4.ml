(* Stand-in for tcpip's Static_ipv4: connecting a stack makes its ARP responder
   answer for the address of the stack. *)

module Make
    (_ : sig type t end)
    (A : sig
       type t
       val add_ip : t -> Ipaddr.V4.t -> unit Lwt.t
     end) =
struct
  type t = { cidr : Ipaddr.V4.Prefix.t; gateway : Ipaddr.V4.t option }

  let connect ~cidr ?gateway _ arp =
    Lwt.bind (A.add_ip arp (Ipaddr.V4.Prefix.address cidr)) (fun () ->
        Lwt.return { cidr; gateway })
end
