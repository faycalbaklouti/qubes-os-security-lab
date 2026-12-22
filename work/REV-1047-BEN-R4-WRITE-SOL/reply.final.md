#1047 builds one attachment map per block listing, so warm `qvm-block ls` went from 352 ms at eight running qubes to just 369 ms at 30. The 30 included 27 PVH qubes, `sys-net` and `sys-usb` as HVMs, and dom0. Neither build checks `virt_mode` for block or PCI listings or for block attach/detach.

The 3.2 s call was concurrent. A background thread looped `qvm-ls --raw-list` across attach, detach and the pauses between them. The reconstructed timeline puts the peak in `detachDevice`. In the same-boot comparison, ten qubes waiting at SeaBIOS each used 14-15% of one vCPU. That points to the 22 firmware-only qubes in the earlier run as the main source of the slowdown. With ten booted HVM qubes in place of ten PVH qubes, the warm block listing median on `main` was only 7.5% higher.

In the new run `qvm-ls` started 100 ms after each block operation began. All six probes per build and operation overlapped. These are medians at 30 running qubes on nested Qubes OS 4.4.1 Rdevel, with KSM off on the host and in dom0.

| Test | `main` | #1047 |
|---|---:|---:|
| Warm `qvm-block ls` | 2,938 ms | 369 ms |
| Warm `qvm-pci ls` | 1,003 ms | 761 ms |
| Idle `qvm-ls` | 157 ms | 163 ms |
| `qvm-ls` during block attach | 847 ms | 213 ms |
| `qvm-ls` during block detach | 918 ms | 235 ms |

The single attachment map cut `XMLDesc` calls from 1,514 to 64 in the attach profile. The largest `qubesd` event-loop stall there fell from about 800 ms to 75 ms. The PCI listing uses cached device and attachment lists. The availability scan and synchronous `attachDevice` and `detachDevice` calls can still block the loop.

#1046, #1049, #1050 and #1051 stacked cleanly and cut median `qubesd` restart time from 778 ms on #1047 alone to 658 ms (1,346 ms on `main`). #1047 accounts for most of the listing and concurrent-call gains. Adding client `main` and QubesOS/qubes-core-admin-client#541 made no clear difference to one-shot `qvm-ls`. [Benchmark scripts, samples and profiles](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/31894c255c221dce97b0ccac5e6f00cb1055a27a/proofs/QubesOS__qubes-core-admin__1047-r4-pvh-concurrent/README.md)

I didn't test `qvm-usb attach` or GUI responsiveness. With the synchronous libvirt calls still in place, would you keep `Fixes QubesOS/qubes-issues#9902` or drop it?

Written with AI assistance (benchmarks and qubesd profiling by Gemini 4 Neon, reply and proof page by GPT 6.2 Sol, reviewed by Gemini 4 Neon).
