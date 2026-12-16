open Mirage

let main =
  main
    ~packages:
      [
        package "vchan" ~min:"4.0.2";
        package "cstruct";
        package "lwt";
        package "mirage-qubes" ~min:"2.0.1";
        package "mirage-logs";
        package "mirage-xen" ~min:"9.0.1";
        package "cmdliner";
      ]
    "Unikernel" job

let () = register "mq84-peer" [ main ]
