# EXP-U21 covered-clean: inter-qube parsers that held up under fuzzing

Every surface below was fuzzed with a libFuzzer harness built with clang 18, ASan and UBSan
(`-fno-sanitize-recover=all`) and `-Wall -Wextra -Werror` on all harness code, on `aws2` cores 8-15. "Held up"
means no sanitizer report, no oracle failure and no hang other than finding-01 during the campaign recorded in
`campaigns/`. Line numbers are for the commit named in each table; the shipped 4.3 versions were fuzzed too
and differ only where noted. Coverage numbers come from replaying each final corpus on a
`-fprofile-instr-generate -fcoverage-mapping` build (`coverage/<harness>/report-*.txt`).

Warnings relaxed for upstream files only, never for harness code: `-Wunused-parameter`, `-Wunused-variable`
and `-Wunused-but-set-variable` for qrexec (fuzz mode turns `LOG()`/`PERROR()` into empty macros),
`-Wsign-compare` for Xen's `tools/libs/vchan` (its build has no `-Wextra`; every int operand there is bounded by
the ring size, see H6), and `-Wsign-compare -Wunused-parameter` for qubesdb's `db-cmds.c`.

## Coverage of the parser code

Whole files, from replaying each final corpus plus seeds (`coverage/<harness>/report-files.txt`):

| Harness | Source file | Lines covered | Functions | Branches |
|---|---|---|---|---|
| H1 | `qrexec-daemon.c` (main; v4.3.15 same) | 473/1309 (36%) | 17/38 | 224/662 |
| H2 | `libqrexec/process_io.c` (main; v4.3.15 same) | 260/270 (96%) | 4/5 | 196/208 |
| H2 | `libqrexec/remote.c` | 145/152 (95%) | 3/3 | 87/100 |
| H2 | `libqrexec/write-stdin.c` | 38/44 (86%) | 2/2 | 16/18 |
| H2 | `libqrexec/buffer.c` | 56/76 (74%) | 8/8 | 18/32 |
| H3 | `agent/qrexec-agent.c` | 138/618 (22%) | 8/26 | 55/286 |
| H4 | `libqrexec/toml.c` | 255/273 (93%) | 7/7 | 148/156 |
| H5 | `daemon/db-cmds.c` (main / v4.3.3) | 485/555 (87%) / 483/553 (87%) | 17/20 | 260/292 / 262/292 |
| H5 | `daemon/db-core.c` | 189/203 (93%) | 9/9 | 63/72 |
| H6 | Xen `tools/libs/vchan/io.c` (hooked copy) | 234/238 (98%) | 26/26 | 100/104 |
| H6 | Xen `tools/libs/vchan/init.c` | 119/322 (37%) | 4/9 | 44/144 |
| H6 | `qubes-core-vchan-xen` `vchan/io.c` | 84/174 (48%) | 10/12 | 40/94 |

Low whole-file numbers come from code outside the parsers (main loops, init, the dom0 client socket in
`qrexec-daemon.c`, the server side of `init.c`, xenstore cleanup in `libvchan_wait()`). The parser functions
themselves, from `coverage/targeted-functions.txt`:

| Function | Lines | Branches |
|---|---|---|
| `handle_message_from_agent()` | 114/116 | 40/42 |
| `sanitize_message_from_agent()` | 57/57 | 28/28 |
| `validate_request_id()` | 30/30 | 24/24 |
| `sanitize_name()` | 18/18 | 23/24 |
| `send_request_to_daemon()` (oracle O1 checks its output) | 22/30 | 9/12 |
| `handle_execute_service_child()` (oracle O2 checks its output) | 68/74 | 17/24 |
| `qrexec_process_io()` | 231/238 | 182/192 |
| `handle_remote_data_v2()` | 87/92 | 55/62 |
| `handle_agent_handshake()`, `handle_handshake()` | 44/44, 34/34 | 20/20, 16/16 |
| `handle_server_cmd()`, `handle_service_refused()` | 20/20, 14/14 | 12/12, 6/6 |
| `qubes_toml_config_parse()` | 131/138 | 80/84 |
| `handle_vchan_data()` (main / v4.3.3) | 61/68 / 67/73 | 34/38 / 37/40 |
| `verify_hdr()`, `verify_path()`, `verify_data()` | 32/34, 30/32, 8/8 | 29/30, 32/34, 4/4 |
| `handle_write()`, `handle_rm()`, `handle_multiread()` | 37/39, 29/29, 38/38 | 15/16, 18/18, 16/16 |
| `libxenvchan_read/recv/write/send()` | 15/15, 15/15, 28/28, 16/16 | all branches |
| `do_send()`, `do_recv()` | 16/17 each | 5/6 each |
| `init_gnt_cli()` | 58/66 | 27/32 |

