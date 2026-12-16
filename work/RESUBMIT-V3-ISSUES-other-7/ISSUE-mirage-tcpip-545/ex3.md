<!-- https://github.com/mirage/mirage-tcpip/issues/446 -->
# `EADDRINUSE` raised by a test on a specific platform

For the release of 6.1.0, we got an error on `opam-ci` on a test about sockets:

```
# ┌──────────────────────────────────────────────────────────────────────────────┐
# │ [FAIL]        socket                0   two sockets connect via TCP.         │
# └──────────────────────────────────────────────────────────────────────────────┘
# test.exe: [INFO] IPv4 socket stack: connect
# test.exe: [INFO] IPv4 socket stack: connect
# [exception] Unix.Unix_error(Unix.EADDRINUSE, "bind", "")
#             Raised by primitive operation at Tcpip_stack_socket.V4.listen_tcpv4 in file "src/stack-unix/tcpip_stack_socket.ml", line 77, characters 6-88
#             Called from Dune__exe__Test_socket.two_connect_tcp.(fun) in file "test/test_socket.ml", line 40, characters 2-60
#             Called from Dune__exe__Test.run in file "test/test.ml" (inlined), line 37, characters 15-24
#             Called from Dune__exe__Test.(fun) in file "test/test.ml", line 51, characters 42-47
#             Called from Alcotest_engine__Core.Make.protect_test.(fun) in file "src/alcotest-engine/core.ml", line 277, characters 17-23
#             Called from Alcotest_engine__Monad.Identity.catch in file "src/alcotest-engine/monad.ml", line 34, characters 31-35
```

Such error seems reproducible on:

-   centos-8
-   debian-testing
-   opensuse-15.2

At this time, nobody reproduced such error locally. For more details, you can see this PR:
[ocaml/opam-repository#18357 (comment)](https://github.com/ocaml/opam-repository/pull/18357#issuecomment-801696388)
