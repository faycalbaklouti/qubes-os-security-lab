let generate n = String.init n (fun i -> Char.chr ((i * 37 + 13) land 0xff))
