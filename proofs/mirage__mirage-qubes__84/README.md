# mirage/mirage-qubes#84, first head `96213ff1`: end-to-end test on bare-metal Qubes OS

This head fixed how mirage-qubes parses messages from its QubesDB, GUI and qrexec peers. On `main`, a bad length field can crash the unikernel or make it wait forever. `Flow.read_line` also gets stuck after the first line, and a valid clipboard message from dom0 is rejected. With this head, bad lengths are rejected when the header is parsed, multi-line input reads correctly, and the clipboard data arrives. Both builds ran over real Xen vchan on bare-metal Qubes OS, and a full `qubes-mirage-firewall` built on each worked the same as a ProxyVM.

This head is no longer the PR. On 13 December 2026 the PR was cut down to four commits: the three parsing fixes from #83 and one negative-size check ([record of that version](../mirage__mirage-qubes__84-mv2/README.md)). The size caps, the `start_connection` error handling and the checks on dom0-only messages were left out and asked about in [mirage/mirage-qubes#85](https://github.com/mirage/mirage-qubes/issues/85). The PR was revised again on 16 December 2026. The [record of that revision](../mirage__mirage-qubes__84-rework/README.md) is the one the PR description links.

## Results over live Xen vchan

| Test | `main` | this head |
|---|---|---|
| QubesDB 64-byte key, no NUL | `Not_found` | key synced |
| QubesDB length -1 / 100,000 | exception / waits | rejected at header parse |
| dom0-format clipboard data | rejected | delivered |
| GUI length -5 / 20 MiB | exception / waits | rejected |
| `read_line`, several lines | stuck after the first line | every line, then `EOF` |
| `read_line`, 80 KB line, no newline | buffered without limit | rejected |
| qrexec frame length -1 / 100,000 | exception / stalls | rejected at once |

Test output and logs:

1. `Qubes.DB`, a 64-byte key with no NUL (`db_nonul64.txt`). `main` fails with `Not_found`. This head syncs the key and ACKs later live writes (`ty=7`).
2. `Qubes.DB`, a `data_len` of -1 and of 100,000 (> 65,536) (`db_neg.txt`, `db_oversize.txt`). `main` raises `Invalid_argument("String.sub / Bytes.sub")`, or the vchan stays open waiting for 100 KB. This head rejects both at header parse: `Failure("Invalid QubesDB message length -1")` / `100000`.
3. `Qubes.GUI`, a raw dom0-format `MSG_CLIPBOARD_DATA` (`gui_clipboard.txt`). `main` logs `Got invalid CLIPBOARD_DATA msg from dom0` and delivers `UNIT`. This head decodes `Clipboard_data: "hello-qubes-clipboard"`.
4. `Qubes.GUI`, an `untrusted_len` of -5 and of 20 MiB (> 16 MiB) (`gui_neg.txt`, `gui_oversize.txt`). `main` raises `Invalid_argument("String.sub / Bytes.sub")`, or waits for 20 MiB. This head rejects both: `Failure("Invalid GUI message length -5")` / `20971520`.
5. `Qubes.RExec.Flow.read_line`, several lines plus a 60 KB line split across chunks (`rexec_readlines.txt`). `main` reads `"alpha"`, then loops returning empty lines (`len=0 preview=""`) until the test stops it at `STUCK_CAP_6`. This head reads `"alpha"` (5 B), `"beta"` (4 B), the 60,000-byte line, then `EOF`.
6. `Qubes.RExec.Flow.read_line`, one 80 KB line with no newline (`rexec_longline.txt`). `main` buffers all 80 KB with no limit. This head fails with `Failure("qrexec: line exceeds max_data_chunk")`.
7. `Qubes.RExec`, a frame length of -1 and of 100,000 (> 66,560) (`rexec_negframe.txt`, `rexec_hugeframe.txt`). `main` raises `Invalid_argument("String.sub / Bytes.sub")`, or stalls waiting for 100 KB. This head rejects both at once: `Failure("Invalid qrexec message length -1")` / `100000`.

## Normal use: `qubes-mirage-firewall` as a ProxyVM

Logs: `fw-regression-base/run.txt` and `fw-regression-head/run.txt`. On both builds, QubesDB firewall rules sync, dom0's `qubes.SetDateTime` call works (it goes through `Flow.read_line`), and the client passes ping, DNS, UDP echo and HTTP.

## What was tested

- Base (`main`): `9196ab92f6d7cf9bf981d9afe6d32323eb0f8d15`.
- PR head: `96213ff1b063ff7fd4ea479f401a58d60a31294c`.

Two PVH unikernels were built reproducibly against each commit:

- Peer test unikernel (`mq84-peer-*.xen`, 48 MB RAM): base `c4aedfa55745c2b7518dfc786459efd28995b11207f5005c2cd1e21fc93e66d5`, PR `d57d8f67bc13b6403a68780a53b0469a4034b6643ba8d2094dfc1d232dac4896`.
- `qubes-mirage-firewall` `1c582c8` (`mq84-fw-*.xen`, 64 MB RAM): base `4c3e49ece3e085c8c91dd1eec0a0dd25538b091e230b2d63af3e125c6d9a0280`, PR `9ccf76e60a93b3cb8a4fd96005140823e2f70c7dc53fcaaa0f67dc115ca025b4`.

The peer test unikernel connects `Qubes.DB`, `Qubes.GUI` and `Qubes.RExec` over Xen vchan to a throwaway Fedora 44 qube with `qubes-libvchan-xen-4.2.8-1.fc44`. That qube plays the other side and sends the test messages. The firewall runs as a ProxyVM between a client qube and a NetVM. In the logs the names of the peer, the client and the NetVM end in `-peer`, `-mcli` and `-mnet`.

## Environment

Bare-metal Qubes OS 4.3.2 with `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, `qubes-db-dom0-4.3.3-1.fc41`, `xen-hypervisor-4.19.6-7.fc41` and dom0 kernel `6.18.64-1.qubes.fc41.x86_64`. KSM (Linux memory page merging) was off (`ksm/run=0`).

## Not covered

Two branches weren't hit over live vchan. The `badport` peer script didn't reach the `Error` branch for an invalid `exec_params` port, because `ocaml-vchan` accepts `"-1"` as a port string in `Vchan.Port.of_string`. The `exit0` script didn't reach the 0-byte `DATA_EXIT_CODE` branch, because an offset mismatch in `MSG_TRIGGER_SERVICE4` skipped the `request_id` lookup. Both scripts are in `raw/`. The OCaml harness tests still cover these two branches.

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
