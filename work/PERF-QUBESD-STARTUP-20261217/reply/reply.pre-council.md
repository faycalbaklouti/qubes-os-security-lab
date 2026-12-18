> please check if VM classes `__lt__` is slow and how to fix it

`__lt__` itself isn't slow, but qubesd calls it far too often. NEW_PR_URL removes most of those calls. Every lookup of a qube by name and every `in` check on `app.domains` sorts all qubes first, and loading qubes.xml needs about ten such lookups per qube. With 316 qubes, one load called `QubesVM.__lt__` 1,187,865 times. With the PR it calls it 390,285 times, mostly from loops over all qubes. The PR makes those two operations scan the dict instead of sorting.

I timed a qubesd restart until the Admin API answers, on nested R4.4, with medians of 40 runs per arm. With 316 qubes it went from 2860 to 2415 ms, and with 116 qubes from 1221 to 1149 ms. On bare metal, loading qubes.xml with 316 qubes went from 2541 to 2015 ms. Method and all samples: PROOF_URL

Looping over `app.domains` still sorts every time. That costs about 150 us per loop with 316 qubes, with or without the PR. A sort key in `vms()` would make a loop about twice as fast. But it would define the order a second time next to `__lt__`, and `sorted(domains)` in admin.vm.List and the tests still use `__lt__`. So I left it out of the PR.

Here is how long a restart takes with the stock package (R4.4, medians):

| qubes | restart |
|---|---|
| 16 | 0.70 s |
| 116, all started at least once | 1.25 s |
| 116, 100 of them never started | 4.1 s |
| 316, all started at least once | 2.84 s |

Qubes that were never started slow the restart down the most, because libvirt doesn't know them. The block extension's domain-load handler checks the state of every qube for every qube. For a qube libvirt doesn't know, each check is a failed libvirt lookup, and one start with 116 qubes made 12,699 of them. Under the profiler that handler took 4.0 of the 5.1 s load. #855 changes that code (`get_device_attachments`), so the new PR leaves it alone.

The rest is smaller. Each start scans all installed packages' entry points 20 times, at 5.9 ms per scan on this dom0. Reading them once would probably save about 0.1 s, but I haven't measured that change. Python imports take about 0.25 s, and the old qubesd spends 0.09-0.16 s saving qubes.xml when it stops.

Should I send the sort key for `vms()` and the one-time entry point scan as separate PRs?

Written with AI assistance (Claude Opus 5.5 did the analysis and the benchmarks and drafted this reply, GPT 6.3 Astra reviewed the PR's plan and shape and cut this reply).
