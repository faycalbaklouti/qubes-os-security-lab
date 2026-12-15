<details><summary>Environment and versions</summary>

```text
date_utc: 2026-12-12T11:18:30Z
pr: mirage/mirage-qubes#84
base_sha: 9196ab92f6d7cf9bf981d9afe6d32323eb0f8d15
head_sha: 96213ff1b063ff7fd4ea479f401a58d60a31294c
dom0_uname: 6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
qubes-core-dom0-4.3.53-1.fc41.noarch
xen-hypervisor-4.19.6-7.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
qubes-db-dom0-4.3.3-1.fc41.x86_64
peer_domid=1189
qubes-libvchan-xen-4.2.8-1.fc44.x86_64
xen-runtime-4.21.2-6.fc44.x86_64
python3-3.14.10-2.fc44.x86_64
```

</details>

<details><summary>Before: mirage-qubes main 9196ab92 (peer-test PVH unikernel c4aedfa5...)</summary>

```text
=== [base] db nonul64 2026-12-12T11:26:24Z ===
unikernel_domid=1190 sha256=c4aedfa55745c2b7518dfc786459efd28995b11207f5005c2cd1e21fc93e66d5
[mq84-db] server waiting for domid=1190 subcase=nonul64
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
[2026-12-12 11:26:27] Logfile Opened
[2026-12-12 11:26:28] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 11:26:28]             |      ___|
[2026-12-12 11:26:28]   __|  _ \  |  _ \ __ \
[2026-12-12 11:26:28] \__ \ (   | | (   |  ) |
[2026-12-12 11:26:28] ____/\___/ _|\___/____/
[2026-12-12 11:26:28] Solo5: Bindings version v0.12.1
[2026-12-12 11:26:28] Solo5: Memory map: 48 MB addressable:
[2026-12-12 11:26:28] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 11:26:28] Solo5:       text @ (0x100000 - 0x291fff)
[2026-12-12 11:26:28] Solo5:     rodata @ (0x292000 - 0x2f3fff)
[2026-12-12 11:26:28] Solo5:       data @ (0x2f4000 - 0x406fff)
[2026-12-12 11:26:28] Solo5:       heap >= 0x407000 < stack < 0x3000000
[2026-12-12 11:26:28] 2026-12-12T11:26:28-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:26:28] 2026-12-12T11:26:28-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 11:26:28] 2026-12-12T11:26:28-00:00: [INFO] [qubes.db] connected
[2026-12-12 11:26:28] 2026-12-12T11:26:28-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=1189 mode=db
[2026-12-12 11:26:28] 2026-12-12T11:26:28-00:00: [INFO] [unikernel] [MQ84-DB] connecting to peer domid=1189
[2026-12-12 11:26:28] 2026-12-12T11:26:28-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 11:26:28] 2026-12-12T11:26:28-00:00: [INFO] [qubes.db] connected
[2026-12-12 11:26:28] 2026-12-12T11:26:28-00:00: [ERROR] [unikernel] [MQ84-DB] failed: Not_found

=== [base] db neg 2026-12-12T11:26:33Z ===
unikernel_domid=1191 sha256=c4aedfa55745c2b7518dfc786459efd28995b11207f5005c2cd1e21fc93e66d5
[mq84-db] server waiting for domid=1191 subcase=neg
[mq84-db] got initial cmd ty=2
[mq84-db] post-neg is_open=0
unikernel_alive=NO_CRASHED
--- console ---
[2026-12-12 11:26:39] Logfile Opened
[2026-12-12 11:26:39] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 11:26:39]             |      ___|
[2026-12-12 11:26:39]   __|  _ \  |  _ \ __ \
[2026-12-12 11:26:39] \__ \ (   | | (   |  ) |
[2026-12-12 11:26:39] ____/\___/ _|\___/____/
[2026-12-12 11:26:39] Solo5: Bindings version v0.12.1
[2026-12-12 11:26:39] Solo5: Memory map: 48 MB addressable:
[2026-12-12 11:26:39] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 11:26:39] Solo5:       text @ (0x100000 - 0x291fff)
[2026-12-12 11:26:39] Solo5:     rodata @ (0x292000 - 0x2f3fff)
[2026-12-12 11:26:39] Solo5:       data @ (0x2f4000 - 0x406fff)
[2026-12-12 11:26:39] Solo5:       heap >= 0x407000 < stack < 0x3000000
[2026-12-12 11:26:39] 2026-12-12T11:26:39-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:26:39] 2026-12-12T11:26:39-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 11:26:39] 2026-12-12T11:26:39-00:00: [INFO] [qubes.db] connected
[2026-12-12 11:26:39] 2026-12-12T11:26:39-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=1189 mode=db
[2026-12-12 11:26:39] 2026-12-12T11:26:39-00:00: [INFO] [unikernel] [MQ84-DB] connecting to peer domid=1189
[2026-12-12 11:26:39] 2026-12-12T11:26:39-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 11:26:39] 2026-12-12T11:26:39-00:00: [INFO] [qubes.db] connected
[2026-12-12 11:26:40] Fatal error: exception Invalid_argument("String.sub / Bytes.sub")
[2026-12-12 11:26:40] Raised at Stdlib.invalid_arg in file "stdlib.ml", line 30, characters 20-45
[2026-12-12 11:26:40] Called from Stdlib__String.sub in file "string.ml", line 45, characters 2-23
[2026-12-12 11:26:40] Called from Qubes__Msg_chan.Make.read_exactly in file "duniverse/mirage-qubes/lib/msg_chan.ml", line 29, characters 19-45
[2026-12-12 11:26:40] Called from Qubes__Msg_chan.Make.recv.(fun) in file "duniverse/mirage-qubes/lib/msg_chan.ml", line 43, characters 6-50
[2026-12-12 11:26:40] Called from Lwt.Sequential_composition.bind.create_result_promise_and_callback_if_deferred.callback in file "duniverse/lwt/src/core/lwt.ml", line 1853, characters 16-19
[2026-12-12 11:26:40] Solo5: solo5_exit(2) called

=== [base] db oversize 2026-12-12T11:26:42Z ===
unikernel_domid=1192 sha256=c4aedfa55745c2b7518dfc786459efd28995b11207f5005c2cd1e21fc93e66d5
[mq84-db] server waiting for domid=1192 subcase=oversize
[mq84-db] got initial cmd ty=2
[mq84-db] post-oversize is_open=1
unikernel_alive=NO_CRASHED
--- console ---
[2026-12-12 11:26:44] Logfile Opened
[2026-12-12 11:26:44] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 11:26:44]             |      ___|
[2026-12-12 11:26:44]   __|  _ \  |  _ \ __ \
[2026-12-12 11:26:44] \__ \ (   | | (   |  ) |
[2026-12-12 11:26:44] ____/\___/ _|\___/____/
[2026-12-12 11:26:44] Solo5: Bindings version v0.12.1
[2026-12-12 11:26:44] Solo5: Memory map: 48 MB addressable:
[2026-12-12 11:26:44] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 11:26:44] Solo5:       text @ (0x100000 - 0x291fff)
[2026-12-12 11:26:44] Solo5:     rodata @ (0x292000 - 0x2f3fff)
[2026-12-12 11:26:44] Solo5:       data @ (0x2f4000 - 0x406fff)
[2026-12-12 11:26:44] Solo5:       heap >= 0x407000 < stack < 0x3000000
[2026-12-12 11:26:44] 2026-12-12T11:26:44-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:26:44] 2026-12-12T11:26:44-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 11:26:44] 2026-12-12T11:26:44-00:00: [INFO] [qubes.db] connected
[2026-12-12 11:26:44] 2026-12-12T11:26:44-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=1189 mode=db
[2026-12-12 11:26:44] 2026-12-12T11:26:44-00:00: [INFO] [unikernel] [MQ84-DB] connecting to peer domid=1189
[2026-12-12 11:26:44] 2026-12-12T11:26:44-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 11:26:44] 2026-12-12T11:26:44-00:00: [INFO] [qubes.db] connected
[2026-12-12 11:26:46] Fatal error: exception Failure("qubesdb-agent: end-of-file from QubesDB!")
[2026-12-12 11:26:46] Raised at Stdlib.failwith in file "stdlib.ml", line 29, characters 17-33
[2026-12-12 11:26:46] Called from Lwt.Sequential_composition.bind.create_result_promise_and_callback_if_deferred.callback in file "duniverse/lwt/src/core/lwt.ml", line 1853, characters 16-19
[2026-12-12 11:26:46] Solo5: solo5_exit(2) called

=== [base] gui clipboard 2026-12-12T11:26:47Z ===
unikernel_domid=1194 sha256=c4aedfa55745c2b7518dfc786459efd28995b11207f5005c2cd1e21fc93e66d5
[mq84-gui] connected proto=0x00010001 subcase=clipboard
[mq84-gui] sent raw MSG_CLIPBOARD_DATA (21 bytes)
unikernel_alive=YES
--- console ---
Logfile Opened
[2026-12-12 11:26:50] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 11:26:50]             |      ___|
[2026-12-12 11:26:50]   __|  _ \  |  _ \ __ \
[2026-12-12 11:26:50] \__ \ (   | | (   |  ) |
[2026-12-12 11:26:50] ____/\___/ _|\___/____/
[2026-12-12 11:26:50] Solo5: Bindings version v0.12.1
[2026-12-12 11:26:50] Solo5: Memory map: 48 MB addressable:
[2026-12-12 11:26:50] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 11:26:50] Solo5:       text @ (0x100000 - 0x291fff)
[2026-12-12 11:26:50] Solo5:     rodata @ (0x292000 - 0x2f3fff)
[2026-12-12 11:26:50] Solo5:       data @ (0x2f4000 - 0x406fff)
[2026-12-12 11:26:50] Solo5:       heap >= 0x407000 < stack < 0x3000000
[2026-12-12 11:26:50] 2026-12-12T11:26:50-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:26:50] 2026-12-12T11:26:50-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 11:26:50] 2026-12-12T11:26:50-00:00: [INFO] [qubes.db] connected
[2026-12-12 11:26:50] 2026-12-12T11:26:50-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=1189 mode=gui
[2026-12-12 11:26:50] 2026-12-12T11:26:50-00:00: [INFO] [unikernel] [MQ84-GUI] waiting for peer domid=1189
[2026-12-12 11:26:50] 2026-12-12T11:26:50-00:00: [INFO] [qubes.gui] waiting for client...
[2026-12-12 11:26:51] 2026-12-12T11:26:51-00:00: [INFO] [qubes.gui] client connected (screen size: 1920x1080 depth: 24 mem: 4096x)
[2026-12-12 11:26:51] 2026-12-12T11:26:51-00:00: [INFO] [unikernel] [MQ84-GUI] connected to peer domid=1189
[2026-12-12 11:26:51] 2026-12-12T11:26:51-00:00: [WARNING] [qubes.gui] Event: CLIPBOARD_DATA: 6865 6c6c 6f2d 7175  6265 732d 636c 6970  626f 6172 64
[2026-12-12 11:26:51] 2026-12-12T11:26:51-00:00: [WARNING] [application] Got invalid CLIPBOARD_DATA msg from dom0
[2026-12-12 11:26:51] 2026-12-12T11:26:51-00:00: [INFO] [qubes.gui] debug_window [0]: UNIT
[2026-12-12 11:26:52] 2026-12-12T11:26:52-00:00: [ERROR] [unikernel] [MQ84-GUI] failed: Failure("End-of-file from GUId in dom0")

=== [base] gui neg 2026-12-12T11:26:53Z ===
unikernel_domid=1196 sha256=c4aedfa55745c2b7518dfc786459efd28995b11207f5005c2cd1e21fc93e66d5
[mq84-gui] connected proto=0x00010001 subcase=neg
[mq84-gui] sent negative GUI header (-5)
unikernel_alive=YES
--- console ---
[2026-12-12 11:27:00] Logfile Opened
[2026-12-12 11:27:00] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 11:27:00]             |      ___|
[2026-12-12 11:27:00]   __|  _ \  |  _ \ __ \
[2026-12-12 11:27:00] \__ \ (   | | (   |  ) |
[2026-12-12 11:27:00] ____/\___/ _|\___/____/
[2026-12-12 11:27:00] Solo5: Bindings version v0.12.1
[2026-12-12 11:27:00] Solo5: Memory map: 48 MB addressable:
[2026-12-12 11:27:00] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 11:27:00] Solo5:       text @ (0x100000 - 0x291fff)
[2026-12-12 11:27:00] Solo5:     rodata @ (0x292000 - 0x2f3fff)
[2026-12-12 11:27:00] Solo5:       data @ (0x2f4000 - 0x406fff)
[2026-12-12 11:27:00] Solo5:       heap >= 0x407000 < stack < 0x3000000
[2026-12-12 11:27:00] 2026-12-12T11:27:00-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:27:00] 2026-12-12T11:27:00-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 11:27:00] 2026-12-12T11:27:00-00:00: [INFO] [qubes.db] connected
[2026-12-12 11:27:00] 2026-12-12T11:27:00-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=1189 mode=gui
[2026-12-12 11:27:00] 2026-12-12T11:27:00-00:00: [INFO] [unikernel] [MQ84-GUI] waiting for peer domid=1189
[2026-12-12 11:27:00] 2026-12-12T11:27:00-00:00: [INFO] [qubes.gui] waiting for client...
[2026-12-12 11:27:01] 2026-12-12T11:27:01-00:00: [INFO] [qubes.gui] client connected (screen size: 1920x1080 depth: 24 mem: 4096x)
[2026-12-12 11:27:01] 2026-12-12T11:27:01-00:00: [INFO] [unikernel] [MQ84-GUI] connected to peer domid=1189
[2026-12-12 11:27:01] 2026-12-12T11:27:01-00:00: [ERROR] [unikernel] [MQ84-GUI] failed: Invalid_argument("String.sub / Bytes.sub")

=== [base] gui oversize 2026-12-12T11:27:03Z ===
unikernel_domid=1197 sha256=c4aedfa55745c2b7518dfc786459efd28995b11207f5005c2cd1e21fc93e66d5
[mq84-gui] connected proto=0x00010001 subcase=oversize
[mq84-gui] sent oversized GUI header (20 MiB)
unikernel_alive=YES
--- console ---
Logfile Opened
[2026-12-12 11:27:08] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 11:27:08]             |      ___|
[2026-12-12 11:27:08]   __|  _ \  |  _ \ __ \
[2026-12-12 11:27:08] \__ \ (   | | (   |  ) |
[2026-12-12 11:27:08] ____/\___/ _|\___/____/
[2026-12-12 11:27:08] Solo5: Bindings version v0.12.1
[2026-12-12 11:27:08] Solo5: Memory map: 48 MB addressable:
[2026-12-12 11:27:08] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 11:27:08] Solo5:       text @ (0x100000 - 0x291fff)
[2026-12-12 11:27:08] Solo5:     rodata @ (0x292000 - 0x2f3fff)
[2026-12-12 11:27:08] Solo5:       data @ (0x2f4000 - 0x406fff)
[2026-12-12 11:27:08] Solo5:       heap >= 0x407000 < stack < 0x3000000
[2026-12-12 11:27:08] 2026-12-12T11:27:08-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:27:08] 2026-12-12T11:27:08-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 11:27:08] 2026-12-12T11:27:08-00:00: [INFO] [qubes.db] connected
[2026-12-12 11:27:08] 2026-12-12T11:27:08-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=1189 mode=gui
[2026-12-12 11:27:08] 2026-12-12T11:27:08-00:00: [INFO] [unikernel] [MQ84-GUI] waiting for peer domid=1189
[2026-12-12 11:27:08] 2026-12-12T11:27:08-00:00: [INFO] [qubes.gui] waiting for client...
[2026-12-12 11:27:10] 2026-12-12T11:27:10-00:00: [INFO] [qubes.gui] client connected (screen size: 1920x1080 depth: 24 mem: 4096x)
[2026-12-12 11:27:10] 2026-12-12T11:27:10-00:00: [INFO] [unikernel] [MQ84-GUI] connected to peer domid=1189
[2026-12-12 11:27:11] 2026-12-12T11:27:11-00:00: [ERROR] [unikernel] [MQ84-GUI] failed: Failure("End-of-file from GUId in dom0")

=== [base] rexec readlines 2026-12-12T11:42:18Z ===
unikernel_domid=1264 sha256=c4aedfa55745c2b7518dfc786459efd28995b11207f5005c2cd1e21fc93e66d5
[mq84-rexec] control handshake OK mydom=1263 udom=1264 subcase=readlines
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
[2026-12-12 11:42:24] Logfile Opened
[2026-12-12 11:42:24] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 11:42:24]             |      ___|
[2026-12-12 11:42:24]   __|  _ \  |  _ \ __ \
[2026-12-12 11:42:24] \__ \ (   | | (   |  ) |
[2026-12-12 11:42:24] ____/\___/ _|\___/____/
[2026-12-12 11:42:24] Solo5: Bindings version v0.12.1
[2026-12-12 11:42:24] Solo5: Memory map: 48 MB addressable:
[2026-12-12 11:42:24] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 11:42:24] Solo5:       text @ (0x100000 - 0x291fff)
[2026-12-12 11:42:24] Solo5:     rodata @ (0x292000 - 0x2f3fff)
[2026-12-12 11:42:24] Solo5:       data @ (0x2f4000 - 0x406fff)
[2026-12-12 11:42:24] Solo5:       heap >= 0x407000 < stack < 0x3000000
[2026-12-12 11:42:24] 2026-12-12T11:42:24-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:42:24] 2026-12-12T11:42:24-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 11:42:24] 2026-12-12T11:42:24-00:00: [INFO] [qubes.db] connected
[2026-12-12 11:42:24] 2026-12-12T11:42:24-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=1263 mode=rexec
[2026-12-12 11:42:24] 2026-12-12T11:42:24-00:00: [INFO] [unikernel] [MQ84-REXEC] waiting for peer domid=1263
[2026-12-12 11:42:25] 2026-12-12T11:42:25-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:42:25] 2026-12-12T11:42:25-00:00: [INFO] [unikernel] [MQ84-REXEC] connected to peer domid=1263
[2026-12-12 11:42:25] 2026-12-12T11:42:25-00:00: [INFO] [unikernel] [MQ84-REXEC] cmd user="user" cmd="QUBESRPC test.ReadLines peer"
[2026-12-12 11:42:25] 2026-12-12T11:42:25-00:00: [INFO] [unikernel] [MQ84-REXEC] read_line #0 -> len=5 preview="alpha"
[2026-12-12 11:42:25] 2026-12-12T11:42:25-00:00: [INFO] [unikernel] [MQ84-REXEC] read_line #1 -> len=0 preview=""
[2026-12-12 11:42:25] 2026-12-12T11:42:25-00:00: [INFO] [unikernel] [MQ84-REXEC] read_line #2 -> len=0 preview=""
[2026-12-12 11:42:25] 2026-12-12T11:42:25-00:00: [INFO] [unikernel] [MQ84-REXEC] read_line #3 -> len=0 preview=""
[2026-12-12 11:42:25] 2026-12-12T11:42:25-00:00: [INFO] [unikernel] [MQ84-REXEC] read_line #4 -> len=0 preview=""
[2026-12-12 11:42:25] 2026-12-12T11:42:25-00:00: [INFO] [unikernel] [MQ84-REXEC] read_line #5 -> len=0 preview=""
[2026-12-12 11:42:25] 2026-12-12T11:42:25-00:00: [WARNING] [unikernel] [MQ84-REXEC] read_line loop hit cap=6 (stuck on newline)
[2026-12-12 11:42:25] 2026-12-12T11:42:25-00:00: [INFO] [qubes.rexec] dom0 rexec vchan connection closed; ending listen loop
[2026-12-12 11:42:25] 2026-12-12T11:42:25-00:00: [INFO] [unikernel] [MQ84-REXEC] listen ended normally

=== [base] rexec longline 2026-12-12T11:42:26Z ===
unikernel_domid=1266 sha256=c4aedfa55745c2b7518dfc786459efd28995b11207f5005c2cd1e21fc93e66d5
[mq84-rexec] control handshake OK mydom=1263 udom=1266 subcase=longline
[mq84-rexec] stream 0x191: EOF:0
[mq84-rexec] exit_code=0
unikernel_alive=YES
--- console ---
[2026-12-12 11:42:32] Logfile Opened
[2026-12-12 11:42:32] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 11:42:32]             |      ___|
[2026-12-12 11:42:32]   __|  _ \  |  _ \ __ \
[2026-12-12 11:42:32] \__ \ (   | | (   |  ) |
[2026-12-12 11:42:32] ____/\___/ _|\___/____/
[2026-12-12 11:42:32] Solo5: Bindings version v0.12.1
[2026-12-12 11:42:32] Solo5: Memory map: 48 MB addressable:
[2026-12-12 11:42:32] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 11:42:32] Solo5:       text @ (0x100000 - 0x291fff)
[2026-12-12 11:42:32] Solo5:     rodata @ (0x292000 - 0x2f3fff)
[2026-12-12 11:42:32] Solo5:       data @ (0x2f4000 - 0x406fff)
[2026-12-12 11:42:32] Solo5:       heap >= 0x407000 < stack < 0x3000000
[2026-12-12 11:42:32] 2026-12-12T11:42:32-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:42:32] 2026-12-12T11:42:32-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 11:42:32] 2026-12-12T11:42:32-00:00: [INFO] [qubes.db] connected
[2026-12-12 11:42:32] 2026-12-12T11:42:32-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=1263 mode=rexec
[2026-12-12 11:42:32] 2026-12-12T11:42:32-00:00: [INFO] [unikernel] [MQ84-REXEC] waiting for peer domid=1263
2026-12-12T11:42:33-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:42:33] 2026-12-12T11:42:33-00:00: [INFO] [unikernel] [MQ84-REXEC] connected to peer domid=1263
2026-12-12T11:42:33-00:00: [INFO] [unikernel] [MQ84-REXEC] cmd user="user" cmd="QUBESRPC test.ReadLines peer"
[2026-12-12 11:42:33] 2026-12-12T11:42:33-00:00: [INFO] [unikernel] [MQ84-REXEC] read_line #0 -> EOF
[2026-12-12 11:42:33] 2026-12-12T11:42:33-00:00: [INFO] [qubes.rexec] dom0 rexec vchan connection closed; ending listen loop
[2026-12-12 11:42:33] 2026-12-12T11:42:33-00:00: [INFO] [unikernel] [MQ84-REXEC] listen ended normally

=== [base] rexec negframe 2026-12-12T11:42:59Z ===
unikernel_domid=1270 sha256=c4aedfa55745c2b7518dfc786459efd28995b11207f5005c2cd1e21fc93e66d5
[mq84-rexec] control handshake OK mydom=1263 udom=1270 subcase=negframe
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
[2026-12-12 11:43:11] Logfile Opened
[2026-12-12 11:43:11] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 11:43:11]             |      ___|
[2026-12-12 11:43:11]   __|  _ \  |  _ \ __ \
[2026-12-12 11:43:11] \__ \ (   | | (   |  ) |
[2026-12-12 11:43:11] ____/\___/ _|\___/____/
[2026-12-12 11:43:11] Solo5: Bindings version v0.12.1
[2026-12-12 11:43:11] Solo5: Memory map: 48 MB addressable:
[2026-12-12 11:43:11] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 11:43:11] Solo5:       text @ (0x100000 - 0x291fff)
[2026-12-12 11:43:11] Solo5:     rodata @ (0x292000 - 0x2f3fff)
[2026-12-12 11:43:11] Solo5:       data @ (0x2f4000 - 0x406fff)
[2026-12-12 11:43:11] Solo5:       heap >= 0x407000 < stack < 0x3000000
[2026-12-12 11:43:11] 2026-12-12T11:43:11-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:43:11] 2026-12-12T11:43:11-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 11:43:11] 2026-12-12T11:43:11-00:00: [INFO] [qubes.db] connected
[2026-12-12 11:43:11] 2026-12-12T11:43:11-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=1263 mode=rexec
[2026-12-12 11:43:11] 2026-12-12T11:43:11-00:00: [INFO] [unikernel] [MQ84-REXEC] waiting for peer domid=1263
[2026-12-12 11:43:12] 2026-12-12T11:43:12-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:43:12] 2026-12-12T11:43:12-00:00: [INFO] [unikernel] [MQ84-REXEC] connected to peer domid=1263
[2026-12-12 11:43:12] 2026-12-12T11:43:12-00:00: [INFO] [unikernel] [MQ84-REXEC] cmd user="user" cmd="QUBESRPC test.ReadLines peer"
[2026-12-12 11:43:12] 2026-12-12T11:43:12-00:00: [WARNING] [unikernel] [MQ84-REXEC] read_line exn: Invalid_argument("String.sub / Bytes.sub")
[2026-12-12 11:43:13] 2026-12-12T11:43:13-00:00: [INFO] [unikernel] [MQ84-REXEC] cmd user="user" cmd="QUBESRPC test.Ping peer"
[2026-12-12 11:43:13] 2026-12-12T11:43:13-00:00: [INFO] [qubes.rexec] dom0 rexec vchan connection closed; ending listen loop
[2026-12-12 11:43:13] 2026-12-12T11:43:13-00:00: [INFO] [unikernel] [MQ84-REXEC] listen ended normally

=== [base] rexec hugeframe 2026-12-12T11:43:14Z ===
unikernel_domid=1272 sha256=c4aedfa55745c2b7518dfc786459efd28995b11207f5005c2cd1e21fc93e66d5
[mq84-rexec] control handshake OK mydom=1263 udom=1272 subcase=hugeframe
[mq84-rexec] sent hugeframe len=100000, data_is_open=1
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
[2026-12-12 11:43:20] Logfile Opened
Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 11:43:20]             |      ___|
[2026-12-12 11:43:20]   __|  _ \  |  _ \ __ \
[2026-12-12 11:43:20] \__ \ (   | | (   |  ) |
[2026-12-12 11:43:20] ____/\___/ _|\___/____/
[2026-12-12 11:43:20] Solo5: Bindings version v0.12.1
[2026-12-12 11:43:20] Solo5: Memory map: 48 MB addressable:
[2026-12-12 11:43:20] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 11:43:20] Solo5:       text @ (0x100000 - 0x291fff)
[2026-12-12 11:43:20] Solo5:     rodata @ (0x292000 - 0x2f3fff)
[2026-12-12 11:43:20] Solo5:       data @ (0x2f4000 - 0x406fff)
[2026-12-12 11:43:20] Solo5:       heap >= 0x407000 < stack < 0x3000000
[2026-12-12 11:43:20] 2026-12-12T11:43:20-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:43:20] 2026-12-12T11:43:20-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 11:43:20] 2026-12-12T11:43:20-00:00: [INFO] [qubes.db] connected
[2026-12-12 11:43:20] 2026-12-12T11:43:20-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=1263 mode=rexec
[2026-12-12 11:43:20] 2026-12-12T11:43:20-00:00: [INFO] [unikernel] [MQ84-REXEC] waiting for peer domid=1263
[2026-12-12 11:43:21] 2026-12-12T11:43:21-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:43:21] 2026-12-12T11:43:21-00:00: [INFO] [unikernel] [MQ84-REXEC] connected to peer domid=1263
[2026-12-12 11:43:21] 2026-12-12T11:43:21-00:00: [INFO] [unikernel] [MQ84-REXEC] cmd user="user" cmd="QUBESRPC test.ReadLines peer"
[2026-12-12 11:43:22] 2026-12-12T11:43:22-00:00: [INFO] [unikernel] [MQ84-REXEC] read_line #0 -> EOF
[2026-12-12 11:43:22] 2026-12-12T11:43:22-00:00: [WARNING] [unikernel] [MQ84-REXEC] read_line exn: End_of_file
[2026-12-12 11:43:22] 2026-12-12T11:43:22-00:00: [WARNING] [qubes.rexec] uncaught exception: End_of_file
[2026-12-12 11:43:22] 2026-12-12T11:43:22-00:00: [WARNING] [qubes.rexec] End-of-file while closing flow (with exit status 255)
[2026-12-12 11:43:22] 2026-12-12T11:43:22-00:00: [INFO] [unikernel] [MQ84-REXEC] cmd user="user" cmd="QUBESRPC test.Ping peer"
[2026-12-12 11:43:22] 2026-12-12T11:43:22-00:00: [INFO] [qubes.rexec] dom0 rexec vchan connection closed; ending listen loop
[2026-12-12 11:43:22] 2026-12-12T11:43:22-00:00: [INFO] [unikernel] [MQ84-REXEC] listen ended normally
```

