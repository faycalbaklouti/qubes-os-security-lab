1. This is a follow-up to Ben’s questions about #1047. It measures how device listing scales with mostly PVH qubes, how long `qvm-ls` waits during block attach and detach, and whether the other performance PRs help.

2. Users with many running qubes and block devices wait several seconds for device listings. During attach or detach, qubesd also stalls unrelated requests, including `qvm-ls`, while it enumerates devices and waits for libvirt.

3. #1047 reduces repeated reads of domain XML, cutting the number of `XMLDesc` calls during attach from 1,514 to 64 and during detach from 1,504 to 33. It leaves the synchronous libvirt attach and detach calls unchanged.

4. Device enumeration accounts for most of the measured delay. `admin.vm.List` itself takes only a few milliseconds, so speeding it up wouldn't address the wait. The reason for choosing this particular caching design isn't stated.

5. I'd check that cached device information stays correct after attach, detach, hotplug and qube shutdown. I'd also want a bare-metal comparison before generalizing the timings. The opening attributes the December 19 slowdown to CPU contention more confidently than the later evidence warrants.

6. I skimmed these sentences:

   > The stock packages were back at the end, with `rpm -V` showing only `/var/run/qubes`.

   > The medians of those peaks per attach were 924 / 269 / 261 / 291 ms (A / B / C / D) and per detach 958 / 304 / 286 / 267 ms.

   > Written with AI assistance: Gemini 4 Neon read the code, wrote the benchmark scripts, built the packages, ran every measurement and the qubesd profiling; Claude Opus 5.5 checked the key numbers against the raw data, placed the 19 Dec calls and grepped both commits for `virt_mode`, and wrote this page and the reply; GPT 6.3 Astra reviewed the plan and the reply; nothing was checked by hand.

7. There's no collapsed “Testing and verification” section here. I'd open one on the PR to check the correctness tests and whether the performance improvement holds on real hardware. This page already gives me the nested benchmark results.
