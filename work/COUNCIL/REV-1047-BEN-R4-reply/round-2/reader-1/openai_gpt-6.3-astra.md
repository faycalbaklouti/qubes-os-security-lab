1. This is a follow-up on whether the mix of HVM and PVH qubes affects device management performance. The new measurements show much shorter waits for `qvm-ls` during block attach and detach, but synchronous libvirt calls still block qubesd.

2. Users listing qubes while attaching or detaching a block device through sys-usb have to wait for qubesd to finish other work. The effect on GUI users and `qvm-usb attach` remains unverified.

3. The branch cuts the time spent listing sys-usb block devices to resolve a port from about 800 ms to 50–90 ms. How it achieves that is not stated.

4. Device listing accounts for most of the measured wait, while answering `qvm-ls` itself takes only 1–3 ms. Why this particular implementation was chosen is not stated.

5. I'd check what #9902 actually reports before keeping `Fixes`. Does the reported delay involve block devices or USB forwarding? Can the remaining synchronous libvirt calls still reproduce it under CPU pressure? I'd also want to see the timing ranges, not just the medians.

6. I would have skimmed these sentences:

   > Yes, it did.

   > With 27 PVHs, 2 HVMs and dom0 running, `qvm-block ls` takes 2938 ms on main and 369 ms on this branch, against 2213 ms and 352 ms with 8 running.

   > The attach wait is mostly gone, as the table shows.

   > Written with AI assistance (benchmarks and qubesd profiling by Gemini 4 Neon, reply and proof page by Claude Opus 5.5, reviewed by GPT 6.3 Astra).

7. There's no “Testing and verification” fold in this reply. I would open the proof page to check the timing ranges and the comparison with booted HVMs, but `PROOF_URL` is still a placeholder.
