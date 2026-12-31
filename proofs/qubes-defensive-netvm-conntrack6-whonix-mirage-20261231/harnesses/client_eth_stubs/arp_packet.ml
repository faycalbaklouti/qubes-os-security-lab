(* Minimal stand-in for the arp library's Arp_packet. *)
type op = Request | Reply

type t = {
  operation : op;
  source_mac : Macaddr.t;
  source_ip : Ipaddr.V4.t;
  target_mac : Macaddr.t;
  target_ip : Ipaddr.V4.t;
}
