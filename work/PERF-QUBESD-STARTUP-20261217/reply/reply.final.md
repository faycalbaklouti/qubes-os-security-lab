> please check if VM classes `__lt__` is slow and how to fix it

`__lt__` itself isn't slow, but qubesd calls it far too often. https://github.com/QubesOS/qubes-core-admin/pull/1046 removes most of those calls. Name lookups and `in` checks on `app.domains` each sort all qubes. Loading qubes.xml needs about ten such lookups per qube. With 316 qubes, the PR cuts `QubesVM.__lt__` calls per load from 1,187,865 to 390,285, mostly from loops over all qubes. Both now scan the dict instead of sorting.

I timed qubesd restarts until the Admin API answered (nested R4.4, medians of 40 runs per arm). With 316 qubes it went from 2860 to 2415 ms, and with 116 qubes from 1221 to 1149 ms. On bare metal, loading qubes.xml with 316 qubes went from 2541 to 2015 ms. Method and all samples: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/94c5b085c7a2613e994dd4f1113365515f67957c/proofs/QubesOS__qubes-core-admin__qubesd-startup/README.md

Each loop over `app.domains` still sorts all qubes and takes about 150 us with 316 qubes, with or without the PR. A sort key in `vms()` would make a loop about twice as fast. I left it out because it would duplicate the ordering in `__lt__`, which `sorted(domains)` in admin.vm.List and the tests still use.

Median restart times with the stock R4.4 package:

| qubes | restart |
|---|---|
| 16 | 0.70 s |
| 116, all started at least once | 1.25 s |
| 116, 100 of them never started | 4.1 s |
| 316, all started at least once | 2.84 s |

Qubes that never started cause the biggest delay because libvirt doesn't know them. The block extension's domain-load handler checks the state of every qube for every qube. Each check on an unknown qube fails a libvirt lookup. #855 changes that code (`get_device_attachments`), so the new PR leaves it alone.

Each start scans all installed packages' entry points 20 times, at 5.9 ms per scan on this dom0. Reading them once could save about 0.1 s. I haven't measured that change.

Should I send the sort key for `vms()` and the one-time entry point scan as separate PRs?

Written with AI assistance (Claude Opus 5.5 did the analysis and the benchmarks and drafted this reply, GPT 6.3 Astra reviewed the PR's plan and shape and cut this reply).
