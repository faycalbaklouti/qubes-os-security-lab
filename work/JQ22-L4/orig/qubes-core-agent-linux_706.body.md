Uses 256 KiB vchan buffers instead of the default 64 KiB in `qvm-connect-tcp` when the qube's `xen_gntalloc` limit is high enough. In a test of the same calling setup on one real machine, data moved 2.0-2.6 times as fast.

### Change

- At startup, `qvm-connect-tcp` reads `/sys/module/xen_gntalloc/parameters/limit`.
- If the limit is at least `16384` (as in qubes with the GUI agent, which raises it to `2^30`), it passes `--buffer-size=262144` to `qrexec-client-vm`. Otherwise (headless qubes at the default `1024` pages), it keeps the default 64 KiB buffers so concurrent connections are not exhausted.
- Memory cost: Each open connection shares 129 grant pages (516 KiB) instead of 33 (132 KiB), about 101 MiB vs 26 MiB at 200 concurrent connections. A peer that holds pages mapped after a connection closes retains ~3.9x more pages per connection.

### Verification

- Real hardware (Qubes OS 4.3, Xen 4.19.6, stock qrexec 4.3.15, from a Fedora 44 qube to new disposables with 4 vCPUs each, 9 transfers of 512 MiB per direction and size, pattern-checked through a socat listener + `qrexec-client-vm` into a test sink; not `qubes.ConnectTCP` end-to-end):
  - Calling qube receiving: median 6,446 vs 2,454 Mbit/s (~2.6x), ~38% less qrexec CPU.
  - Calling qube sending: median 4,860 vs 2,440 Mbit/s (~2.0x; single transfers overlapped 3,716–6,534 vs 2,098–4,790), ~26% less qrexec CPU.
  - Over plain qrexec (no socat, 3 disposables per size): no visible impact on 64-byte round-trip latency or vchan setup time.
- Live nested Qubes 4.3: Verified the patched script selects 256 KiB at limit `2^30` and default 64 KiB at `1024` (128 MiB intact). With 25 simultaneous connections (400 attempts per setting; 192 stock and 227 patched completed), failure/hang rates did not increase and no completed transfer had corrupted data.
- Scripts and raw logs: https://gist.github.com/faycalbaklouti/837c684c7daf071a46f08bfc19090076 (lab: Part 3, real hardware: Part 4).

Written with AI assistance.
