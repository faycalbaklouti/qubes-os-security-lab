let int ~bound gen =
  let b = gen 4 in
  let v = ((Char.code b.[0] lsl 24) lor (Char.code b.[1] lsl 16) lor (Char.code b.[2] lsl 8) lor Char.code b.[3]) land 0x3fff_ffff in
  v mod bound

let float ~bound gen =
  let i = int ~bound:1_000_000 gen in
  (Float.of_int i /. 1_000_000.0) *. bound
