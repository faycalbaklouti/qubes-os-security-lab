# Fuzzing the qrexec, qubesdb and libvchan parsers, 13 December 2026

No campaign saved a crash, timeout or out-of-memory input: 824,501,569 executions in 459 core-minutes, nine campaigns, no sanitizer report. Six libFuzzer harnesses fed the C code that parses data from other qubes: the qrexec daemon's agent messages, the data stream of every qrexec call, the agent's control messages, the rpc-config parser, the dom0 qubesdb daemon and the libxenvchan ring under a hostile peer. One campaign found a reliability bug, a qrexec client that never exits ([proof](../QubesOS__qubes-core-qrexec__client-hangs-after-peer-dies/README.md)), and the upstream qubesdb fuzzer never reaches the parser ([proof](../QubesOS__qubes-core-qubesdb__fuzz-harness-reaches-parser/README.md)). A clean run doesn't prove the absence of bugs. The [audit notes](../../docs/audits/fuzzing-qemu-qrexec-gui-2026-12-13.md) give all seven verdicts.

## Harnesses

Every harness was built with Ubuntu clang 18.1.3, AddressSanitizer and UBSan (`-fno-sanitize-recover=all`), with `-Wall -Wextra -Werror` on all harness code. Warnings were relaxed only for upstream files: unused-parameter and unused-variable warnings for qrexec, whose fuzz mode turns its logging macros into empty ones, and sign-compare warnings for Xen's `tools/libs/vchan` and for qubesdb's `db-cmds.c`.

| Harness | Target (versions fuzzed) | Input source modelled | Beyond the upstream OSS-Fuzz harnesses |
|---|---|---|---|
| H1 `h1_daemon_agentmsg` | `qrexec-daemon.c` message handling and the policy child (`main` `af105736`, `v4.3.15` `205db68a`) | a qube's agent | protocol version 4 (`MSG_TRIGGER_SERVICE4`), message sequences, the forked policy child, and two oracles: the request sent to the policy daemon parses into exactly the expected fields with the trusted source name, and the target's command line parses back to the same user, service and source |
| H2 `h2_process_io` | `qrexec_process_io()`, `handle_remote_data_v2()`, `handle_input_v2()`, buffering, both handshakes (`main`, `v4.3.15`) | the peer on a data vchan, plus an adversarial local scheduler | the whole loop instead of one call; file-descriptor lifetime and livelock oracles |
| H3 `h3_agent_ctrl` | `qrexec-agent.c` control messages (`main`) | dom0 (trusted; robustness only) | not fuzzed upstream |
| H4 `h4_toml` | `qubes_toml_config_parse()` (`main`; unchanged in `v4.3.15`) | rpc-config file contents | not fuzzed upstream |
| H5 `h5_qdb_seq` | dom0 `qubesdb-daemon`, `db-cmds.c` and `db-core.c` (`main` `ec6e8299` = v4.3.4, `v4.3.3` `aeb3c8d8`) | a qube's qubesdb daemon, interleaved with dom0 clients | the upstream harness never reaches this code; this one adds state, watches, partial messages and database invariants checked after every step |
| H6 `h6_vchan_ring` | Xen 4.19.6 `tools/libs/vchan/io.c` (with Qubes patch 0602) and the `init.c` client path, `qubes-core-vchan-xen` 4.2.8 `io.c` | a peer that owns the shared page and rewrites indices on every read | not fuzzed upstream |

Sources, mocks and build files: [`harnesses/`](harnesses/) (shared mock layer in `harnesses/qrexec/u21fuzz.c` and `mock-fuzz.h`, seeds from `harnesses/gen_seeds.py`, launcher `harnesses/run_campaign.sh`). The H6 harness fuzzes a copy of `io.c` with a peer hook inserted into the four index accessors and `libxenvchan_is_open()`, so that the peer can rewrite any shared field on every read. Ring and caller buffers are exact-size heap allocations, so any out-of-bounds access is caught. Upstream Xen 4.21.2 has byte-identical `io.c` and `init.c`, and none of the 27 patches of Fedora 44's `xen-4.21.2-6` touches `tools/libs/vchan`, so this is also the code inside Fedora 44 qubes.

## Campaigns

They ran on cores 8-15 of one Ubuntu build host (the core of each campaign is in its log header), from 00:24 to 01:25 UTC on 13 December, in fork mode with `-ignore_crashes`, so a crash would have been saved without ending the campaign; [`campaigns/crash-artifacts.txt`](campaigns/crash-artifacts.txt) is empty. Each log header records the host, boot id and the binary's SHA-256. The host's KSM status wasn't recorded. No result depends on timing or memory.

| Campaign | Start (UTC) | Time | Executions | Edges | Features | Corpus | Reports |
|---|---|---|---|---|---|---|---|
| h1-main | 00:23:58 | 61 min | 144,137,531 | 768 | 2052 | 899 | 0/0/0 |
| h1-v4.3.15 | 00:23:58 | 61 min | 141,377,438 | 765 | 2064 | 948 | 0/0/0 |
| h2-main | 00:23:58 | 61 min | 197,495,966 | 1071 | 2311 | 550 | 0/0/0 |
| h2-v4.3.15 | 00:23:58 | 61 min | 205,676,590 | 1073 | 2330 | 530 | 0/0/0 |
| h3-agent-main | 00:56:10 | 28 min | 8,017,824 | 721 | 726 | 128 | 0/0/0 |
| h4-main | 00:23:58 | 30 min | 66,428,051 | 322 | 1346 | 1004 | 0/0/0 |
| h5-qdb-main | 00:34:40 | 50 min | 27,955,809 | 2121 | 2176 | 741 | 0/0/0 |
| h5-qdb-v4.3.3 | 00:35:35 | 49 min | 27,687,869 | 2155 | 2170 | 724 | 0/0/0 |
| h6-vchan | 00:29:43 | 55 min | 5,724,491 | 1160 | 1462 | 509 | 0/0/0 |

