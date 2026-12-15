When the clockvm accepts a `qubes.GetDate` call and never answers, dom0's `qubes.GetDate` and `qvm-sync-clock` wait forever, each keeping a `qrexec-client` in dom0. Any qube can call `qubes.GetDate`, so these pile up.

`qubes.GetDate` now passes requests to the clockvm one at a time and gives up on a request after 10 seconds. Waiting for other requests has its own 60 second limit, because every running qube asks at once after resume from suspend. `qvm-sync-clock` also gives up after 10 seconds.

The first commit fixes `qubes.GetDate` when dom0 is the clockvm. Reading `clockvm.klass` sends `admin.vm.List` to dom0, which lists every qube, so qubesadmin raises an `AssertionError`. It now compares the name.

Results from a harness that runs the real scripts with a stand-in qubesadmin whose clockvm answer is a real child process:

| Case | main | this PR |
|---|---|---|
| 40 callers, clockvm never answers: most `qrexec-client`s at once | 40 | 1 |
| 60 callers, clockvm answers in 0.6 s: callers that got the time | 60 | 60 |
| Same 60 callers: time until the last one is done | 1 s | 39 s |

The last row is the cost of serializing. The new tests in `qubes/tests/rpc_getdate.py` fail on main and pass here, and `black -l80` and pylint are clean. Grant-page exhaustion itself was not reproduced, and this was not run on a live dom0. The dom0 `xen_gntalloc` limit is raised separately in QubesOS/qubes-core-admin-linux#253.

Related to QubesOS/qubes-issues#11373

Written with AI assistance.
