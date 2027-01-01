type config = { our_ip : Ipaddr.V4.t }
type t = { nat : My_nat.t; config : config }
