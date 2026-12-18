At startup, qubesd reads every installed package's metadata 20 times. Most reads come from building Admin API method lists at import and from get_entry_point_one() looking up each new name. Reparsing those entry points costs about 0.1 s per start regardless of qube count.

All readers now share a per-process cache of entry point groups, cutting startup reads from 20 to 4. get_entry_point_one() filters by name and has cached names since b02b513c.

New VM classes, device classes and pool drivers now require a qubesd restart. Extensions and Admin API methods already do. Updating qubes-core-dom0 restarts qubesd.

[collapsed: Testing and verification]

[collapsed: Restart, R4.4 lab, 316 qubes]

[collapsed: Import of qubesd and load of qubes.xml]

[collapsed: Unit tests]

Asked for in https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7837492022.

Written with AI assistance: Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests, GPT 6.3 Astra reviewed the plan and the shape of the tree and cut this text, and nothing was checked by hand.
