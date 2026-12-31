(* Minimal stand-in for the Mirage-only parts of Fw_utils. *)
class type client_link = object
  method my_mac : Macaddr.t
  method other_mac : Macaddr.t
  method other_ip : Ipaddr.V4.t
  method log_header : string
end