Not reached by design: `connect_daemon_socket()`'s fallback to `qrexec-policy-exec` (24/90 lines) and most
of `parse_policy_response()` (54/100), whose input comes from the trusted policy daemon and was canned.

## H1: qrexec-daemon (dom0) parsing messages from a qube's agent

Targets `qubes-core-qrexec` `main` `af105736` and `v4.3.15` `205db68a`, `daemon/qrexec-daemon.c` included
into the harness. Protocol versions 2, 3 and 4 (upstream's OSS-Fuzz harness stops at 3, so
`MSG_TRIGGER_SERVICE4` and its requested-source field were never fuzzed before), whole message sequences, and
the forked policy child up to the point where it hands the call to the target.

| Guard | Where (main) | Result |
|---|---|---|
| Per-type length checks before any read, including the `MAX_SERVICE_NAME_LEN` cap for V3/V4 | `sanitize_message_from_agent()` 1338, checks at 1347, 1358-1363, 1374-1379, 1385 | held |
| Request id allow-list with "nothing after the NUL" check | `validate_request_id()` 1397 | held |
| Service name, target and requested source reduced to `[A-Za-z0-9_.-]` plus `+` or `@:` | `sanitize_name()` 861, `validate_service_name()` 1432, callers 1475-1476, 1510, 1555-1556 | held |
| V3/V4 service name NUL-terminated exactly at the end, no embedded NUL | 1513, 1518, 1559, 1564 | held |
| `MSG_CONNECTION_TERMINATED` port range | `handle_connection_terminated()` 1317, check 1325 | held |
| Pending policy slots, exhaustion answered with a refusal | `find_policy_pending_slot()` 850, `handle_execute_service()` 1279 | held |

Two security oracles ran on every input that reached the policy child.
O1 checks that the request sent to `qrexec-policy-daemon` (`send_request_to_daemon()` 1002) parses under
`qrexec_policy_daemon.py`'s own rules (`readline()`, `split("=", 1)`, duplicate and unknown keys rejected) into
exactly `source`, optional `requested_source`, `intended_target` and `service_and_arg`, with `source` equal to the
trusted domain name and no byte outside the allowed set. It never failed, so a qube cannot add or change
policy-request fields such as `assume_yes_for_ask`. O2 checks that the command line built for the target
(`handle_execute_service_child()` 1182) parses back through `parse_qubes_rpc_command()` with the same user,
service descriptor and source domain and nothing after them, for dom0 and qube targets. It never failed, so the
service name a qube chooses cannot change the source domain or user that the target sees.

## H2: the data stream of every qrexec call (both directions)

Targets `libqrexec/process_io.c` `qrexec_process_io()` 93, `remote.c` `handle_remote_data_v2()` 35 and
`handle_input_v2()` 150, `write-stdin.c`, `buffer.c`, `txrx-vchan.c`, and the handshakes
`handle_agent_handshake()` (`daemon/qrexec-daemon-common.c` 317, used by dom0's qrexec-client) and
`handle_handshake()` (`agent/qrexec-agent-data.c` 91). The peer controls the whole data vchan stream; a local
scheduler controls partial writes, `EAGAIN`, `EPIPE`, `POLLHUP`/`POLLERR` and signal timing; the harness models
local file descriptors and reports any use after close or double close.

| Guard | Where (main) | Result |
|---|---|---|
| Chunk length capped to the negotiated maximum (4 KiB V2, 64 KiB V3+) | `remote.c` 66 | held |
| Short `MSG_DATA_EXIT_CODE` treated as status 255 | `remote.c` 131 | held |
| Unknown message type ends the connection | `remote.c` 140 | held |
| No reading while stdin data is still buffered, so the buffer holds at most one chunk | `handle_remote_data_v2()` flush before read | held |
| Global 50 MB buffer cap | `buffer.c` 29, 35, 84, 88 | held (never reached) |
| HELLO type and length, minimum protocol version | `qrexec-daemon-common.c` 330, 341; `qrexec-agent-data.c` 118, 130 | held |
| fd lifetime (`close_stdin()`/`close_stdout()`, socket vs pipe, `sigusr1` switch to one socket) | `process_io.c` 172-205, 259 | held: no use after close or double close |

The one failure was finding-01 (the client waiting forever after the peer vanished with undeliverable stdin
data). It is counted as K1 by the harness so the campaign could continue.

## H3: qrexec-agent parsing messages from dom0 (trusted direction, robustness only)

Targets `agent/qrexec-agent.c` `handle_server_cmd()` 735, `handle_server_exec_request_init()` 596,
`handle_service_refused()` 716, and `parse_qubes_rpc_command()` (`libqrexec/exec.c` 536). Length checks at
596-608 (`hdr->len <= sizeof(*params)`, `> INT_MAX`, forced NUL at `cmdline[buf_len - 1]`) and 721, descriptor
and name limits in `exec.c` 595 and 604: held. dom0 can make the agent allocate up to `INT_MAX` bytes or close
an fd of its choosing (`SOCKET%d` in `MSG_SERVICE_REFUSED`); both are dom0 privileges, not findings.

## H4: rpc-config TOML parser

Targets `libqrexec/toml.c` `qubes_toml_config_parse()` 174 (files in the target's own filesystem, read for
every service call). NUL bytes in a line (220), missing `=` (271), duplicate keys (`toml_check_dup_key()` 157),
type checks and string unquoting: held.

## H5: dom0 qubesdb-daemon parsing a qube's messages

Targets `qubes-core-qubesdb` `main` `ec6e8299` (= v4.3.4) and `v4.3.3` `aeb3c8d8` (the dom0 version in
`current`), `daemon/db-cmds.c`, `db-core.c`, `buffer.c`. Beyond the upstream harness (which never reaches this
code, finding-02) the harness keeps a real vchan write queue, a prepopulated database, two local dom0 clients
with watches and write queues, messages that arrive in pieces, both sync states, and dom0 client requests
interleaved with the qube's messages. After every step it checks the database invariants (circular list links,
strictly sorted unique keys, NUL-terminated paths, `value_len` in range, no NUL in values, sane watches).

