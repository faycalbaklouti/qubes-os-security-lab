At startup, qubesd reads all installed packages' metadata 20 times. Importing qubes.api.admin takes ten reads to build the Admin API method lists. One builds the AdminExtension handler list and one loads the extensions. get_entry_point_one() accounts for eight more, one per new class, pool driver or device bus name. Repeatedly parsing every package's entry points costs about 0.1 s per start regardless of qube count.

Cache each entry point group per process, as get_entry_point_one() has cached names since b02b513c. All readers share the cache, and get_entry_point_one() filters by name. Startup takes 4 reads instead of 20.

New VM classes, device classes and pool drivers now require a qubesd restart. Extensions and Admin API methods already require it, and updating qubes-core-dom0 restarts qubesd.

[collapsed: Testing and verification]

[collapsed: Restart, R4.4 lab, 316 qubes]

[collapsed: Import of qubesd and load of qubes.xml]

[collapsed: Unit tests]

Asked for in https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7837492022.

Written with AI assistance: Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests; GPT 6.3 Astra reviewed the plan and the shape of the tree and cut this text; nothing was checked by hand.
