# Facts for the reply on QubesOS/qubes-core-admin#855 (a top-level comment, posted after the PR is open)

Answers ben-grande's comment of 17 Dec 10:14 UTC (https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7802603899):
> Related to qubesd restart, but unspecific to this PR, study why does a qubesd restart takes so long, benchmark and
> open a PR that can help speed up qubesd startup. There are also other points of speed improvements on qubesd, please
> check if VM classes `__lt__` is slow and how to fix it, this is noticeable when looping `app.domains`.

Reader: Ben. He knows qubesd. He wants the answer, the PR link and the findings; the PR body and the proof page carry
the details. One short quote line of his request is enough; no recap of #855.

## The answer and the PR (first)
- The PR: NEW_PR_URL.
- `__lt__` itself isn't slow; qubesd calls it far too often. Every lookup of a qube by name and every `in` check on
  `app.domains` sorts all qubes first, and loading qubes.xml makes about ten such lookups per qube. With 316 qubes one
  load called `QubesVM.__lt__` 1,187,865 times; with the PR 390,285 (the rest come from loops over all qubes and from
  lookups by qube object).
- The PR makes those two scan the dict instead. A qubesd restart until the Admin API answers: 2860 ms to 2415 ms with
  316 qubes (medians, 40 runs per arm, nested R4.4); 1221 ms to 1149 ms with 116 qubes. On bare metal the load of qubes.xml
  went from 2541 to 2015 ms with 316 qubes, from 813 to 736 ms with 116, and from 125 to 123 ms with 16.
- Looping `app.domains` still sorts each time: one loop costs 141-155 us with 316 qubes, with or without the PR. A key
  function in `vms()` would make a loop about twice as fast (55 to 32 us with 116 qubes, 161 to 77 us with 316, in
  the prototype), but it would state the order a second time next to `__lt__`, which `sorted(domains)` in admin.vm.List
  and the tests still use. Not in the PR; ask Ben whether he wants it.

## Where the rest of a restart goes (R4.4, stock package, restart until the Admin API answers, medians)
| qubes | restart |
|---|---|
| 16 | 0.70 s |
| 116, all started at least once | 1.25 s |
| 116, 100 of them never started | 4.1 s |
| 316, all started at least once | 2.84 s |
- Qubes that were never started are unknown to libvirt, and they slow the start down most: the block extension's
  domain-load handler checks the state of every qube for every qube, and for an unknown qube each check is a failed
  libvirt lookup (12,699 in one start with 116 qubes); under the profiler that handler took 4.0 of the 5.1 s load.
  That's the code #855 changes (get_device_attachments), so the PR leaves it alone.
- 20 scans of all installed packages' entry points (`importlib.metadata.entry_points()`), 5.9 ms each on this dom0
  (135 packages): they suggest a possible saving of about 0.1 s per start by reading them once. Not measured as a
  change; ask whether he wants it as a separate PR.
- Python imports about 0.25 s (`import qubes.tools.qubesd`); the old qubesd saves qubes.xml on stop (0.09-0.16 s).

## Questions (one, at the end)
- Should I send the sort key for `vms()` or the one-time entry point scan as separate PRs?

## Trailer
- `Written with AI assistance (<steps and models>).`: analysis, benchmarks and this reply by Claude Opus 5.5; the
  PR's plan and shape reviewed by GPT 6.3 Astra; the reply cut by GPT 6.3 Astra in the council round.
- Proof page: PROOF_URL (same page as the PR).
