module R = struct
  let open_error_msg = function Ok v -> Ok v | Error (`Msg m) -> Error (`Msg m)
end
