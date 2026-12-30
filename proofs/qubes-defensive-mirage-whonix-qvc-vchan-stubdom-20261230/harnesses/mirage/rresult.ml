module R = struct
  let open_error_msg = function Ok _ as ok -> ok | Error (`Msg _ as e) -> Error e
end