</details>

<details><summary>After: mirage-qubes PR head 96213ff1 (peer-test PVH unikernel d57d8f67...)</summary>

```text
=== [head] db nonul64 2026-12-12T11:28:43Z ===
unikernel_domid=1208 sha256=d57d8f67bc13b6403a68780a53b0469a4034b6643ba8d2094dfc1d232dac4896
[mq84-db] server waiting for domid=1208 subcase=nonul64
[mq84-db] got initial cmd ty=2
[mq84-db] got ACK ty=7 path=b'/live/after64'
unikernel_alive=NO_CRASHED
--- console ---
[2026-12-12 11:28:50] Logfile Opened
[2026-12-12 11:28:50] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 11:28:50]             |      ___|
[2026-12-12 11:28:50]   __|  _ \  |  _ \ __ \
[2026-12-12 11:28:50] \__ \ (   | | (   |  ) |
[2026-12-12 11:28:50] ____/\___/ _|\___/____/
[2026-12-12 11:28:50] Solo5: Bindings version v0.12.1
[2026-12-12 11:28:50] Solo5: Memory map: 48 MB addressable:
[2026-12-12 11:28:50] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 11:28:50] Solo5:       text @ (0x100000 - 0x292fff)
[2026-12-12 11:28:50] Solo5:     rodata @ (0x293000 - 0x2f4fff)
[2026-12-12 11:28:50] Solo5:       data @ (0x2f5000 - 0x408fff)
[2026-12-12 11:28:50] Solo5:       heap >= 0x409000 < stack < 0x3000000
[2026-12-12 11:28:50] 2026-12-12T11:28:50-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:28:50] 2026-12-12T11:28:50-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 11:28:50] 2026-12-12T11:28:50-00:00: [INFO] [qubes.db] connected
[2026-12-12 11:28:50] 2026-12-12T11:28:50-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=1189 mode=db
[2026-12-12 11:28:50] 2026-12-12T11:28:50-00:00: [INFO] [unikernel] [MQ84-DB] connecting to peer domid=1189
[2026-12-12 11:28:50] 2026-12-12T11:28:50-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 11:28:50] 2026-12-12T11:28:50-00:00: [INFO] [qubes.db] connected
[2026-12-12 11:28:50] 2026-12-12T11:28:50-00:00: [INFO] [unikernel] [MQ84-DB] synced key_len=64 key="/test/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa" val="val64"
[2026-12-12 11:28:50] 2026-12-12T11:28:50-00:00: [INFO] [qubes.db] got update: "/live/after64" = "alive"
[2026-12-12 11:28:50] 2026-12-12T11:28:50-00:00: [INFO] [unikernel] [MQ84-DB] update key_len=13 key="/live/after64" val="alive"
[2026-12-12 11:28:50] Fatal error: exception Failure("qubesdb-agent: end-of-file from QubesDB!")
[2026-12-12 11:28:50] Raised at Stdlib.failwith in file "stdlib.ml", line 29, characters 17-33
[2026-12-12 11:28:50] Called from Lwt.Sequential_composition.bind.create_result_promise_and_callback_if_deferred.callback in file "duniverse/lwt/src/core/lwt.ml", line 1853, characters 16-19
[2026-12-12 11:28:50] Solo5: solo5_exit(2) called

=== [head] db neg 2026-12-12T11:28:52Z ===
unikernel_domid=1209 sha256=d57d8f67bc13b6403a68780a53b0469a4034b6643ba8d2094dfc1d232dac4896
[mq84-db] server waiting for domid=1209 subcase=neg
[mq84-db] got initial cmd ty=2
[mq84-db] post-neg is_open=0
unikernel_alive=NO_CRASHED
--- console ---
[2026-12-12 11:28:56] Logfile Opened
[2026-12-12 11:28:56] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 11:28:56]             |      ___|
[2026-12-12 11:28:56]   __|  _ \  |  _ \ __ \
[2026-12-12 11:28:56] \__ \ (   | | (   |  ) |
[2026-12-12 11:28:56] ____/\___/ _|\___/____/
[2026-12-12 11:28:56] Solo5: Bindings version v0.12.1
[2026-12-12 11:28:56] Solo5: Memory map: 48 MB addressable:
[2026-12-12 11:28:56] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 11:28:56] Solo5:       text @ (0x100000 - 0x292fff)
[2026-12-12 11:28:56] Solo5:     rodata @ (0x293000 - 0x2f4fff)
[2026-12-12 11:28:56] Solo5:       data @ (0x2f5000 - 0x408fff)
[2026-12-12 11:28:56] Solo5:       heap >= 0x409000 < stack < 0x3000000
[2026-12-12 11:28:56] 2026-12-12T11:28:56-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:28:56] 2026-12-12T11:28:56-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 11:28:56] 2026-12-12T11:28:56-00:00: [INFO] [qubes.db] connected
[2026-12-12 11:28:56] 2026-12-12T11:28:56-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=1189 mode=db
[2026-12-12 11:28:56] 2026-12-12T11:28:56-00:00: [INFO] [unikernel] [MQ84-DB] connecting to peer domid=1189
[2026-12-12 11:28:56] 2026-12-12T11:28:56-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 11:28:56] 2026-12-12T11:28:56-00:00: [INFO] [qubes.db] connected
[2026-12-12 11:28:57] Fatal error: exception Failure("Invalid QubesDB message length -1")
[2026-12-12 11:28:57] Raised at Stdlib.failwith in file "stdlib.ml", line 29, characters 17-33
[2026-12-12 11:28:57] Called from Qubes__Msg_chan.Make.recv.(fun) in file "duniverse/mirage-qubes/lib/msg_chan.ml", line 46, characters 21-50
[2026-12-12 11:28:57] Called from Lwt.Sequential_composition.bind.create_result_promise_and_callback_if_deferred.callback in file "duniverse/lwt/src/core/lwt.ml", line 1853, characters 16-19
[2026-12-12 11:28:57] Solo5: solo5_exit(2) called

=== [head] db oversize 2026-12-12T11:28:59Z ===
unikernel_domid=1210 sha256=d57d8f67bc13b6403a68780a53b0469a4034b6643ba8d2094dfc1d232dac4896
[mq84-db] server waiting for domid=1210 subcase=oversize
[mq84-db] got initial cmd ty=2
[mq84-db] post-oversize is_open=0
unikernel_alive=NO_CRASHED
--- console ---
[2026-12-12 11:29:02] Logfile Opened
[2026-12-12 11:29:02] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 11:29:02]             |      ___|
[2026-12-12 11:29:02]   __|  _ \  |  _ \ __ \
[2026-12-12 11:29:02] \__ \ (   | | (   |  ) |
[2026-12-12 11:29:02] ____/\___/ _|\___/____/
[2026-12-12 11:29:02] Solo5: Bindings version v0.12.1
[2026-12-12 11:29:02] Solo5: Memory map: 48 MB addressable:
[2026-12-12 11:29:02] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 11:29:02] Solo5:       text @ (0x100000 - 0x292fff)
[2026-12-12 11:29:02] Solo5:     rodata @ (0x293000 - 0x2f4fff)
[2026-12-12 11:29:02] Solo5:       data @ (0x2f5000 - 0x408fff)
[2026-12-12 11:29:02] Solo5:       heap >= 0x409000 < stack < 0x3000000
[2026-12-12 11:29:02] 2026-12-12T11:29:02-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:29:02] 2026-12-12T11:29:02-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 11:29:02] 2026-12-12T11:29:02-00:00: [INFO] [qubes.db] connected
[2026-12-12 11:29:02] 2026-12-12T11:29:02-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=1189 mode=db
[2026-12-12 11:29:02] 2026-12-12T11:29:02-00:00: [INFO] [unikernel] [MQ84-DB] connecting to peer domid=1189
[2026-12-12 11:29:02] 2026-12-12T11:29:02-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 11:29:02] 2026-12-12T11:29:02-00:00: [INFO] [qubes.db] connected
[2026-12-12 11:29:02] Fatal error: exception Failure("Invalid QubesDB message length 100000")
[2026-12-12 11:29:02] Raised at Stdlib.failwith in file "stdlib.ml", line 29, characters 17-33
[2026-12-12 11:29:02] Called from Qubes__Msg_chan.Make.recv.(fun) in file "duniverse/mirage-qubes/lib/msg_chan.ml", line 46, characters 21-50
[2026-12-12 11:29:02] Called from Lwt.Sequential_composition.bind.create_result_promise_and_callback_if_deferred.callback in file "duniverse/lwt/src/core/lwt.ml", line 1853, characters 16-19
[2026-12-12 11:29:02] Solo5: solo5_exit(2) called

=== [head] gui clipboard 2026-12-12T11:29:04Z ===
unikernel_domid=1211 sha256=d57d8f67bc13b6403a68780a53b0469a4034b6643ba8d2094dfc1d232dac4896
[mq84-gui] connected proto=0x00010001 subcase=clipboard
[mq84-gui] sent raw MSG_CLIPBOARD_DATA (21 bytes)
unikernel_alive=YES
--- console ---
[2026-12-12 11:29:07] Logfile Opened
[2026-12-12 11:29:07] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 11:29:07]             |      ___|
[2026-12-12 11:29:07]   __|  _ \  |  _ \ __ \
[2026-12-12 11:29:07] \__ \ (   | | (   |  ) |
[2026-12-12 11:29:07] ____/\___/ _|\___/____/
[2026-12-12 11:29:07] Solo5: Bindings version v0.12.1
[2026-12-12 11:29:07] Solo5: Memory map: 48 MB addressable:
[2026-12-12 11:29:07] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 11:29:07] Solo5:       text @ (0x100000 - 0x292fff)
[2026-12-12 11:29:07] Solo5:     rodata @ (0x293000 - 0x2f4fff)
[2026-12-12 11:29:07] Solo5:       data @ (0x2f5000 - 0x408fff)
[2026-12-12 11:29:07] Solo5:       heap >= 0x409000 < stack < 0x3000000
[2026-12-12 11:29:07] 2026-12-12T11:29:07-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:29:07] 2026-12-12T11:29:07-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 11:29:07] 2026-12-12T11:29:07-00:00: [INFO] [qubes.db] connected
[2026-12-12 11:29:07] 2026-12-12T11:29:07-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=1189 mode=gui
[2026-12-12 11:29:07] 2026-12-12T11:29:07-00:00: [INFO] [unikernel] [MQ84-GUI] waiting for peer domid=1189
[2026-12-12 11:29:07] 2026-12-12T11:29:07-00:00: [INFO] [qubes.gui] waiting for client...
2026-12-12T11:29:09-00:00: [INFO] [qubes.gui] client connected (screen size: 1920x1080 depth: 24 mem: 4096x)
[2026-12-12 11:29:09] 2026-12-12T11:29:09-00:00: [INFO] [unikernel] [MQ84-GUI] connected to peer domid=1189
[2026-12-12 11:29:09] 2026-12-12T11:29:09-00:00: [INFO] [qubes.gui] debug_window [0]: Clipboard_data: "hello-qubes-clipboard"
[2026-12-12 11:29:10] 2026-12-12T11:29:10-00:00: [ERROR] [unikernel] [MQ84-GUI] failed: Failure("End-of-file from GUId in dom0")

=== [head] gui neg 2026-12-12T11:29:11Z ===
unikernel_domid=1213 sha256=d57d8f67bc13b6403a68780a53b0469a4034b6643ba8d2094dfc1d232dac4896
[mq84-gui] connected proto=0x00010001 subcase=neg
[mq84-gui] sent negative GUI header (-5)
unikernel_alive=YES
--- console ---
Logfile Opened
[2026-12-12 11:29:20] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 11:29:20]             |      ___|
[2026-12-12 11:29:20]   __|  _ \  |  _ \ __ \
[2026-12-12 11:29:20] \__ \ (   | | (   |  ) |
[2026-12-12 11:29:20] ____/\___/ _|\___/____/
[2026-12-12 11:29:20] Solo5: Bindings version v0.12.1
[2026-12-12 11:29:20] Solo5: Memory map: 48 MB addressable:
[2026-12-12 11:29:20] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 11:29:20] Solo5:       text @ (0x100000 - 0x292fff)
[2026-12-12 11:29:20] Solo5:     rodata @ (0x293000 - 0x2f4fff)
[2026-12-12 11:29:20] Solo5:       data @ (0x2f5000 - 0x408fff)
[2026-12-12 11:29:20] Solo5:       heap >= 0x409000 < stack < 0x3000000
[2026-12-12 11:29:20] 2026-12-12T11:29:20-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:29:20] 2026-12-12T11:29:20-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 11:29:20] 2026-12-12T11:29:20-00:00: [INFO] [qubes.db] connected
[2026-12-12 11:29:20] 2026-12-12T11:29:20-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=1189 mode=gui
[2026-12-12 11:29:20] 2026-12-12T11:29:20-00:00: [INFO] [unikernel] [MQ84-GUI] waiting for peer domid=1189
[2026-12-12 11:29:20] 2026-12-12T11:29:20-00:00: [INFO] [qubes.gui] waiting for client...
2026-12-12T11:29:21-00:00: [INFO] [qubes.gui] client connected (screen size: 1920x1080 depth: 24 mem: 4096x)
[2026-12-12 11:29:21] 2026-12-12T11:29:21-00:00: [INFO] [unikernel] [MQ84-GUI] connected to peer domid=1189
[2026-12-12 11:29:22] 2026-12-12T11:29:22-00:00: [ERROR] [unikernel] [MQ84-GUI] failed: Failure("Invalid GUI message length -5")

=== [head] gui oversize 2026-12-12T11:29:23Z ===
unikernel_domid=1214 sha256=d57d8f67bc13b6403a68780a53b0469a4034b6643ba8d2094dfc1d232dac4896
[mq84-gui] connected proto=0x00010001 subcase=oversize
[mq84-gui] sent oversized GUI header (20 MiB)
unikernel_alive=YES
--- console ---
[2026-12-12 11:29:30] Logfile Opened
[2026-12-12 11:29:31] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 11:29:31]             |      ___|
[2026-12-12 11:29:31]   __|  _ \  |  _ \ __ \
[2026-12-12 11:29:31] \__ \ (   | | (   |  ) |
[2026-12-12 11:29:31] ____/\___/ _|\___/____/
[2026-12-12 11:29:31] Solo5: Bindings version v0.12.1
[2026-12-12 11:29:31] Solo5: Memory map: 48 MB addressable:
[2026-12-12 11:29:31] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 11:29:31] Solo5:       text @ (0x100000 - 0x292fff)
[2026-12-12 11:29:31] Solo5:     rodata @ (0x293000 - 0x2f4fff)
[2026-12-12 11:29:31] Solo5:       data @ (0x2f5000 - 0x408fff)
[2026-12-12 11:29:31] Solo5:       heap >= 0x409000 < stack < 0x3000000
[2026-12-12 11:29:31] 2026-12-12T11:29:31-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:29:31] 2026-12-12T11:29:31-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 11:29:31] 2026-12-12T11:29:31-00:00: [INFO] [qubes.db] connected
[2026-12-12 11:29:31] 2026-12-12T11:29:31-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=1189 mode=gui
[2026-12-12 11:29:31] 2026-12-12T11:29:31-00:00: [INFO] [unikernel] [MQ84-GUI] waiting for peer domid=1189
[2026-12-12 11:29:31] 2026-12-12T11:29:31-00:00: [INFO] [qubes.gui] waiting for client...
[2026-12-12 11:29:32] 2026-12-12T11:29:32-00:00: [INFO] [qubes.gui] client connected (screen size: 1920x1080 depth: 24 mem: 4096x)
[2026-12-12 11:29:32] 2026-12-12T11:29:32-00:00: [INFO] [unikernel] [MQ84-GUI] connected to peer domid=1189
[2026-12-12 11:29:32] 2026-12-12T11:29:32-00:00: [ERROR] [unikernel] [MQ84-GUI] failed: Failure("Invalid GUI message length 20971520")

=== [head] rexec readlines 2026-12-12T11:43:23Z ===
unikernel_domid=1273 sha256=d57d8f67bc13b6403a68780a53b0469a4034b6643ba8d2094dfc1d232dac4896
[mq84-rexec] control handshake OK mydom=1263 udom=1273 subcase=readlines
[mq84-rexec] stream 0x191: LINE:0:5:alpha
[mq84-rexec] stream 0x191: LINE:1:4:beta
[mq84-rexec] stream 0x191: LINE:2:60000:AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA...
[mq84-rexec] stream 0x191: EOF:3
[mq84-rexec] exit_code=0
unikernel_alive=YES
--- console ---
Logfile Opened
[2026-12-12 11:43:29] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 11:43:29]             |      ___|
[2026-12-12 11:43:29]   __|  _ \  |  _ \ __ \
[2026-12-12 11:43:29] \__ \ (   | | (   |  ) |
[2026-12-12 11:43:29] ____/\___/ _|\___/____/
[2026-12-12 11:43:29] Solo5: Bindings version v0.12.1
[2026-12-12 11:43:29] Solo5: Memory map: 48 MB addressable:
[2026-12-12 11:43:29] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 11:43:29] Solo5:       text @ (0x100000 - 0x292fff)
[2026-12-12 11:43:29] Solo5:     rodata @ (0x293000 - 0x2f4fff)
[2026-12-12 11:43:29] Solo5:       data @ (0x2f5000 - 0x408fff)
[2026-12-12 11:43:29] Solo5:       heap >= 0x409000 < stack < 0x3000000
[2026-12-12 11:43:29] 2026-12-12T11:43:29-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:43:29] 2026-12-12T11:43:29-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 11:43:29] 2026-12-12T11:43:29-00:00: [INFO] [qubes.db] connected
[2026-12-12 11:43:29] 2026-12-12T11:43:29-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=1263 mode=rexec
[2026-12-12 11:43:29] 2026-12-12T11:43:29-00:00: [INFO] [unikernel] [MQ84-REXEC] waiting for peer domid=1263
[2026-12-12 11:43:31] 2026-12-12T11:43:31-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:43:31] 2026-12-12T11:43:31-00:00: [INFO] [unikernel] [MQ84-REXEC] connected to peer domid=1263
[2026-12-12 11:43:31] 2026-12-12T11:43:31-00:00: [INFO] [unikernel] [MQ84-REXEC] cmd user="user" cmd="QUBESRPC test.ReadLines peer"
[2026-12-12 11:43:31] 2026-12-12T11:43:31-00:00: [INFO] [unikernel] [MQ84-REXEC] read_line #0 -> len=5 preview="alpha"
[2026-12-12 11:43:31] 2026-12-12T11:43:31-00:00: [INFO] [unikernel] [MQ84-REXEC] read_line #1 -> len=4 preview="beta"
[2026-12-12 11:43:31] 2026-12-12T11:43:31-00:00: [INFO] [unikernel] [MQ84-REXEC] read_line #2 -> len=60000 preview="AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA..."
[2026-12-12 11:43:31] 2026-12-12T11:43:31-00:00: [INFO] [unikernel] [MQ84-REXEC] read_line #3 -> EOF
[2026-12-12 11:43:31] 2026-12-12T11:43:31-00:00: [INFO] [qubes.rexec] dom0 rexec vchan connection closed; ending listen loop
[2026-12-12 11:43:31] 2026-12-12T11:43:31-00:00: [INFO] [unikernel] [MQ84-REXEC] listen ended normally

=== [head] rexec longline 2026-12-12T11:43:32Z ===
unikernel_domid=1274 sha256=d57d8f67bc13b6403a68780a53b0469a4034b6643ba8d2094dfc1d232dac4896
[mq84-rexec] control handshake OK mydom=1263 udom=1274 subcase=longline
[mq84-rexec] stream 0x192: EXN:Failure("qrexec: line exceeds max_data_chunk")
[mq84-rexec] exit_code=1
unikernel_alive=YES
--- console ---
[2026-12-12 11:43:37] Logfile Opened
[2026-12-12 11:43:37] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 11:43:37]             |      ___|
[2026-12-12 11:43:37]   __|  _ \  |  _ \ __ \
[2026-12-12 11:43:37] \__ \ (   | | (   |  ) |
[2026-12-12 11:43:37] ____/\___/ _|\___/____/
[2026-12-12 11:43:37] Solo5: Bindings version v0.12.1
[2026-12-12 11:43:37] Solo5: Memory map: 48 MB addressable:
[2026-12-12 11:43:37] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 11:43:37] Solo5:       text @ (0x100000 - 0x292fff)
[2026-12-12 11:43:37] Solo5:     rodata @ (0x293000 - 0x2f4fff)
[2026-12-12 11:43:37] Solo5:       data @ (0x2f5000 - 0x408fff)
[2026-12-12 11:43:37] Solo5:       heap >= 0x409000 < stack < 0x3000000
[2026-12-12 11:43:37] 2026-12-12T11:43:37-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:43:37] 2026-12-12T11:43:37-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 11:43:37] 2026-12-12T11:43:37-00:00: [INFO] [qubes.db] connected
[2026-12-12 11:43:37] 2026-12-12T11:43:37-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=1263 mode=rexec
[2026-12-12 11:43:37] 2026-12-12T11:43:37-00:00: [INFO] [unikernel] [MQ84-REXEC] waiting for peer domid=1263
[2026-12-12 11:43:38] 2026-12-12T11:43:38-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:43:38] 2026-12-12T11:43:38-00:00: [INFO] [unikernel] [MQ84-REXEC] connected to peer domid=1263
[2026-12-12 11:43:38] 2026-12-12T11:43:38-00:00: [INFO] [unikernel] [MQ84-REXEC] cmd user="user" cmd="QUBESRPC test.ReadLines peer"
[2026-12-12 11:43:38] 2026-12-12T11:43:38-00:00: [WARNING] [unikernel] [MQ84-REXEC] read_line exn: Failure("qrexec: line exceeds max_data_chunk")
[2026-12-12 11:43:38] 2026-12-12T11:43:38-00:00: [INFO] [qubes.rexec] dom0 rexec vchan connection closed; ending listen loop
[2026-12-12 11:43:38] 2026-12-12T11:43:38-00:00: [INFO] [unikernel] [MQ84-REXEC] listen ended normally

=== [head] rexec negframe 2026-12-12T11:44:00Z ===
unikernel_domid=1277 sha256=d57d8f67bc13b6403a68780a53b0469a4034b6643ba8d2094dfc1d232dac4896
[mq84-rexec] control handshake OK mydom=1263 udom=1277 subcase=negframe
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
[2026-12-12 11:44:06] Logfile Opened
[2026-12-12 11:44:06] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 11:44:06]             |      ___|
[2026-12-12 11:44:06]   __|  _ \  |  _ \ __ \
[2026-12-12 11:44:06] \__ \ (   | | (   |  ) |
[2026-12-12 11:44:06] ____/\___/ _|\___/____/
[2026-12-12 11:44:06] Solo5: Bindings version v0.12.1
[2026-12-12 11:44:06] Solo5: Memory map: 48 MB addressable:
[2026-12-12 11:44:06] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 11:44:06] Solo5:       text @ (0x100000 - 0x292fff)
[2026-12-12 11:44:06] Solo5:     rodata @ (0x293000 - 0x2f4fff)
[2026-12-12 11:44:06] Solo5:       data @ (0x2f5000 - 0x408fff)
[2026-12-12 11:44:06] Solo5:       heap >= 0x409000 < stack < 0x3000000
[2026-12-12 11:44:06] 2026-12-12T11:44:06-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:44:06] 2026-12-12T11:44:06-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 11:44:06] 2026-12-12T11:44:06-00:00: [INFO] [qubes.db] connected
[2026-12-12 11:44:06] 2026-12-12T11:44:06-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=1263 mode=rexec
[2026-12-12 11:44:06] 2026-12-12T11:44:06-00:00: [INFO] [unikernel] [MQ84-REXEC] waiting for peer domid=1263
[2026-12-12 11:44:07] 2026-12-12T11:44:07-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:44:07] 2026-12-12T11:44:07-00:00: [INFO] [unikernel] [MQ84-REXEC] connected to peer domid=1263
[2026-12-12 11:44:07] 2026-12-12T11:44:07-00:00: [INFO] [unikernel] [MQ84-REXEC] cmd user="user" cmd="QUBESRPC test.ReadLines peer"
[2026-12-12 11:44:07] 2026-12-12T11:44:07-00:00: [WARNING] [unikernel] [MQ84-REXEC] read_line exn: Failure("Invalid qrexec message length -1")
[2026-12-12 11:44:08] 2026-12-12T11:44:08-00:00: [INFO] [unikernel] [MQ84-REXEC] cmd user="user" cmd="QUBESRPC test.Ping peer"
[2026-12-12 11:44:08] 2026-12-12T11:44:08-00:00: [INFO] [qubes.rexec] dom0 rexec vchan connection closed; ending listen loop
[2026-12-12 11:44:08] 2026-12-12T11:44:08-00:00: [INFO] [unikernel] [MQ84-REXEC] listen ended normally

=== [head] rexec hugeframe 2026-12-12T11:44:09Z ===
unikernel_domid=1278 sha256=d57d8f67bc13b6403a68780a53b0469a4034b6643ba8d2094dfc1d232dac4896
[mq84-rexec] control handshake OK mydom=1263 udom=1278 subcase=hugeframe
[mq84-rexec] sent hugeframe len=100000, data_is_open=0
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
[2026-12-12 11:44:14] Logfile Opened
[2026-12-12 11:44:14] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 11:44:14]             |      ___|
[2026-12-12 11:44:14]   __|  _ \  |  _ \ __ \
[2026-12-12 11:44:14] \__ \ (   | | (   |  ) |
[2026-12-12 11:44:14] ____/\___/ _|\___/____/
[2026-12-12 11:44:14] Solo5: Bindings version v0.12.1
[2026-12-12 11:44:14] Solo5: Memory map: 48 MB addressable:
[2026-12-12 11:44:14] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 11:44:14] Solo5:       text @ (0x100000 - 0x292fff)
[2026-12-12 11:44:14] Solo5:     rodata @ (0x293000 - 0x2f4fff)
[2026-12-12 11:44:14] Solo5:       data @ (0x2f5000 - 0x408fff)
[2026-12-12 11:44:14] Solo5:       heap >= 0x409000 < stack < 0x3000000
[2026-12-12 11:44:14] 2026-12-12T11:44:14-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:44:14] 2026-12-12T11:44:14-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-12 11:44:14] 2026-12-12T11:44:14-00:00: [INFO] [qubes.db] connected
[2026-12-12 11:44:14] 2026-12-12T11:44:14-00:00: [INFO] [unikernel] [MQ84-BOOT] dom0 connected; peer_domid=1263 mode=rexec
[2026-12-12 11:44:14] 2026-12-12T11:44:14-00:00: [INFO] [unikernel] [MQ84-REXEC] waiting for peer domid=1263
[2026-12-12 11:44:16] 2026-12-12T11:44:16-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-12 11:44:16] 2026-12-12T11:44:16-00:00: [INFO] [unikernel] [MQ84-REXEC] connected to peer domid=1263
[2026-12-12 11:44:16] 2026-12-12T11:44:16-00:00: [INFO] [unikernel] [MQ84-REXEC] cmd user="user" cmd="QUBESRPC test.ReadLines peer"
[2026-12-12 11:44:16] 2026-12-12T11:44:16-00:00: [WARNING] [unikernel] [MQ84-REXEC] read_line exn: Failure("Invalid qrexec message length 100000")
[2026-12-12 11:44:16] 2026-12-12T11:44:16-00:00: [INFO] [unikernel] [MQ84-REXEC] cmd user="user" cmd="QUBESRPC test.Ping peer"
[2026-12-12 11:44:17] 2026-12-12T11:44:17-00:00: [INFO] [qubes.rexec] dom0 rexec vchan connection closed; ending listen loop
[2026-12-12 11:44:17] 2026-12-12T11:44:17-00:00: [INFO] [unikernel] [MQ84-REXEC] listen ended normally
```

