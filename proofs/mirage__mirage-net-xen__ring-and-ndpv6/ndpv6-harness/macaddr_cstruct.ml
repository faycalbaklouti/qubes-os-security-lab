let of_cstruct_exn cs =
  if Cstruct.length cs < 6 then invalid_arg "Macaddr_cstruct.of_cstruct_exn";
  Macaddr.of_octets_exn (Cstruct.to_string (Cstruct.sub cs 0 6))
let write_cstruct_exn mac cs =
  if Cstruct.length cs < 6 then invalid_arg "Macaddr_cstruct.write_cstruct_exn";
  Cstruct.blit_from_string (Macaddr.to_octets mac) 0 cs 0 6
