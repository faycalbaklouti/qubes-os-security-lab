# QubesOS/qubes-linux-utils#156: faster file-copy checksum and 64 KiB chunks

PR head: `97b92690` (2 commits). Tested code: the two PR commits applied to `v4.3.19` (the installed version; lab head `9037cb46`), built as `qubes-utils-4.3.19-1.fc44.l3pr156` (see `BUILD.md`). Stock: the official `qubes-utils-libs-4.3.19-1.fc44` already in the template. `libqubes-rpc-filecopy.so.2` hashes in the log: stock `e9ed46ba...`, PR `ef41b52f...`.

Environment: bare-metal Qubes OS 4.3.2, Xen 4.19.6, Fedora 44 qubes (2 vCPU, 1000 MB each, 4 GiB private volume). Date: 2026-12-12.

KSM: off (dom0 `/sys/kernel/mm/ksm/run` = 0 during the runs; Xen does not merge guest pages).

## What was run

Script `t156.sh`, raw output `run.log`. Four AppVMs: `e2e-l3-fs`, `e2e-l3-fs2` (stock) and `e2e-l3-fp`, `e2e-l3-fp2` (PR). A 512 MiB random file was copied with `qvm-copy-to-vm` three times per pair. CPU is the whole qube's busy time from `/proc/stat` (user+nice+system+irq+softirq) over the copy, so it includes qrexec and the kernel, not just the checksum.

## Result (512 MiB, 3 runs each)

| Sender -> receiver | Wall time (s) | Sender qube CPU (s) | Receiver qube CPU (s) | Checksum |
|---|---|---|---|---|
| stock -> stock | 2.70, 2.59, 2.90 | 1.83, 1.76, 1.91 | 1.90, 1.76, 1.92 | match |
| PR -> PR | 2.76, 1.77, 1.82 | 0.97, 0.89, 0.94 | 1.01, 1.00, 0.99 | match |
| stock -> PR | 2.97, 3.09, 2.65 | 1.86, 1.98, 1.83 | 1.28, 1.36, 1.32 | match |
| PR -> stock | 2.58, 2.75, 2.67 | 1.02, 0.98, 0.93 | 2.07, 2.03, 1.94 | match |

Every copy exited 0 and the SHA-256 of the received file matched the source, so the new CRC is wire-compatible in both directions with unpatched peers.

Regression, for stock -> PR, PR -> stock and PR -> PR:

- directory tree (200 files of 1 to 50 KB in 4 directories, a subdirectory and a symlink): exit 0, digest of all file hashes matches the source, symlink kept;
- `qvm-move-to-vm` of a 1 MB file: exit 0, source removed, hash matches;
- interrupted copy (sender killed after 1.5 s): the copy stops, no partial file is left in `~/QubesIncoming/<source>/`; same with stock and PR.

Not covered: dom0 file copies (`qvm-copy-to-vm` from dom0, dom0 updates) were not run; the qube-to-qube path uses the same `qrexec-lib` code.
