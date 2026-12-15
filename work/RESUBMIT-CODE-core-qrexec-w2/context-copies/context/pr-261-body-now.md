A qube that calls a service whose name plus argument is longer than about 4 KiB makes its own dom0 `qrexec-daemon` exit, and the qube has no qrexec until it restarts. `qrexec-daemon` and `qrexec-agent` send and receive control-vchan payloads in a single `libvchan_send()`/`libvchan_recv()` call, which can't exceed the 4096-byte Xen control vchan ring.

Loop sends and receives in chunks across the ring.

Tested on Fedora 41 (GCC 14 / Clang 19) and Fedora 44 (GCC 16 / Clang 22) with `-Wall -Wextra -Werror`, an ASan/UBSan 4096 B ring test (fails before the fix, passes after), 3x100k fuzz runs, `xvfb-run ./run-tests` (`406/406`), `black`, and `pylint`. Applies cleanly to `release4.3`.

Fixes QubesOS/qubes-issues#11377

Tested end to end on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, Fedora 44 qubes): this commit on top of v4.3.15, built as RPMs; qubes ran the PR agent, and their dom0 `qrexec-daemon` was the PR build (installed only while they started). A qube -> qube call with a 4,500-byte service argument is refused on stock 4.3.15 and the caller's `qrexec-daemon` exits (`Error while vchan recv params4(service_name)`), leaving the qube without qrexec until restart; with this change the call is delivered and both daemons stay up. Long dom0 -> qube command lines (5 to 60 KB) already worked on stock, so on Xen the `MSG_EXEC_CMDLINE` part of the change isn't needed for them. Normal calls work with stock, PR and mixed (stock agent, PR daemon) qubes. Not tested live: the libvchan-socket build, and a PR caller calling a stock target with a long argument. Commands and raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1b96483ac18989f83545404d617f3af9ecfe4633/proofs/QubesOS__qubes-core-qrexec__261/README.md

```text
# qube -> qube call with a 4500-byte service argument
stock: Request refused exit=126
       qrexec-daemon.c:184:handle_vchan_error: Error while vchan recv params4(service_name), exiting
       next dom0 call: connect /var/run/qubes/qrexec.e2e-l3-x261s: No such file or directory
PR:    arglen=4500 from=e2e-l3-x261p 8 exit=0
```

In the stock line of the trace below, `caller daemon alive (pid 796620)` is not the qube's daemon (pid 796487, which exited). The check matched a process other than the daemon.



Full traces of the end-to-end runs (verbatim; lab host names removed):

<details><summary>Regression first: normal calls (stock, PR, mixed)</summary>

```text
== 2026-12-12T11:02:10Z dom0 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6
e2e-l3-x261s: agent qubes-core-qrexec-vm-4.3.15-1.fc44.x86_64 daemon pid 796487 exe a6f5ca9908311597
e2e-l3-x261p: agent qubes-core-qrexec-vm-4.3.15-1.fc44.l3pr261.x86_64 daemon pid 792715 exe 4bb4965a7fe8fe49
e2e-l3-x261m: agent qubes-core-qrexec-vm-4.3.15-1.fc44.x86_64 daemon pid 793044 exe 4bb4965a7fe8fe49
e2e-l3-y261p: agent qubes-core-qrexec-vm-4.3.15-1.fc44.l3pr261.x86_64 daemon pid 793330 exe 4bb4965a7fe8fe49
e2e-l3-b: agent qubes-core-qrexec-vm-4.3.15-1.fc44.x86_64 daemon pid 796026 exe a6f5ca9908311597
reference: stock 4.3.15 qrexec-daemon a6f5ca9908311597 (installed now), PR build 4bb4965a7fe8fe49

== regression first: normal calls
e2e-l3-x261s: dom0->qube ok | qube->b arglen=5 from=e2e-l3-x261s 3 
e2e-l3-x261p: dom0->qube ok | qube->b arglen=5 from=e2e-l3-x261p 3 
e2e-l3-x261m: dom0->qube ok | qube->b arglen=5 from=e2e-l3-x261m 3 
e2e-l3-y261p: dom0->qube ok | qube->b arglen=5 from=e2e-l3-y261p 3 
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1b96483ac18989f83545404d617f3af9ecfe4633/proofs/QubesOS__qubes-core-qrexec__261/traces/03-regression-first-normal-calls-stock-pr-m.txt

</details>

<details><summary>Before and after: long command line and long service argument</summary>

```text
== A: dom0 -> qube command line of 5013 bytes (qvm-run, MSG_EXEC_CMDLINE)
e2e-l3-x261s: exit=0 output='5001'; daemon alive (pid 796487); follow-up qvm-run: ok
  daemon log: Server capabilities: body markup true, persistence false Entering loop 
e2e-l3-x261p: exit=0 output='5001'; daemon alive (pid 792715); follow-up qvm-run: ok
  daemon log: Server capabilities: body markup true, persistence false Entering loop 
e2e-l3-x261m: exit=0 output='5001'; daemon alive (pid 793044); follow-up qvm-run: ok
  daemon log: Server capabilities: body markup true, persistence false Entering loop 

== B: qube -> qube call with a 4500-byte service argument (MSG_TRIGGER_SERVICE3 + MSG_EXEC_CMDLINE)
e2e-l3-x261p -> e2e-l3-y261p: arglen=4500 from=e2e-l3-x261p 8 exit=0
  caller daemon alive (pid 792715); target daemon alive (pid 793330)
  caller daemon log: Server capabilities: body markup true, persistence false Entering loop 
e2e-l3-x261s -> e2e-l3-b: Request refused exit=126
  caller daemon alive (pid 796620); target daemon alive (pid 796026)
  caller daemon log: Entering loop 2026-12-12 11:02:43.156 qrexec-daemon[796487]: qrexec-daemon.c:184:handle_vchan_error: Error while vchan recv params4(service_name), exiting 
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1b96483ac18989f83545404d617f3af9ecfe4633/proofs/QubesOS__qubes-core-qrexec__261/traces/04-before-and-after-long-command-line-and-l.txt

</details>

<details><summary>After the long calls; extra stock run with 8-60 KB command lines</summary>

```text
== after: normal calls
e2e-l3-x261s: 2026-12-12 11:02:43.745 qrexec-client[797522]: qrexec-daemon-common.c:268:connect_unix_socket: connect /var/run/qubes/qrexec.e2e-l3-x261s: No such file or directory
e2e-l3-x261p: dom0-call-ok
e2e-l3-x261m: dom0-call-ok
e2e-l3-y261p: dom0-call-ok
== done 2026-12-12T11:03:00Z

== 2026-12-12T11:10:08Z extra: larger dom0 -> qube command lines on stock (e2e-l3-x261s, stock agent + stock daemon)
cmdline 8013 bytes: exit=0 output=8001; daemon alive
cmdline 20013 bytes: exit=0 output=20001; daemon alive
cmdline 60013 bytes: exit=0 output=60001; daemon alive
Unknown capability x-canonical-private-icon-only detected
Server capabilities: body markup true, persistence false
Entering loop
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1b96483ac18989f83545404d617f3af9ecfe4633/proofs/QubesOS__qubes-core-qrexec__261/traces/05-after-the-long-calls-extra-stock-run-wit.txt

</details>

Written with AI assistance.