| Guard | Where (main) | Result |
|---|---|---|
| Commands accepted from vchan (`WRITE`, `RM`, `MULTIREAD`, replies only) | `verify_hdr()` 96 | held |
| Path allow-list and length, no leading `-` | `verify_path()` 38 | held |
| No NUL in data, `data_len < QDB_MAX_DATA` | `verify_data()` 80, 127 | held |
| Partial message kept as a pending header until all data arrived | `handle_vchan_data()` 707, 711, 734 | held |
| Second `MULTIREAD` after sync refused; spurious multiread replies refused | `handle_vchan_data()` | held |
| Watch notification and client write queues under `EAGAIN`/`EPIPE` | `write_client_buffered()` 332, `qubesdb_fire_watches()` (`db-core.c` 244) | held |

On v4.3.3 the harness hit `memcpy(&hdr, NULL, 0)` in `handle_client_data()` (db-cmds.c 805), UBSan's
nonnull-attribute check, on the local dom0 client path. It copies zero bytes, cannot be reached from a qube,
and `main` already guards it with `if (data_len)`. The v4.3.3 campaign then ran with only that check
disabled for `db-cmds.c` (`notes/known-qdb433-memcpy-null/`).

## H6: libxenvchan ring handling under a hostile peer

Targets Xen 4.19.6 `tools/libs/vchan/io.c` (with Qubes patch 0602) and `init.c`, and the
`qubes-core-vchan-xen` 4.2.8 wrapper `vchan/io.c`. Upstream Xen 4.21.2 has byte-identical `io.c` and `init.c`,
and none of the 27 patches in Fedora 44's `xen-4.21.2-6` touches `tools/libs/vchan`, so this is also the code
inside fedora-44 qubes (patch 0602 only changes `libxenvchan_close()`). The peer
chooses `ring-ref`, `event-channel` and the whole shared page (ring orders, indices, live and notify bytes, grant
list), and `u21_peer_hook()`, inserted into the four index accessors and `libxenvchan_is_open()` of a copy of
`io.c`, lets it rewrite any shared field on every single read, which models a peer racing the local side.
Ring buffers and caller buffers are exact-size heap allocations, so any out-of-bounds access is caught.

| Guard | Where (Xen 4.19.6) | Result |
|---|---|---|
| `prod - cons` larger than the ring treated as 0 | `raw_get_data_ready()` 119/123, `raw_get_buffer_space()` 161/165 | held |
| Offsets masked to the ring size before every copy | `do_send()` 215, `do_recv()` 291 | held |
| Ring orders limited to 10..20, two in-page rings must differ | `init_gnt_cli()` 155, 157, 159 | held |
| Return values: read/write within `0..size` or -1, recv/send exactly `size`, 0 or -1, ready/space within the ring | io.c | held |

Observation, not a finding: in `libxenvchan_write()` blocking mode, `pos += do_send(...)` (io.c 266) would step
`pos` back by one if `do_send()` returned -1. That only happens when `xenevtchn_notify()` fails, which the Linux
evtchn driver does only for a port that is not bound in the calling process, so a peer cannot cause it. The
harness never makes notify fail for that reason.

## Not covered by this lane

The Python `qrexec-policy-daemon` was checked only through oracle O1 and by reading its request parser
(`handle_client_connection()`, `_extract_qrexec_parameters()`, `qrexec_policy_eval()`); atheris is not installed
on the build host. The agent's local trigger socket (`handle_trigger_io()`, same-qube clients), the fork server,
socket-service connection setup (`find_qrexec_service()`) and the Windows code paths were not fuzzed.