</details>

<details><summary>Regression: qubes-mirage-firewall ProxyVM built against main vs PR head</summary>

```text
=== Firewall Regression [base] (e2e-l6-mqfw-base) 2026-12-12T11:31:28Z ===
4c3e49ece3e085c8c91dd1eec0a0dd25538b091e230b2d63af3e125c6d9a0280  /var/lib/qubes/vm-kernels/e2e-l6-mqfw-base/vmlinuz
[fw_regression_base] ping_198.51.100.7: rc=0 2 packets transmitted, 2 received, 0% packet loss, time 1018ms
[fw_regression_base] dns_query: OK(ip=198.51.100.7)
[fw_regression_base] udp_echo: OK(b'ECHO:good-udp')
[fw_regression_base] http_get: OK('SMR_OK!')
SetDateTime_rc=0
[2026-12-12 11:31:31] 2026-12-12T11:31:31-00:00: [INFO] [unikernel] QubesDB and qrexec agents connected in 0.022 s
[2026-12-12 11:31:39] 2026-12-12T11:31:39-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.43
[2026-12-12 11:31:45] 2026-12-12T11:31:45-00:00: [INFO] [command] TODO: set time to "2026-12-12 10:45:00"

---
=== Firewall Regression [head] (e2e-l6-mqfw-head) 2026-12-12T11:31:45Z ===
9ccf76e60a93b3cb8a4fd96005140823e2f70c7dc53fcaaa0f67dc115ca025b4  /var/lib/qubes/vm-kernels/e2e-l6-mqfw-head/vmlinuz
[fw_regression_head] ping_198.51.100.7: rc=0 2 packets transmitted, 2 received, 0% packet loss, time 1056ms
[fw_regression_head] dns_query: OK(ip=198.51.100.7)
[fw_regression_head] udp_echo: OK(b'ECHO:good-udp')
[fw_regression_head] http_get: OK('SMR_OK!')
SetDateTime_rc=0
[2026-12-12 11:31:56] 2026-12-12T11:31:56-00:00: [INFO] [unikernel] QubesDB and qrexec agents connected in 0.022 s
[2026-12-12 11:32:03] 2026-12-12T11:32:03-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.43
2026-12-12T11:32:07-00:00: [INFO] [command] TODO: set time to "2026-12-12 10:45:00"
```

</details>
