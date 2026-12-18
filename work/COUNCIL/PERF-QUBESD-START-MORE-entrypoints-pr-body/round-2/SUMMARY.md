# Council PERF-QUBESD-START-MORE-entrypoints-pr-body, round 2 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.holdfix.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 43 s |
| reader body.holdfix.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 25 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.holdfix.md

Cut text: `/srv/lanes/council/PERF-QUBESD-START-MORE-entrypoints-pr-body/round-2/cut-body.holdfix.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Each qubesd start reads the metadata of all installed packages 20 times." WITH "At startup, qubesd reads every installed package's metadata 20 times."
- REPLACE "Most come from building the Admin API method lists at import and from get_entry_point_one(), which reads again for each name it hasn't seen." WITH "Most reads come from building Admin API method lists at import and from get_entry_point_one() looking up each new name."
- REPLACE "Repeatedly parsing every package's entry points costs about 0.1 s per start regardless of qube count." WITH "Reparsing those entry points costs about 0.1 s per start regardless of qube count."
- REPLACE "qubesd now caches each entry point group per process, as get_entry_point_one() has cached names since b02b513c. All readers share the cache, and get_entry_point_one() filters by name. Startup takes 4 reads instead of 20." WITH "All readers now share a per-process cache of entry point groups, cutting startup reads from 20 to 4. get_entry_point_one() filters by name and has cached names since b02b513c."
- REPLACE "Extensions and Admin API methods already require it, and updating qubes-core-dom0 restarts qubesd." WITH "Extensions and Admin API methods already do. Updating qubes-core-dom0 restarts qubesd."
- REPLACE "because release4.3 doesn't have that cache yet" WITH "because that branch lacks the cache"
- REPLACE "For the import and load runs, a fresh process imports qubes.tools.qubesd and loads a copy of qubes.xml in offline mode, with the arm's code on PYTHONPATH. That is what qubesd does before it opens its sockets." WITH "Each fresh process imports qubes.tools.qubesd and loads a copy of qubes.xml offline with the arm's code on PYTHONPATH, matching startup before qubesd opens its sockets."
- REPLACE "The arms take turns and the order rotates." WITH "The arms run in rotating order."
- REPLACE "R4.4 used the same lab dom0, on copies of its qubes.xml with 16, 116 and 316 qubes." WITH "R4.4 used copies of the same lab dom0's qubes.xml at all three sizes."
- REPLACE "With each package installed in the lab, qvm-ls, admin.vm.List, admin.vmclass.List, admin.deviceclass.List and admin.pool.ListDrivers give the same output as on main. So do the list of 123 Admin API methods and the qubes.xml that qubesd writes on stop." WITH "Both packages matched main in the lab: qvm-ls, admin.vm.List, admin.vmclass.List, admin.deviceclass.List, admin.pool.ListDrivers, the list of 123 Admin API methods and qubes.xml written on stop."
- REPLACE "In the CI container, the whole unit suite fails the same 139 tests on main and on the branch. Main failed one more, a disk usage test that changed while three suites shared one disk." WITH "The full CI container suite had 139 failures in common. Only main also failed a disk usage test that changed while three suites shared one disk."

### Reader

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

## title.txt

Cut text: `/srv/lanes/council/PERF-QUBESD-START-MORE-entrypoints-pr-body/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is a small performance improvement to how Qubes reads Python entry points. It aims to avoid reading the same group repeatedly.

2. The title implies repeated reads. Who is affected and when: not stated.

3. It reads each entry point group once. The scope of “once” is not stated.

4. Not stated.

5. Once per process, per application instance, or per operation? I'd check whether the change preserves plugin discovery and loading order, and how much time it saves in practice.

6. None.

7. Yes. I'd look for before-and-after timings and confirmation that the same plugins still load. No testing section is visible in the supplied text.
