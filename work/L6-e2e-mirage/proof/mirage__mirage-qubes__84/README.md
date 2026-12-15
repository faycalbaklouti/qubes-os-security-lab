# End-to-end proof: mirage/mirage-qubes#84

This PR fixes how `mirage-qubes` parses messages from its QubesDB, GUI and qrexec peers. On `main`, a bad length field can crash the unikernel or make it wait forever. `Flow.read_line` also gets stuck after the first line, and a valid clipboard message from dom0 is rejected. With this PR, bad lengths are rejected when the header is parsed, multi-line input reads correctly, and the clipboard data arrives.

We tested both builds over real Xen vchan on bare-metal Qubes OS. We also ran a full `qubes-mirage-firewall` as a ProxyVM on both builds to check that normal use doesn't regress.

## What was tested

| | Commit |
|---|---|
| Base (`main`) | `9196ab92f6d7cf9bf981d9afe6d32323eb0f8d15` |
| PR head | `96213ff1b063ff7fd4ea479f401a58d60a31294c` |

We built two PVH unikernels reproducibly against each commit.

| Unikernel | RAM | base sha256 | PR sha256 |
|---|---|---|---|
| Peer test (`mq84-peer-*.xen`) | 48 MB | `c4aedfa55745c2b7518dfc786459efd28995b11207f5005c2cd1e21fc93e66d5` | `d57d8f67bc13b6403a68780a53b0469a4034b6643ba8d2094dfc1d232dac4896` |
| `qubes-mirage-firewall` `1c582c8` (`mq84-fw-*.xen`) | 64 MB | `4c3e49ece3e085c8c91dd1eec0a0dd25538b091e230b2d63af3e125c6d9a0280` | `9ccf76e60a93b3cb8a4fd96005140823e2f70c7dc53fcaaa0f67dc115ca025b4` |

The peer test unikernel connects `Qubes.DB`, `Qubes.GUI` and `Qubes.RExec` over Xen vchan to a throwaway Fedora 44 qube, `e2e-l6-peer` (`qubes-libvchan-xen-4.2.8-1.fc44`). That qube plays the other side and sends the test messages. The firewall runs as a ProxyVM between the client `e2e-l6-mcli` and the NetVM `e2e-l6-mnet`.

## Environment

Bare-metal Qubes OS 4.3.2 with `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, `qubes-db-dom0-4.3.3-1.fc41`, `xen-hypervisor-4.19.6-7.fc41` and dom0 kernel `6.18.64-1.qubes.fc41.x86_64`. KSM was off (`ksm/run=0`).

## Results over live Xen vchan

| Test (log) | `main` | PR head |
|---|---|---|
| `Qubes.DB` 64-byte key with no NUL (`db_nonul64.txt`) | Fails with `Not_found` | Syncs the key and ACKs later live writes (`ty=7`) |
| `Qubes.DB` `data_len` of -1 and 100,000 (> 65,536) (`db_neg.txt`, `db_oversize.txt`) | `Invalid_argument("String.sub / Bytes.sub")`, or vchan stays open waiting for 100 KB | Rejected at header parse: `Failure("Invalid QubesDB message length -1")` / `100000` |
| `Qubes.GUI` raw dom0-format `MSG_CLIPBOARD_DATA` (`gui_clipboard.txt`) | Logs `Got invalid CLIPBOARD_DATA msg from dom0` and delivers `UNIT` | Decodes `Clipboard_data: "hello-qubes-clipboard"` |
| `Qubes.GUI` `untrusted_len` of -5 and 20 MiB (> 16 MiB) (`gui_neg.txt`, `gui_oversize.txt`) | `Invalid_argument("String.sub / Bytes.sub")`, or waits for 20 MiB | Rejected: `Failure("Invalid GUI message length -5")` / `20971520` |
| `Qubes.RExec.Flow.read_line`, several lines plus a 60 KB line split across chunks (`rexec_readlines.txt`) | Reads `"alpha"`, then loops returning empty lines (`len=0 preview=""`) until the test stops it at `STUCK_CAP_6` | Reads `"alpha"` (5 B), `"beta"` (4 B), the 60,000-byte line, then `EOF` |
| `Qubes.RExec.Flow.read_line`, one 80 KB line with no newline (`rexec_longline.txt`) | Buffers all 80 KB with no limit | `Failure("qrexec: line exceeds max_data_chunk")` |
| `Qubes.RExec` frame length of -1 and 100,000 (> 66,560) (`rexec_negframe.txt`, `rexec_hugeframe.txt`) | `Invalid_argument("String.sub / Bytes.sub")`, or stalls waiting for 100 KB | Rejected at once: `Failure("Invalid qrexec message length -1")` / `100000` |

## Regression check: `qubes-mirage-firewall` as ProxyVM

Logs: `fw-regression-base/run.txt` and `fw-regression-head/run.txt`.

Both builds behave the same. QubesDB firewall rules sync, dom0's `qubes.SetDateTime` call works (it goes through `Flow.read_line`), and the client passes ping, DNS, UDP echo and HTTP.

## Not covered

Two branches weren't hit over live vchan. The `badport` peer script didn't reach the `Error` branch for an invalid `exec_params` port, because `ocaml-vchan` accepts `"-1"` as a port string in `Vchan.Port.of_string`. The `exit0` script didn't reach the 0-byte `DATA_EXIT_CODE` branch, because an offset mismatch in `MSG_TRIGGER_SERVICE4` skipped the `request_id` lookup. Both scripts are in `raw/`. The OCaml harness tests still cover these two branches.
