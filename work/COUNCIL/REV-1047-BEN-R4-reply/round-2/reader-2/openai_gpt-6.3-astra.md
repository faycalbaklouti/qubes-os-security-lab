1. This is a follow-up benchmark of #1047 with mostly PVH qubes running. It explains why the earlier HVM-heavy run was slower, measures how long `qvm-ls` waits during block attach and detach, and checks whether the other performance PRs help.

2. Users listing devices or running `qvm-ls` while attaching or detaching block devices can wait seconds for qubesd to respond. Device enumeration and synchronous libvirt calls block its event loop, even though `admin.vm.List` itself takes only a few milliseconds.

3. #1047 reduces repeated reads of domain XML during device enumeration. With 30 running qubes, block attach makes 64 XML reads instead of 1,514. Median concurrent `qvm-ls` time falls from 847 to 213 ms. The synchronous libvirt calls remain unchanged.

4. Device enumeration accounts for most of the measured delay on main. Reducing that work lets qubesd answer other requests sooner. How #1047 avoids the repeated reads isn't stated.

5. I'd check how cached device information stays current across attach, detach and qube shutdown. I'd also want a bare-metal comparison and a run with a CPU-starved frontend to distinguish the remaining libvirt stalls from enumeration delays. The earlier 3.2-second call wasn't timestamped, so its attribution to detach is still an inference.

6. I skimmed these sentences:

   - “The 19 Dec run is on the [earlier proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6154335b472051d98e6456cece1a7d00d4d7d358/proofs/QubesOS__qubes-core-admin__1047-first-listing/README.md).”
   - “After restoring the stock packages, `rpm -V` showed only `/var/run/qubes`.”
   - “The medians of those peaks per attach were 924 / 269 / 261 / 291 ms (A / B / C / D) and per detach 958 / 304 / 286 / 267 ms.”
   - “All numbers for both modes and both `qvm-ls` forms are in `concurrent-summary.json`.”
   - “Written with AI assistance: Gemini 4 Neon read the code, wrote the benchmark scripts, built the packages, ran every measurement and the qubesd profiling; Claude Opus 5.5 checked the key numbers against the raw data, placed the 19 Dec calls and grepped both commits for `virt_mode`, and wrote this page and the reply; GPT 6.3 Astra reviewed the plan and the reply; nothing was checked by hand.”

7. There’s no “Testing and verification” fold in this rendering. The measurements are already visible. I'd open the linked timing profile to check the event-loop stalls against the libvirt calls.
