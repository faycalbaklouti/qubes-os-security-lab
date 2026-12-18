# qubesd start: candidates that were measured and not sent

ben-grande asked on QubesOS/qubes-core-admin#1046 for more changes that speed up the qubesd start, each in its own pull
request. Three were sent: one entry point read per group, a sort key for the qube collection, and a netvm loop check
that walks up the netvm chain. The candidates below were measured on R4.4 with 316 qubes and left out. A change was
kept only if it saved at least 50 ms of the start or of the load of qubes.xml. It also had to be small and change no
behaviour beyond what its pull request states.

| candidate | measured | why it wasn't sent |
|---|---|---|
| Keep a sorted tuple in the collection and drop it on add and delete | Load of 316 qubes on top of #1046: 1519 ms before, 1339 ms with it (the sort key alone: 1444 ms) | It adds state to the collection, and tests write to `app.domains._dict` directly. A first prototype went stale inside `add()` and loaded different netvms. ben-grande called dropping `sorted()` a bit risky. |
| The LVM driver's `ThinVolume.revisions` scans all logical volumes for each volume | 1,863 calls and 637,000 `str.startswith` calls, 0.15 s under the profiler (about 50 ms without it), mostly when qubesd saves on stop | Below the threshold, and most of it is outside the start. |
| `add()` checks the qid and the name with `in`, which builds a tuple per qube, twice for each added qube | 634 calls and 100,000 tuples, 0.54 s under the profiler on main and 0.30 s with #1046 | It touches the lookups that #1046 changes, so it can follow once #1046 is merged. Not measured as a change. |
| `qubes.property.__get__` raises and catches `AttributeError` for every default | 3.7 million calls on main, 1.7 million with #1046 | Most calls come from the sorts and the netvm loop check that the sent pull requests change. A change to the core descriptor would be a micro-optimisation, and #165 (2017, still open) touched the same code. |
| `internal.GetSystemInfo` rebuilds the system info of all qubes | 3 rebuilds right after the start, 0.53 s under the profiler on main | A cost after the start, not on its path. Not studied further. |
| A `traceback.extract_stack()` for a debug log in `Qubes.__init__`, and an XPath query per qube in `_migrate_global_properties` | 1 to 5 ms, and about 6 ms | Below the threshold. |
| The block extension's `domain-load` handler (`get_device_attachments`) | 1.69 s under the profiler | #1047 changes it. |

release4.3 doesn't have b02b513c ("Cache pure function to get entry points"). On R4.3 bare metal, one load of 316
qubes reads the entry points 331 times and takes 4600 ms. With b02b513c cherry-picked, it reads them 18 times and takes
2405 ms (with 116 qubes, 1394 and 612 ms). The entry point pull request says so in its testing section.

Written with AI assistance: Claude Opus 5.5 profiled qubesd, built and measured each candidate and wrote this note, and nothing was checked by hand.