Edge counts include libFuzzer's own instrumented code and stopped growing after roughly 15 minutes in every campaign. H2 counts the client-hang inputs without stopping. The stock-versus-fixed corpus replay is in the [client-hang proof](../QubesOS__qubes-core-qrexec__client-hangs-after-peer-dies/README.md). Logs: [`campaigns/logs/`](campaigns/logs/). Script-generated campaign and coverage tables: [`campaigns/campaign-table.md`](campaigns/campaign-table.md), [`campaigns/coverage-table.md`](campaigns/coverage-table.md).

## Coverage

Each final corpus was replayed on a build with coverage instrumentation ([`coverage/<harness>/`](coverage/), per-file and per-function reports, run logs and summaries; the parser functions in [`coverage/targeted-functions.txt`](coverage/targeted-functions.txt)). Whole files: `process_io.c` 260 of 270 lines, `remote.c` 145 of 152, `toml.c` 255 of 273, qubesdb's `db-cmds.c` 485 of 555 and `db-core.c` 189 of 203, the hooked vchan `io.c` 234 of 238. `qrexec-daemon.c` reached 473 of 1309 lines and `qrexec-agent.c` 138 of 618, because most of those files is outside the parsers (main loops, startup, the dom0 client socket). Parser coverage: `handle_message_from_agent()` 114 of 116 lines, `sanitize_message_from_agent()` 57 of 57, `validate_request_id()` 30 of 30, `qrexec_process_io()` 231 of 238, `handle_remote_data_v2()` 87 of 92, `qubes_toml_config_parse()` 131 of 138, `handle_vchan_data()` 61 of 68 (`main`) and 67 of 73 (`v4.3.3`), `libxenvchan_read/recv/write/send()` complete. Not reached by design: the daemon's fallback to `qrexec-policy-exec` and most of `parse_policy_response()`, whose input comes from the trusted policy daemon and was canned.

## What held up

The [audit notes](../../docs/audits/fuzzing-qemu-qrexec-gui-2026-12-13.md#checked-and-found-clean) list the guards that held, per harness. The per-type length checks, request-id allow-list and name sanitizing of the daemon's agent parser, including protocol version 4; the two policy oracles (no input added or changed a policy-request field, and no service name changed the source domain or user the target sees); the chunk-length cap, exit-code handling, unknown-type handling and file-descriptor lifetime of the data stream, on both sides; the agent's length checks on dom0 messages; the TOML parser's NUL, missing-`=`, duplicate-key and type checks; the qubesdb daemon's command allow-list, path and data checks, partial-message handling and watch queues; and libxenvchan's index clamping, offset masking and ring-order checks.

Two other observations: The qubesdb daemon of version 4.3.3, the dom0 version in `current`, calls `memcpy(&hdr, NULL, 0)` on the local client path, which UBSan's nonnull check flags. It copies zero bytes, a qube can't reach it, and `main` already guards it, so the v4.3.3 campaign ran with only that check disabled for `db-cmds.c` ([`notes/known-qdb433-memcpy-null/`](notes/known-qdb433-memcpy-null/)). And in `libxenvchan_write()` blocking mode, the write position would step back by one if the low-level send returned -1, which happens only when the event-channel notify fails for a port that isn't bound in the calling process. A peer can't cause that.

## Not covered

The Python policy daemon was checked only through the first oracle and by reading its request parser. The agent's local trigger socket (same-qube clients), the fork server, socket-service connection setup and the Windows code paths weren't fuzzed.

## Method notes

Harness-side fixes made during smoke tests, before any campaign: re-registering qrexec's exec function (libFuzzer re-runs inputs), leaked buffers on `exit()` paths, a wrong watch-length invariant in H5, and dom0's `SOCKET%d` refusal closing the mocked control vchan in H3. None was a target bug. Edits made after the first campaigns started (the `pipe()` mock and H3's close flag, both for H3; a larger allocation-tracking table; H1's leak-check guard for the coverage build) don't change what H1, H2 and H4 to H6 do. The environment record, source commits and fix commits are in [`notes/environment.md`](notes/environment.md).

## Files

| Path | What |
|---|---|
| `campaigns/logs/` | the nine campaign logs |
| `campaigns/campaign-table.md`, `campaigns/coverage-table.md` | the tables the lane's script produced |
| `campaigns/finish.log`, `campaigns/h3-smoke.log`, `campaigns/core12_followup.log`, `campaigns/crash-artifacts.txt` | campaign end, the H3 smoke run, the second job on core 12, the (empty) artifact list |
| `coverage/` | per-harness coverage reports and the targeted-function list |
| `harnesses/` | harness sources, mocks, Makefiles, seed generator, launcher, the package build files, the lab scripts of the client-hang proof and the coverage script |
| `notes/` | the environment record and the v4.3.3 `memcpy` observation (its input as a hex dump) |

Final corpora and seeds (archives) are not included. In the logs and scripts, `build-host-1` replaces the build host's name, `kvm-host-1` and `baremetal-host-1` the lab hosts' names, `/srv/audit/qrexec-fuzz` the internal work path, `qrexec-fuzz` and `ipc-tests` internal campaign labels, and the test qubes carry role names. Nothing else was changed.

Models used: harnesses and campaigns by Claude Opus 5.5, coverage by Claude Opus 5.5, finding by Claude Opus 5.5, in one session without refusals, text by Claude Fable 5.1.

Written with AI assistance.
