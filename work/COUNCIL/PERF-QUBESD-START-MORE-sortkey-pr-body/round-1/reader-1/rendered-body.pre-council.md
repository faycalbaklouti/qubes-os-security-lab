 On main, every loop over app.domains sorts all qubes. Each comparison calls `__lt__` to read both names again. With 316 qubes, one qubesd start sorts the collection 4,094 times and calls `__lt__` 2.4 million times. Most of these sorts come from lookups by name, which #1046 removes. The rest come from loops over all qubes, such as the netvm loop check.

vms() computes one key per qube. That key alone defines the order: dom0 first, then the other qubes by name. admin.vm.List skips the second sort because policy filters only drop qubes and preserve their order. Tests cover out-of-order additions, filtering out a middle qube and listing a qube named before dom0. With 316 qubes this saves about 0.4 s of a 2.9 s restart on main, and 0.1 s once #1046 is merged.

 A RemoteVM named before dom0 compared as both smaller and larger than dom0, so its position depended on insertion order. It now comes after dom0, like every other qube.

[collapsed: Testing and verification]

[collapsed: Restart, R4.4 lab, 316 qubes]

[collapsed: Call counts, one qubesd start with 316 qubes]

[collapsed: Unit tests]

Asked for in https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7837492022.

Written with AI assistance: Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests; GPT 6.3 Astra reviewed the plan and the shape of the tree and cut this text; nothing was checked by hand.
