(* An in-memory vchan: each flow is a queue of data to read and a list of what
   was written. [script] runs when a flow is created, so a check can queue the
   peer's first messages. *)

type port = Vchan.Port.t
type error = [ `Unknown of string ]
type write_error = [ `Closed | `Unknown of string ]

let pp_error ppf (`Unknown s) = Fmt.string ppf s

let pp_write_error ppf = function
  | `Closed -> Fmt.string ppf "closed"
  | `Unknown s -> Fmt.string ppf s

type flow = {
  port : string;
  incoming : Cstruct.t Lwt_stream.t;
  push : Cstruct.t option -> unit;
  mutable written : string list;
  mutable closed : bool;
  wrote : unit Lwt_condition.t;
}

let script : ([ `Server | `Client ] -> flow -> unit) ref = ref (fun _ _ -> ())
let flows : flow list ref = ref []

let make role ~port =
  let incoming, push = Lwt_stream.create () in
  let f = { port = Vchan.Port.to_string port; incoming; push; written = [];
            closed = false; wrote = Lwt_condition.create () } in
  flows := f :: !flows;
  !script role f;
  Lwt.return f

let server ~domid:_ ~port () = make `Server ~port
let client ~domid:_ ~port () = make `Client ~port

let queue f data = f.push (Some (Cstruct.of_string data))

let read f =
  if f.closed then Lwt.return (Ok `Eof)
  else
    Lwt_stream.get f.incoming
    |> Lwt.map (function None -> Ok `Eof | Some cs -> Ok (`Data cs))

let writev f css =
  if f.closed then Lwt.return (Error `Closed)
  else begin
    f.written <- f.written @ [ String.concat "" (List.map Cstruct.to_string css) ];
    Lwt_condition.broadcast f.wrote ();
    Lwt.return (Ok ())
  end

let close f =
  f.closed <- true;
  f.push None;
  Lwt.return_unit

(* Resolves once [n] messages have been written to [f]. *)
let rec wait_written f n =
  if List.length f.written >= n then Lwt.return_unit
  else Lwt.bind (Lwt_condition.wait f.wrote) (fun () -> wait_written f n)
