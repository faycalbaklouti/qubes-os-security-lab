Yes, it did. I reran it with more PVH qubes on nested R4.4 with KSM off. Tables, scripts and samples: PROOF_URL

> If you try with less HVMs and more PVHs (still up to 30 running qubes), does the time to do some operations drastically change (depending on `virt_mode` validation)?

No. I checked block and PCI listings, block attach and detach, and PCI attach. Only PCI attach reads `virt_mode`. With 27 PVHs, 2 HVMs and dom0 running, `qvm-block ls` takes 2938 ms on main and 369 ms on this branch, against 2213 ms and 352 ms with 8 running. `qvm-pci ls` takes 1003 ms and 761 ms.

The 7.7 s on main from 19 Dec probably came from the HVMs without an OS. Each one used about 15% CPU at the SeaBIOS screen, and 22 of them shared 8 vCPUs. In the same boot, 10 booted idle HVMs in place of 10 PVHs made `qvm-block ls` 5-8% slower.

> which method did you use for this?

Neither exactly. A background thread looped over `qvm-ls --raw-list` during three `qvm-block attach` and `detach` cycles. Its longest call took 3.2 s. There were no timestamps, but summed call durations suggest every call over 1 s on this branch overlapped a detach.

With your second method, I started `qvm-ls` 100 ms into each sys-usb block attach or detach. All 6 runs per operation overlapped. Medians in ms for 30 running qubes (ranges on the proof page):

| | main | this PR | this PR + #1046, #1049, #1050, #1051 |
|---|---:|---:|---:|
| `qvm-ls` alone (12 runs) | 157 | 163 | 172 |
| `qvm-ls` during attach (6 runs) | 847 | 213 | 199 |
| `qvm-ls` during detach (6 runs) | 918 | 235 | 223 |
| qubesd restart (8 runs) | 1346 | 778 | 658 |

qubesd answers `qvm-ls` itself in 1-3 ms, but its event loop is busy with two other steps. First, the client lists all sys-usb block devices to resolve one port. This takes 50-90 ms on this branch instead of about 800 ms. Second, the block extension calls libvirt's `attachDevice()` and `detachDevice()` synchronously, so qubesd answers nothing until they return. Those calls take 40-110 ms here, and probably seconds when the frontend is short of CPU, as on 19 Dec.

> You may also consider your other open PRs related to performance and see if they help here.

The four PRs in the table merge cleanly onto this branch and together mostly shorten qubesd restarts. Adding qubes-core-admin-client main with #541 showed no clear improvement in one-shot `qvm-ls`, attach or detach in these runs.

The attach wait is mostly gone, as the table shows. But the synchronous libvirt calls remain, and I didn't test `qvm-usb attach` (the USB proxy listed no devices in the lab) or measure GUI responsiveness. Should this PR keep `Fixes QubesOS/qubes-issues#9902`, or use a non-closing reference?

Written with AI assistance (benchmarks and qubesd profiling by Gemini 4 Neon, reply and proof page by Claude Opus 5.5, reviewed by GPT 6.3 Astra).
