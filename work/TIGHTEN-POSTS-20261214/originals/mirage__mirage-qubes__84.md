Three parsing bugs from #83, each fixed in its own small commit, plus one length check where all messages are read.

`Flow.read_line` returns the first line, then `""` forever. It leaves the `'\n'` at the start of `stdin_buf`, so every later call finds it at index 0. Now the newline is dropped with the line.

Every clipboard message from dom0 is rejected (`Got invalid CLIPBOARD_DATA msg from dom0`). gui-daemon sends the clipboard bytes right after the message header, with `untrusted_len` set to the data length. There is no inner `window_id`/`len` struct (see the `MSG_CLIPBOARD_DATA` paste code in qubes-gui-daemon's `gui-daemon/xside.c`), so the decoder now returns the body as is. The same commit logs only the length, at debug level, instead of a hexdump of the clipboard contents at warning level.

`DB.recv` raises `Not_found` for a path that fills all 64 bytes of the header, because there is no NUL to find. Now the whole field is used. qubesdb-daemon NUL-terminates the paths it sends, so only a malformed message hits this.

`Msg_chan.recv` passes a negative body size (a length field of 2^31 or more) to `String.sub`, which raises `Invalid_argument`. One check there covers QubesDB, GUI and qrexec, since they all read through it. It raises `Failure`, like the vchan read errors in the same function. If you'd rather close the connection and return `Eof` there, as `RExec` does for unknown message types since #45, I can change it.

Upper bounds on message sizes, `start_connection` error handling and checks on dom0-only messages are not in this PR. They are the open questions in #85, so this closes #83.

### Tested

On bare-metal Qubes OS 4.3.2 (Xen 4.19.6, `qubes-db-dom0-4.3.3`, `qubes-core-qrexec-dom0-4.3.15`). A small test unikernel built against `main` and against this branch talks `Qubes.DB`, `Qubes.GUI` and `Qubes.RExec` over real Xen vchan to a throwaway Fedora 44 qube that plays dom0's side (`libvchan` from Python).

| Test | `main` | this branch |
|---|---|---|
| `Flow.read_line` on `alpha\nbeta\n` plus a 60,000-byte line split across chunks | `"alpha"`, then `""` until the test gives up | `"alpha"`, `"beta"`, the 60,000-byte line, then EOF |
| `MSG_CLIPBOARD_DATA` in gui-daemon's format | `Got invalid CLIPBOARD_DATA msg from dom0` | `Clipboard_data: "hello-qubes-clipboard"` |
| QubesDB entry with a 64-byte path, no NUL | `Not_found` | key synced, later writes ACKed |
| negative length field (-1 for QubesDB and qrexec, -5 for GUI) | `Invalid_argument("String.sub / Bytes.sub")` | `Failure("Msg_chan: invalid body size -1")` (and `-5`) |

`qubes-mirage-firewall` 1c582c8 built against this branch runs as a ProxyVM like the `main` build: QubesDB rules sync, dom0's `qubes.SetDateTime` call works (it reads through `Flow.read_line`), and the client's ping, DNS, UDP and HTTP work.

Large positive lengths (100,000 bytes, 20 MiB) behave as on `main`; this branch doesn't add upper bounds. After a bad qrexec length, the test peer's follow-up ping on a new vchan sometimes fails with `libvchan_write returned -1`, on both builds (the record has both runs of the 100,000-byte case). Full record and scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c3e82c0e8fc3087f0211b5ea65fa0f8423a4489e/proofs/mirage__mirage-qubes__84-mv2/README.md

<details><summary>Before: main 9196ab9 (QubesDB, GUI and qrexec cases)</summary>

QubesDB and GUI cases:

```text
$ run_mq84.sh   # db/gui cases, pass base
=== [base] db nonul64 2026-12-12T14:49:03Z ===
unikernel_domid=45 sha256=c4aedfa55745c2b7518dfc786459efd28995b11207f5005c2cd1e21fc93e66d5
[mq84-db] server waiting for domid=45 subcase=nonul64
[mq84-db] got initial cmd ty=2
Traceback (most recent call last):
  File "/root/mq84_peer.py", line 315, in <module>
    run_db(udom, sub)
    ~~~~~~^^^^^^^^^^^
  File "/root/mq84_peer.py", line 102, in run_db
    ack = vchan_read_exact(srv, 72, timeout=3.0)
  File "/root/mq84_peer.py", line 57, in vchan_read_exact
    raise TimeoutError(f"timeout reading {len(buf)}/{n} bytes")
TimeoutError: timeout reading 0/72 bytes
peer_exit=1
unikernel_alive=YES
--- console ---
Logfile Opened
[2026-12-12 14:49:05] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 14:49:05]             |      ___|
[2026-12-12 14:49:05]   __|  _ \  |  _ \ __ \
[2026-12-12 14:49:05] \__ \ (   | | (   |  ) |
[2026-12-12 14:49:05] ____/\___/ _|\___/____/
[2026-12-12 14:49:05] Solo5: Bindings version v0.12.1
[2026-12-12 14:49:05] Solo5: Memory map: 48 MB addressable:
[2026-12-12 14:49:05] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 14:49:05] Solo5:       text @ (0x100000 - 0x291fff)
[2026-12-12 14:49:05] Solo5:     rodata @ (0x292000 - 0x2f3fff)
[2026-12-12 14:49:05] Solo5:       data @ (0x2f4000 - 0x406fff)
[2026-12-12 14:49:05] Solo5:       heap >= 0x407000 < stack < 0x3000000
[2026-12-12 14:49:05] 2026-12-12T14:49:05-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 14:49:05] 2026-12-12T14:49:05-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 14:49:05] 2026-12-12T14:49:05-00:00: [INFO] [qubes.db] connected
[2026-12-12 14:49:05] 2026-12-12T14:49:05-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=44 mode=db
[2026-12-12 14:49:05] 2026-12-12T14:49:05-00:00: [INFO] [unikernel] [MQ84-DB] connecting to peer domid=44
[2026-12-12 14:49:05] 2026-12-12T14:49:05-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 14:49:05] 2026-12-12T14:49:05-00:00: [INFO] [qubes.db] connected
[2026-12-12 14:49:05] 2026-12-12T14:49:05-00:00: [ERROR] [unikernel] [MQ84-DB] failed: Not_found
=== [base] db neg 2026-12-12T14:49:09Z ===
unikernel_domid=46 sha256=c4aedfa55745c2b7518dfc786459efd28995b11207f5005c2cd1e21fc93e66d5
[mq84-db] server waiting for domid=46 subcase=neg
[mq84-db] got initial cmd ty=2
[mq84-db] post-neg is_open=0
unikernel_alive=NO_CRASHED
--- console ---
[2026-12-12 14:49:12] Logfile Opened
[2026-12-12 14:49:12] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 14:49:12]             |      ___|
[2026-12-12 14:49:12]   __|  _ \  |  _ \ __ \
[2026-12-12 14:49:12] \__ \ (   | | (   |  ) |
[2026-12-12 14:49:12] ____/\___/ _|\___/____/
[2026-12-12 14:49:12] Solo5: Bindings version v0.12.1
[2026-12-12 14:49:12] Solo5: Memory map: 48 MB addressable:
[2026-12-12 14:49:12] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 14:49:12] Solo5:       text @ (0x100000 - 0x291fff)
[2026-12-12 14:49:12] Solo5:     rodata @ (0x292000 - 0x2f3fff)
[2026-12-12 14:49:12] Solo5:       data @ (0x2f4000 - 0x406fff)
[2026-12-12 14:49:12] Solo5:       heap >= 0x407000 < stack < 0x3000000
[2026-12-12 14:49:12] 2026-12-12T14:49:12-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 14:49:12] 2026-12-12T14:49:12-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 14:49:12] 2026-12-12T14:49:12-00:00: [INFO] [qubes.db] connected
[2026-12-12 14:49:12] 2026-12-12T14:49:12-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=44 mode=db
[2026-12-12 14:49:12] 2026-12-12T14:49:12-00:00: [INFO] [unikernel] [MQ84-DB] connecting to peer domid=44
[2026-12-12 14:49:12] 2026-12-12T14:49:12-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 14:49:12] 2026-12-12T14:49:12-00:00: [INFO] [qubes.db] connected
[2026-12-12 14:49:12] Fatal error: exception Invalid_argument("String.sub / Bytes.sub")
[2026-12-12 14:49:12] Raised at Stdlib.invalid_arg in file "stdlib.ml", line 30, characters 20-45
[2026-12-12 14:49:12] Called from Stdlib__String.sub in file "string.ml", line 45, characters 2-23
[2026-12-12 14:49:12] Called from Qubes__Msg_chan.Make.read_exactly in file "duniverse/mirage-qubes/lib/msg_chan.ml", line 29, characters 19-45
[2026-12-12 14:49:12] Called from Qubes__Msg_chan.Make.recv.(fun) in file "duniverse/mirage-qubes/lib/msg_chan.ml", line 43, characters 6-50
[2026-12-12 14:49:12] Called from Lwt.Sequential_composition.bind.create_result_promise_and_callback_if_deferred.callback in file "duniverse/lwt/src/core/lwt.ml", line 1853, characters 16-19
[2026-12-12 14:49:12] Solo5: solo5_exit(2) called
=== [base] gui clipboard 2026-12-12T14:49:18Z ===
unikernel_domid=48 sha256=c4aedfa55745c2b7518dfc786459efd28995b11207f5005c2cd1e21fc93e66d5
[mq84-gui] connected proto=0x00010001 subcase=clipboard
[mq84-gui] sent raw MSG_CLIPBOARD_DATA (21 bytes)
unikernel_alive=YES
--- console ---
[2026-12-12 14:49:20] Logfile Opened
[2026-12-12 14:49:20] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 14:49:20]             |      ___|
[2026-12-12 14:49:20]   __|  _ \  |  _ \ __ \
[2026-12-12 14:49:20] \__ \ (   | | (   |  ) |
[2026-12-12 14:49:20] ____/\___/ _|\___/____/
[2026-12-12 14:49:20] Solo5: Bindings version v0.12.1
[2026-12-12 14:49:20] Solo5: Memory map: 48 MB addressable:
[2026-12-12 14:49:20] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 14:49:20] Solo5:       text @ (0x100000 - 0x291fff)
[2026-12-12 14:49:20] Solo5:     rodata @ (0x292000 - 0x2f3fff)
[2026-12-12 14:49:20] Solo5:       data @ (0x2f4000 - 0x406fff)
[2026-12-12 14:49:20] Solo5:       heap >= 0x407000 < stack < 0x3000000
[2026-12-12 14:49:20] 2026-12-12T14:49:20-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 14:49:20] 2026-12-12T14:49:20-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 14:49:20] 2026-12-12T14:49:20-00:00: [INFO] [qubes.db] connected
[2026-12-12 14:49:20] 2026-12-12T14:49:20-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=44 mode=gui
[2026-12-12 14:49:20] 2026-12-12T14:49:20-00:00: [INFO] [unikernel] [MQ84-GUI] waiting for peer domid=44
[2026-12-12 14:49:20] 2026-12-12T14:49:20-00:00: [INFO] [qubes.gui] waiting for client...
[2026-12-12 14:49:21] 2026-12-12T14:49:21-00:00: [INFO] [qubes.gui] client connected (screen size: 1920x1080 depth: 24 mem: 4096x)
[2026-12-12 14:49:21] 2026-12-12T14:49:21-00:00: [INFO] [unikernel] [MQ84-GUI] connected to peer domid=44
[2026-12-12 14:49:22] 2026-12-12T14:49:22-00:00: [WARNING] [qubes.gui] Event: CLIPBOARD_DATA: 6865 6c6c 6f2d 7175  6265 732d 636c 6970  626f 6172 64
[2026-12-12 14:49:22] 2026-12-12T14:49:22-00:00: [WARNING] [application] Got invalid CLIPBOARD_DATA msg from dom0
[2026-12-12 14:49:22] 2026-12-12T14:49:22-00:00: [INFO] [qubes.gui] debug_window [0]: UNIT
[2026-12-12 14:49:22] 2026-12-12T14:49:22-00:00: [ERROR] [unikernel] [MQ84-GUI] failed: Failure("End-of-file from GUId in dom0")
=== [base] gui neg 2026-12-12T14:49:23Z ===
unikernel_domid=49 sha256=c4aedfa55745c2b7518dfc786459efd28995b11207f5005c2cd1e21fc93e66d5
[mq84-gui] connected proto=0x00010001 subcase=neg
[mq84-gui] sent negative GUI header (-5)
unikernel_alive=YES
--- console ---
[2026-12-12 14:49:26] Logfile Opened
[2026-12-12 14:49:26] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 14:49:26]             |      ___|
[2026-12-12 14:49:26]   __|  _ \  |  _ \ __ \
[2026-12-12 14:49:26] \__ \ (   | | (   |  ) |
[2026-12-12 14:49:26] ____/\___/ _|\___/____/
[2026-12-12 14:49:26] Solo5: Bindings version v0.12.1
[2026-12-12 14:49:26] Solo5: Memory map: 48 MB addressable:
[2026-12-12 14:49:26] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 14:49:26] Solo5:       text @ (0x100000 - 0x291fff)
[2026-12-12 14:49:26] Solo5:     rodata @ (0x292000 - 0x2f3fff)
[2026-12-12 14:49:26] Solo5:       data @ (0x2f4000 - 0x406fff)
[2026-12-12 14:49:26] Solo5:       heap >= 0x407000 < stack < 0x3000000
[2026-12-12 14:49:26] 2026-12-12T14:49:26-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 14:49:26] 2026-12-12T14:49:26-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 14:49:26] 2026-12-12T14:49:26-00:00: [INFO] [qubes.db] connected
[2026-12-12 14:49:26] 2026-12-12T14:49:26-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=44 mode=gui
[2026-12-12 14:49:26] 2026-12-12T14:49:26-00:00: [INFO] [unikernel] [MQ84-GUI] waiting for peer domid=44
[2026-12-12 14:49:26] 2026-12-12T14:49:26-00:00: [INFO] [qubes.gui] waiting for client...
[2026-12-12 14:49:27] 2026-12-12T14:49:27-00:00: [INFO] [qubes.gui] client connected (screen size: 1920x1080 depth: 24 mem: 4096x)
[2026-12-12 14:49:27] 2026-12-12T14:49:27-00:00: [INFO] [unikernel] [MQ84-GUI] connected to peer domid=44
[2026-12-12 14:49:27] 2026-12-12T14:49:27-00:00: [ERROR] [unikernel] [MQ84-GUI] failed: Invalid_argument("String.sub / Bytes.sub")
```

qrexec cases:

```text
$ run_rexec.sh   # rexec cases, pass base
=== [base] rexec readlines 2026-12-12T14:52:42Z ===
unikernel_domid=71 sha256=c4aedfa55745c2b7518dfc786459efd28995b11207f5005c2cd1e21fc93e66d5
[mq84-rexec] control handshake OK mydom=70 udom=71 subcase=readlines
[mq84-rexec] stream 0x191: LINE:0:5:alpha
[mq84-rexec] stream 0x191: LINE:1:0:
[mq84-rexec] stream 0x191: LINE:2:0:
[mq84-rexec] stream 0x191: LINE:3:0:
[mq84-rexec] stream 0x191: LINE:4:0:
[mq84-rexec] stream 0x191: LINE:5:0:
[mq84-rexec] stream 0x191: STUCK_CAP_6
[mq84-rexec] exit_code=2
unikernel_alive=YES
--- console ---
Logfile Opened
[2026-12-12 14:52:44] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 14:52:44]             |      ___|
[2026-12-12 14:52:44]   __|  _ \  |  _ \ __ \
[2026-12-12 14:52:44] \__ \ (   | | (   |  ) |
[2026-12-12 14:52:44] ____/\___/ _|\___/____/
[2026-12-12 14:52:44] Solo5: Bindings version v0.12.1
[2026-12-12 14:52:44] Solo5: Memory map: 48 MB addressable:
[2026-12-12 14:52:44] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 14:52:44] Solo5:       text @ (0x100000 - 0x291fff)
[2026-12-12 14:52:44] Solo5:     rodata @ (0x292000 - 0x2f3fff)
[2026-12-12 14:52:44] Solo5:       data @ (0x2f4000 - 0x406fff)
[2026-12-12 14:52:44] Solo5:       heap >= 0x407000 < stack < 0x3000000
[2026-12-12 14:52:44] 2026-12-12T14:52:44-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 14:52:44] 2026-12-12T14:52:44-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 14:52:44] 2026-12-12T14:52:44-00:00: [INFO] [qubes.db] connected
[2026-12-12 14:52:44] 2026-12-12T14:52:44-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=70 mode=rexec
[2026-12-12 14:52:44] 2026-12-12T14:52:44-00:00: [INFO] [unikernel] [MQ84-REXEC] waiting for peer domid=70
[2026-12-12 14:52:45] 2026-12-12T14:52:45-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 14:52:45] 2026-12-12T14:52:45-00:00: [INFO] [unikernel] [MQ84-REXEC] connected to peer domid=70
[2026-12-12 14:52:45] 2026-12-12T14:52:45-00:00: [INFO] [unikernel] [MQ84-REXEC] cmd user="user" cmd="QUBESRPC test.ReadLines peer"
[2026-12-12 14:52:45] 2026-12-12T14:52:45-00:00: [INFO] [unikernel] [MQ84-REXEC] read_line #0 -> len=5 preview="alpha"
[2026-12-12 14:52:45] 2026-12-12T14:52:45-00:00: [INFO] [unikernel] [MQ84-REXEC] read_line #1 -> len=0 preview=""
[2026-12-12 14:52:45] 2026-12-12T14:52:45-00:00: [INFO] [unikernel] [MQ84-REXEC] read_line #2 -> len=0 preview=""
[2026-12-12 14:52:45] 2026-12-12T14:52:45-00:00: [INFO] [unikernel] [MQ84-REXEC] read_line #3 -> len=0 preview=""
[2026-12-12 14:52:45] 2026-12-12T14:52:45-00:00: [INFO] [unikernel] [MQ84-REXEC] read_line #4 -> len=0 preview=""
[2026-12-12 14:52:45] 2026-12-12T14:52:45-00:00: [INFO] [unikernel] [MQ84-REXEC] read_line #5 -> len=0 preview=""
[2026-12-12 14:52:45] 2026-12-12T14:52:45-00:00: [WARNING] [unikernel] [MQ84-REXEC] read_line loop hit cap=6 (stuck on newline)
[2026-12-12 14:52:45] 2026-12-12T14:52:45-00:00: [INFO] [qubes.rexec] dom0 rexec vchan connection closed; ending listen loop
[2026-12-12 14:52:45] 2026-12-12T14:52:45-00:00: [INFO] [unikernel] [MQ84-REXEC] listen ended normally
=== [base] rexec negframe 2026-12-12T14:52:51Z ===
unikernel_domid=73 sha256=c4aedfa55745c2b7518dfc786459efd28995b11207f5005c2cd1e21fc93e66d5
[mq84-rexec] control handshake OK mydom=70 udom=73 subcase=negframe
[mq84-rexec] sent negframe len=-1, data_is_open=0
Traceback (most recent call last):
  File "/root/mq84_rexec_peer.py", line 250, in <module>
    run_rexec(int(udom_s), sub)
    ~~~~~~~~~^^^^^^^^^^^^^^^^^^
  File "/root/mq84_rexec_peer.py", line 241, in run_rexec
    pong, rc = do_ping(c, mydom, 526)
               ~~~~~~~^^^^^^^^^^^^^^^
  File "/root/mq84_rexec_peer.py", line 123, in do_ping
    vchan_write_all(dsrv, qr_pkt(0x190, b""))
    ~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/root/mq84_rexec_peer.py", line 43, in vchan_write_all
    raise RuntimeError(f"libvchan_write returned {rc}")
RuntimeError: libvchan_write returned -1
peer_exit=1
unikernel_alive=YES
--- console ---
[2026-12-12 14:52:53] Logfile Opened
[2026-12-12 14:52:53] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 14:52:53]             |      ___|
[2026-12-12 14:52:53]   __|  _ \  |  _ \ __ \
[2026-12-12 14:52:53] \__ \ (   | | (   |  ) |
[2026-12-12 14:52:53] ____/\___/ _|\___/____/
[2026-12-12 14:52:53] Solo5: Bindings version v0.12.1
[2026-12-12 14:52:53] Solo5: Memory map: 48 MB addressable:
[2026-12-12 14:52:53] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 14:52:53] Solo5:       text @ (0x100000 - 0x291fff)
[2026-12-12 14:52:53] Solo5:     rodata @ (0x292000 - 0x2f3fff)
[2026-12-12 14:52:53] Solo5:       data @ (0x2f4000 - 0x406fff)
[2026-12-12 14:52:53] Solo5:       heap >= 0x407000 < stack < 0x3000000
[2026-12-12 14:52:53] 2026-12-12T14:52:53-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 14:52:53] 2026-12-12T14:52:53-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 14:52:53] 2026-12-12T14:52:53-00:00: [INFO] [qubes.db] connected
[2026-12-12 14:52:53] 2026-12-12T14:52:53-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=70 mode=rexec
[2026-12-12 14:52:53] 2026-12-12T14:52:53-00:00: [INFO] [unikernel] [MQ84-REXEC] waiting for peer domid=70
[2026-12-12 14:52:54] 2026-12-12T14:52:54-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 14:52:54] 2026-12-12T14:52:54-00:00: [INFO] [unikernel] [MQ84-REXEC] connected to peer domid=70
[2026-12-12 14:52:54] 2026-12-12T14:52:54-00:00: [INFO] [unikernel] [MQ84-REXEC] cmd user="user" cmd="QUBESRPC test.ReadLines peer"
[2026-12-12 14:52:54] 2026-12-12T14:52:54-00:00: [WARNING] [unikernel] [MQ84-REXEC] read_line exn: Invalid_argument("String.sub / Bytes.sub")
[2026-12-12 14:52:55] 2026-12-12T14:52:55-00:00: [INFO] [unikernel] [MQ84-REXEC] cmd user="user" cmd="QUBESRPC test.Ping peer"
[2026-12-12 14:52:55] 2026-12-12T14:52:55-00:00: [INFO] [qubes.rexec] dom0 rexec vchan connection closed; ending listen loop
[2026-12-12 14:52:55] 2026-12-12T14:52:55-00:00: [INFO] [unikernel] [MQ84-REXEC] listen ended normally
```

</details>

<details><summary>After: this branch bd97c03 (QubesDB, GUI and qrexec cases)</summary>

QubesDB and GUI cases:

```text
$ run_mq84.sh   # db/gui cases, pass new
=== [new] db nonul64 2026-12-12T14:50:11Z ===
unikernel_domid=55 sha256=56e31a9123ba08f48c0915a8ff52c496c2112953edfad5f293b7233e6a0bba30
[mq84-db] server waiting for domid=55 subcase=nonul64
[mq84-db] got initial cmd ty=2
[mq84-db] got ACK ty=7 path=b'/live/after64'
unikernel_alive=NO_CRASHED
--- console ---
[2026-12-12 14:50:13] Logfile Opened
[2026-12-12 14:50:13] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 14:50:13]             |      ___|
[2026-12-12 14:50:13]   __|  _ \  |  _ \ __ \
[2026-12-12 14:50:13] \__ \ (   | | (   |  ) |
[2026-12-12 14:50:13] ____/\___/ _|\___/____/
[2026-12-12 14:50:13] Solo5: Bindings version v0.12.1
[2026-12-12 14:50:13] Solo5: Memory map: 48 MB addressable:
[2026-12-12 14:50:13] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 14:50:13] Solo5:       text @ (0x100000 - 0x291fff)
[2026-12-12 14:50:13] Solo5:     rodata @ (0x292000 - 0x2f3fff)
[2026-12-12 14:50:13] Solo5:       data @ (0x2f4000 - 0x406fff)
[2026-12-12 14:50:13] Solo5:       heap >= 0x407000 < stack < 0x3000000
[2026-12-12 14:50:13] 2026-12-12T14:50:13-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 14:50:13] 2026-12-12T14:50:13-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 14:50:13] 2026-12-12T14:50:13-00:00: [INFO] [qubes.db] connected
[2026-12-12 14:50:13] 2026-12-12T14:50:13-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=44 mode=db
[2026-12-12 14:50:13] 2026-12-12T14:50:13-00:00: [INFO] [unikernel] [MQ84-DB] connecting to peer domid=44
[2026-12-12 14:50:13] 2026-12-12T14:50:13-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 14:50:14] 2026-12-12T14:50:14-00:00: [INFO] [qubes.db] connected
[2026-12-12 14:50:14] 2026-12-12T14:50:14-00:00: [INFO] [unikernel] [MQ84-DB] synced key_len=64 key="/test/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa" val="val64"
[2026-12-12 14:50:14] 2026-12-12T14:50:14-00:00: [INFO] [qubes.db] got update: "/live/after64" = "alive"
[2026-12-12 14:50:14] 2026-12-12T14:50:14-00:00: [INFO] [unikernel] [MQ84-DB] update key_len=13 key="/live/after64" val="alive"
[2026-12-12 14:50:14] Fatal error: exception Failure("qubesdb-agent: end-of-file from QubesDB!")
[2026-12-12 14:50:14] Raised at Stdlib.failwith in file "stdlib.ml", line 29, characters 17-33
[2026-12-12 14:50:14] Called from Lwt.Sequential_composition.bind.create_result_promise_and_callback_if_deferred.callback in file "duniverse/lwt/src/core/lwt.ml", line 1853, characters 16-19
[2026-12-12 14:50:14] Solo5: solo5_exit(2) called
=== [new] db neg 2026-12-12T14:50:15Z ===
unikernel_domid=56 sha256=56e31a9123ba08f48c0915a8ff52c496c2112953edfad5f293b7233e6a0bba30
[mq84-db] server waiting for domid=56 subcase=neg
[mq84-db] got initial cmd ty=2
[mq84-db] post-neg is_open=0
unikernel_alive=NO_CRASHED
--- console ---
[2026-12-12 14:50:17] Logfile Opened
[2026-12-12 14:50:17] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 14:50:17]             |      ___|
[2026-12-12 14:50:17]   __|  _ \  |  _ \ __ \
[2026-12-12 14:50:17] \__ \ (   | | (   |  ) |
[2026-12-12 14:50:17] ____/\___/ _|\___/____/
[2026-12-12 14:50:17] Solo5: Bindings version v0.12.1
[2026-12-12 14:50:17] Solo5: Memory map: 48 MB addressable:
[2026-12-12 14:50:17] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 14:50:17] Solo5:       text @ (0x100000 - 0x291fff)
[2026-12-12 14:50:17] Solo5:     rodata @ (0x292000 - 0x2f3fff)
[2026-12-12 14:50:17] Solo5:       data @ (0x2f4000 - 0x406fff)
[2026-12-12 14:50:17] Solo5:       heap >= 0x407000 < stack < 0x3000000
[2026-12-12 14:50:17] 2026-12-12T14:50:17-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 14:50:17] 2026-12-12T14:50:17-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 14:50:17] 2026-12-12T14:50:17-00:00: [INFO] [qubes.db] connected
[2026-12-12 14:50:17] 2026-12-12T14:50:17-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=44 mode=db
[2026-12-12 14:50:17] 2026-12-12T14:50:17-00:00: [INFO] [unikernel] [MQ84-DB] connecting to peer domid=44
[2026-12-12 14:50:17] 2026-12-12T14:50:17-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 14:50:17] 2026-12-12T14:50:17-00:00: [INFO] [qubes.db] connected
[2026-12-12 14:50:17] Fatal error: exception Failure("Msg_chan: invalid body size -1")
[2026-12-12 14:50:17] Raised at Xs_protocol.response in file "duniverse/ocaml-xenstore/core/xs_protocol.ml", line 697, characters 13-28
[2026-12-12 14:50:17] Called from Xs_client_lwt.Client.rpc.(fun) in file "duniverse/ocaml-xenstore/client_lwt/xs_client_lwt.ml", line 303, characters 29-66
[2026-12-12 14:50:17] Called from Lwt.Sequential_composition.bind.create_result_promise_and_callback_if_deferred.callback in file "duniverse/lwt/src/core/lwt.ml", line 1853, characters 16-19
[2026-12-12 14:50:17] Solo5: solo5_exit(2) called
=== [new] gui clipboard 2026-12-12T14:50:23Z ===
unikernel_domid=58 sha256=56e31a9123ba08f48c0915a8ff52c496c2112953edfad5f293b7233e6a0bba30
[mq84-gui] connected proto=0x00010001 subcase=clipboard
[mq84-gui] sent raw MSG_CLIPBOARD_DATA (21 bytes)
unikernel_alive=YES
--- console ---
[2026-12-12 14:50:25] Logfile Opened
[2026-12-12 14:50:25] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 14:50:25]             |      ___|
[2026-12-12 14:50:25]   __|  _ \  |  _ \ __ \
[2026-12-12 14:50:25] \__ \ (   | | (   |  ) |
[2026-12-12 14:50:25] ____/\___/ _|\___/____/
[2026-12-12 14:50:25] Solo5: Bindings version v0.12.1
[2026-12-12 14:50:25] Solo5: Memory map: 48 MB addressable:
[2026-12-12 14:50:25] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 14:50:25] Solo5:       text @ (0x100000 - 0x291fff)
[2026-12-12 14:50:25] Solo5:     rodata @ (0x292000 - 0x2f3fff)
[2026-12-12 14:50:25] Solo5:       data @ (0x2f4000 - 0x406fff)
[2026-12-12 14:50:25] Solo5:       heap >= 0x407000 < stack < 0x3000000
[2026-12-12 14:50:25] 2026-12-12T14:50:25-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 14:50:25] 2026-12-12T14:50:25-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 14:50:25] 2026-12-12T14:50:25-00:00: [INFO] [qubes.db] connected
[2026-12-12 14:50:25] 2026-12-12T14:50:25-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=44 mode=gui
[2026-12-12 14:50:25] 2026-12-12T14:50:25-00:00: [INFO] [unikernel] [MQ84-GUI] waiting for peer domid=44
[2026-12-12 14:50:25] 2026-12-12T14:50:25-00:00: [INFO] [qubes.gui] waiting for client...
[2026-12-12 14:50:26] 2026-12-12T14:50:26-00:00: [INFO] [qubes.gui] client connected (screen size: 1920x1080 depth: 24 mem: 4096x)
[2026-12-12 14:50:26] 2026-12-12T14:50:26-00:00: [INFO] [unikernel] [MQ84-GUI] connected to peer domid=44
[2026-12-12 14:50:26] 2026-12-12T14:50:26-00:00: [INFO] [qubes.gui] debug_window [0]: Clipboard_data: "hello-qubes-clipboard"
[2026-12-12 14:50:27] 2026-12-12T14:50:27-00:00: [ERROR] [unikernel] [MQ84-GUI] failed: Failure("End-of-file from GUId in dom0")
=== [new] gui neg 2026-12-12T14:50:28Z ===
unikernel_domid=59 sha256=56e31a9123ba08f48c0915a8ff52c496c2112953edfad5f293b7233e6a0bba30
[mq84-gui] connected proto=0x00010001 subcase=neg
[mq84-gui] sent negative GUI header (-5)
unikernel_alive=YES
--- console ---
[2026-12-12 14:50:31] Logfile Opened
[2026-12-12 14:50:31] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 14:50:31]             |      ___|
[2026-12-12 14:50:31]   __|  _ \  |  _ \ __ \
[2026-12-12 14:50:31] \__ \ (   | | (   |  ) |
[2026-12-12 14:50:31] ____/\___/ _|\___/____/
[2026-12-12 14:50:31] Solo5: Bindings version v0.12.1
[2026-12-12 14:50:31] Solo5: Memory map: 48 MB addressable:
[2026-12-12 14:50:31] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 14:50:31] Solo5:       text @ (0x100000 - 0x291fff)
[2026-12-12 14:50:31] Solo5:     rodata @ (0x292000 - 0x2f3fff)
[2026-12-12 14:50:31] Solo5:       data @ (0x2f4000 - 0x406fff)
[2026-12-12 14:50:31] Solo5:       heap >= 0x407000 < stack < 0x3000000
[2026-12-12 14:50:31] 2026-12-12T14:50:31-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 14:50:31] 2026-12-12T14:50:31-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 14:50:31] 2026-12-12T14:50:31-00:00: [INFO] [qubes.db] connected
[2026-12-12 14:50:31] 2026-12-12T14:50:31-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=44 mode=gui
[2026-12-12 14:50:31] 2026-12-12T14:50:31-00:00: [INFO] [unikernel] [MQ84-GUI] waiting for peer domid=44
[2026-12-12 14:50:31] 2026-12-12T14:50:31-00:00: [INFO] [qubes.gui] waiting for client...
[2026-12-12 14:50:32] 2026-12-12T14:50:32-00:00: [INFO] [qubes.gui] client connected (screen size: 1920x1080 depth: 24 mem: 4096x)
[2026-12-12 14:50:32] 2026-12-12T14:50:32-00:00: [INFO] [unikernel] [MQ84-GUI] connected to peer domid=44
[2026-12-12 14:50:32] 2026-12-12T14:50:32-00:00: [ERROR] [unikernel] [MQ84-GUI] failed: Failure("Msg_chan: invalid body size -5")
```

qrexec cases:

```text
$ run_rexec.sh   # rexec cases, pass new
=== [new] rexec readlines 2026-12-12T14:53:02Z ===
unikernel_domid=75 sha256=56e31a9123ba08f48c0915a8ff52c496c2112953edfad5f293b7233e6a0bba30
[mq84-rexec] control handshake OK mydom=70 udom=75 subcase=readlines
[mq84-rexec] stream 0x191: LINE:0:5:alpha
[mq84-rexec] stream 0x191: LINE:1:4:beta
[mq84-rexec] stream 0x191: LINE:2:60000:AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA...
[mq84-rexec] stream 0x191: EOF:3
[mq84-rexec] exit_code=0
unikernel_alive=YES
--- console ---
[2026-12-12 14:53:05] Logfile Opened
[2026-12-12 14:53:05] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 14:53:05]             |      ___|
[2026-12-12 14:53:05]   __|  _ \  |  _ \ __ \
[2026-12-12 14:53:05] \__ \ (   | | (   |  ) |
[2026-12-12 14:53:05] ____/\___/ _|\___/____/
[2026-12-12 14:53:05] Solo5: Bindings version v0.12.1
[2026-12-12 14:53:05] Solo5: Memory map: 48 MB addressable:
[2026-12-12 14:53:05] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 14:53:05] Solo5:       text @ (0x100000 - 0x291fff)
[2026-12-12 14:53:05] Solo5:     rodata @ (0x292000 - 0x2f3fff)
[2026-12-12 14:53:05] Solo5:       data @ (0x2f4000 - 0x406fff)
[2026-12-12 14:53:05] Solo5:       heap >= 0x407000 < stack < 0x3000000
[2026-12-12 14:53:05] 2026-12-12T14:53:05-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 14:53:05] 2026-12-12T14:53:05-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 14:53:05] 2026-12-12T14:53:05-00:00: [INFO] [qubes.db] connected
[2026-12-12 14:53:05] 2026-12-12T14:53:05-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=70 mode=rexec
[2026-12-12 14:53:05] 2026-12-12T14:53:05-00:00: [INFO] [unikernel] [MQ84-REXEC] waiting for peer domid=70
[2026-12-12 14:53:06] 2026-12-12T14:53:06-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 14:53:06] 2026-12-12T14:53:06-00:00: [INFO] [unikernel] [MQ84-REXEC] connected to peer domid=70
[2026-12-12 14:53:06] 2026-12-12T14:53:06-00:00: [INFO] [unikernel] [MQ84-REXEC] cmd user="user" cmd="QUBESRPC test.ReadLines peer"
[2026-12-12 14:53:06] 2026-12-12T14:53:06-00:00: [INFO] [unikernel] [MQ84-REXEC] read_line #0 -> len=5 preview="alpha"
[2026-12-12 14:53:06] 2026-12-12T14:53:06-00:00: [INFO] [unikernel] [MQ84-REXEC] read_line #1 -> len=4 preview="beta"
[2026-12-12 14:53:06] 2026-12-12T14:53:06-00:00: [INFO] [unikernel] [MQ84-REXEC] read_line #2 -> len=60000 preview="AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA..."
[2026-12-12 14:53:06] 2026-12-12T14:53:06-00:00: [INFO] [unikernel] [MQ84-REXEC] read_line #3 -> EOF
[2026-12-12 14:53:06] 2026-12-12T14:53:06-00:00: [INFO] [qubes.rexec] dom0 rexec vchan connection closed; ending listen loop
[2026-12-12 14:53:06] 2026-12-12T14:53:06-00:00: [INFO] [unikernel] [MQ84-REXEC] listen ended normally
=== [new] rexec negframe 2026-12-12T14:53:12Z ===
unikernel_domid=77 sha256=56e31a9123ba08f48c0915a8ff52c496c2112953edfad5f293b7233e6a0bba30
[mq84-rexec] control handshake OK mydom=70 udom=77 subcase=negframe
[mq84-rexec] sent negframe len=-1, data_is_open=0
Traceback (most recent call last):
  File "/root/mq84_rexec_peer.py", line 250, in <module>
    run_rexec(int(udom_s), sub)
    ~~~~~~~~~^^^^^^^^^^^^^^^^^^
  File "/root/mq84_rexec_peer.py", line 241, in run_rexec
    pong, rc = do_ping(c, mydom, 526)
               ~~~~~~~^^^^^^^^^^^^^^^
  File "/root/mq84_rexec_peer.py", line 123, in do_ping
    vchan_write_all(dsrv, qr_pkt(0x190, b""))
    ~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/root/mq84_rexec_peer.py", line 43, in vchan_write_all
    raise RuntimeError(f"libvchan_write returned {rc}")
RuntimeError: libvchan_write returned -1
peer_exit=1
unikernel_alive=YES
--- console ---
[2026-12-12 14:53:15] Logfile Opened
[2026-12-12 14:53:15] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 14:53:15]             |      ___|
[2026-12-12 14:53:15]   __|  _ \  |  _ \ __ \
[2026-12-12 14:53:15] \__ \ (   | | (   |  ) |
[2026-12-12 14:53:15] ____/\___/ _|\___/____/
[2026-12-12 14:53:15] Solo5: Bindings version v0.12.1
[2026-12-12 14:53:15] Solo5: Memory map: 48 MB addressable:
[2026-12-12 14:53:15] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 14:53:15] Solo5:       text @ (0x100000 - 0x291fff)
[2026-12-12 14:53:15] Solo5:     rodata @ (0x292000 - 0x2f3fff)
[2026-12-12 14:53:15] Solo5:       data @ (0x2f4000 - 0x406fff)
[2026-12-12 14:53:15] Solo5:       heap >= 0x407000 < stack < 0x3000000
[2026-12-12 14:53:15] 2026-12-12T14:53:15-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 14:53:15] 2026-12-12T14:53:15-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 14:53:15] 2026-12-12T14:53:15-00:00: [INFO] [qubes.db] connected
[2026-12-12 14:53:15] 2026-12-12T14:53:15-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=70 mode=rexec
[2026-12-12 14:53:15] 2026-12-12T14:53:15-00:00: [INFO] [unikernel] [MQ84-REXEC] waiting for peer domid=70
[2026-12-12 14:53:16] 2026-12-12T14:53:16-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 14:53:16] 2026-12-12T14:53:16-00:00: [INFO] [unikernel] [MQ84-REXEC] connected to peer domid=70
[2026-12-12 14:53:16] 2026-12-12T14:53:16-00:00: [INFO] [unikernel] [MQ84-REXEC] cmd user="user" cmd="QUBESRPC test.ReadLines peer"
[2026-12-12 14:53:16] 2026-12-12T14:53:16-00:00: [WARNING] [unikernel] [MQ84-REXEC] read_line exn: Failure("Msg_chan: invalid body size -1")
[2026-12-12 14:53:17] 2026-12-12T14:53:17-00:00: [INFO] [unikernel] [MQ84-REXEC] cmd user="user" cmd="QUBESRPC test.Ping peer"
[2026-12-12 14:53:17] 2026-12-12T14:53:17-00:00: [INFO] [qubes.rexec] dom0 rexec vchan connection closed; ending listen loop
[2026-12-12 14:53:17] 2026-12-12T14:53:17-00:00: [INFO] [unikernel] [MQ84-REXEC] listen ended normally
```

</details>

<details><summary>Regression: qubes-mirage-firewall 1c582c8 as ProxyVM, built against main and against this branch</summary>

Built against `main`:

```text
$ run_mq84.sh   # part 2, pass base
=== Firewall Regression [base] (e2e-mv2-mqfw-base) 2026-12-12T14:51:32Z ===
4c3e49ece3e085c8c91dd1eec0a0dd25538b091e230b2d63af3e125c6d9a0280  /var/lib/qubes/vm-kernels/e2e-mv2-mqfw-base/vmlinuz
[fw_regression_base] ping_198.51.100.7: rc=0 2 packets transmitted, 2 received, 0% packet loss, time 1034ms
[fw_regression_base] dns_query: OK(ip=198.51.100.7)
[fw_regression_base] udp_echo: OK(b'ECHO:good-udp')
[fw_regression_base] http_get: OK('SMR_OK!')
SetDateTime_rc=0
[2026-12-12 14:51:33] 2026-12-12T14:51:33-00:00: [INFO] [unikernel] QubesDB and qrexec agents connected in 0.020 s
[2026-12-12 14:51:38] 2026-12-12T14:51:38-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.9
[2026-12-12 14:51:43] 2026-12-12T14:51:43-00:00: [INFO] [command] TODO: set time to "2026-12-12 10:45:00"
```

Built against this branch:

```text
$ run_mq84.sh   # part 2, pass new
=== Firewall Regression [new] (e2e-mv2-mqfw-new) 2026-12-12T14:51:43Z ===
fbf2893c3fd6da9fd32d1e668018979355cd7962eb98027be7b61d500e846ed9  /var/lib/qubes/vm-kernels/e2e-mv2-mqfw-new/vmlinuz
[fw_regression_new] ping_198.51.100.7: rc=0 2 packets transmitted, 2 received, 0% packet loss, time 1015ms
[fw_regression_new] dns_query: OK(ip=198.51.100.7)
[fw_regression_new] udp_echo: OK(b'ECHO:good-udp')
[fw_regression_new] http_get: OK('SMR_OK!')
SetDateTime_rc=0
[2026-12-12 14:51:47] 2026-12-12T14:51:47-00:00: [INFO] [unikernel] QubesDB and qrexec agents connected in 0.020 s
[2026-12-12 14:51:51] 2026-12-12T14:51:51-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.9
[2026-12-12 14:51:56] 2026-12-12T14:51:56-00:00: [INFO] [command] TODO: set time to "2026-12-12 10:45:00"
```

</details>

Written with AI assistance.
