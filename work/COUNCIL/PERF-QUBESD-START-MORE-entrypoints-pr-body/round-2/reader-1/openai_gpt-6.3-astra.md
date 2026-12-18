1. This speeds up qubesd startup by avoiding repeated scans of installed Python packages for entry points. The trade-off is that qubesd must restart to discover newly installed VM classes, device classes and pool drivers.

2. Every time qubesd starts, it reads each installed package's metadata 20 times. The repeated parsing costs about 0.1 seconds, even on systems with few qubes.

3. All entry point readers share a cache of entry point groups for the lifetime of the process. This reduces the number of metadata scans at startup from 20 to 4.

4. Caching individual names still requires scanning package metadata for each previously unseen name. Caching groups lets different lookups reuse the same scan.

5. Do packages that install new VM classes, device classes or pool drivers restart qubesd themselves? If not, what happens when a user tries to use one immediately after installation? I'd also check whether the measured saving holds for a full daemon restart and what accounts for the remaining four scans.

6. I'd have skimmed these sentences:

   > get_entry_point_one() filters by name and has cached names since b02b513c.

   > Asked for in https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7837492022.

   > Written with AI assistance: Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests, GPT 6.3 Astra reviewed the plan and the shape of the tree and cut this text, and nothing was checked by hand.

7. Yes. I'd want to see how much faster qubesd actually becomes ready to serve requests, how consistent the measurements are, and whether the tests cover the change in plugin discovery.
