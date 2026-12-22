By building one attachment map per block listing, #1047 keeps warm `qvm-block ls` at 369 ms with 30 running qubes, up from 352 ms at eight. It also caches PCI device and attachment lists. The 30 included 27 PVH qubes, `sys-net` and `sys-usb` as HVMs, and dom0. Neither build checks `virt_mode` for block or PCI listings or block attach/detach.

The 3.2 s call was concurrent: a background thread looped `qvm-ls --raw-list` through attach and detach. The reconstructed timeline puts the peak in `detachDevice`. Ten qubes waiting at SeaBIOS each used 14-15% of a vCPU in the same-boot check. That points to CPU load from the 22 firmware-only qubes in the earlier run. Swapping ten PVH qubes for booted HVM qubes raised the warm block listing median on `main` by 7.5%.

In the new run, all six `qvm-ls` probes per build and operation overlapped the block attach or detach they started 100 ms into. These medians are for 30 running qubes on nested Qubes OS 4.4.1 Rdevel, with host and dom0 KSM off.

| Test | `main` | #1047 |
|---|---:|---:|
| Warm `qvm-block ls` | 2,938 ms | 369 ms |
| Warm `qvm-pci ls` | 1,003 ms | 761 ms |
| Idle `qvm-ls` | 157 ms | 163 ms |
| `qvm-ls` during block attach | 847 ms | 213 ms |
| `qvm-ls` during block detach | 918 ms | 235 ms |

In the attach profile, the largest `qubesd` event-loop stall fell from about 800 ms to 75 ms. `XMLDesc` calls dropped from 1,514 to 64, but the availability scan and synchronous libvirt calls can still block the loop.

#1046, #1049, #1050 and #1051 stacked cleanly and cut median `qubesd` restart time from 778 to 658 ms (1,346 ms on `main`). #1047 accounts for most of the listing and concurrent-call gains. Adding client `main` and QubesOS/qubes-core-admin-client#541 made no clear difference to one-shot `qvm-ls`. [Benchmark scripts, samples and profiles](PROOF_URL)

I didn't test `qvm-usb attach` or GUI responsiveness, and `attachDevice` and `detachDevice` are still synchronous. Would you keep `Fixes QubesOS/qubes-issues#9902` or drop it?

Written with AI assistance (benchmarks and qubesd profiling by Gemini 4 Neon, reply and proof page by GPT 6.2 Sol, reviewed by Gemini 4 Neon).
