# Council PERF-QUBESD-START-MORE-entrypoints-pr-body, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.pre-council.md: openai/gpt-6.3-astra | 16 cuts applied, 0 not found | - | - | 45 s |
| reader body.pre-council.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 39 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.pre-council.md

Cut text: `/srv/lanes/council/PERF-QUBESD-START-MORE-entrypoints-pr-body/round-1/cut-body.pre-council.md` (16 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Each qubesd start reads the metadata of all installed packages 20 times." WITH "At startup, qubesd reads all installed packages' metadata 20 times."
- REPLACE "Ten reads build the Admin API method lists when qubes.api.admin is imported (admin.vm.Create.*, admin.vm.CreateInPool.* and eight admin.vm.device.* methods)." WITH "Importing qubes.api.admin takes ten reads to build the Admin API method lists."
- REPLACE "The other eight come from get_entry_point_one(), once for each class, pool driver or device bus name it hasn't seen yet." WITH "get_entry_point_one() accounts for eight more, one per new class, pool driver or device bus name."
- REPLACE "Each read parses the entry points of every installed package again, which adds up to about 0.1 s per start, whatever the number of qubes." WITH "Repeatedly parsing every package's entry points costs about 0.1 s per start regardless of qube count."
- REPLACE "This change reads each entry point group once per process and keeps it, the same way get_entry_point_one() has kept the names it found since b02b513c." WITH "Cache each entry point group per process, as get_entry_point_one() has cached names since b02b513c."
- REPLACE "get_entry_point_one() now filters that cached group by name, and every other reader uses it too. A start reads 4 times instead of 20, once per group." WITH "All readers share the cache, and get_entry_point_one() filters by name. Startup takes 4 reads instead of 20."
- REPLACE "One behaviour changes: a package that adds a VM class, device class or pool driver is only seen after a qubesd restart." WITH "New VM classes, device classes and pool drivers now require a qubesd restart."
- REPLACE "Its qubesd extension and its Admin API methods already need that restart, and updating qubes-core-dom0 restarts qubesd." WITH "Extensions and Admin API methods already require it, and updating qubes-core-dom0 restarts qubesd."
- REPLACE "Every row has 50 runs per arm." WITH "50 runs per arm in each row."
- REPLACE "The restart difference is within the noise of the nested lab: the medians of the five rounds differ by -42 to +121 ms." WITH "The restart difference is within lab noise: round medians differ by -42 to +121 ms."
- REPLACE "The import and load runs measure the same start without libvirt and systemd, and they show the 0.1 s." WITH "Without libvirt and systemd, import and load show the 0.1 s saving."
- REPLACE "I ran 5 rounds, and in each round every arm got 1 untimed and 10 timed restarts, with the order of the arms rotated." WITH "Each of 5 rounds rotated the arms, with 1 untimed and 10 timed restarts per arm."
- REPLACE "The dom0 load before each run was between 0.4 and 1.0." WITH "Before each run, dom0 load was 0.4 to 1.0."
- DELETE "I installed each package in the lab and checked normal use."
- REPLACE "The new test test_002_entry_points_read_once fails on main with only the test commit applied. It passes with the change and fails again with the change reverted." WITH "test_002_entry_points_read_once fails on main with only the test commit, passes with the fix and fails again on revert."
- REPLACE "I didn't test a qubesd restart on bare metal, or installing a package that adds an entry point while qubesd runs." WITH "Untested: restarting qubesd on bare metal and installing a package with a new entry point while qubesd runs."

### Reader

1. qubesd spends about 0.1 seconds per start rediscovering Python entry points. The change shares a cache across callers, reducing metadata scans from 20 to four. Newly installed VM classes, device classes and pool drivers will require a daemon restart.

2. Everyone starting qubesd pays for repeated metadata scans, regardless of how many qubes they have.

3. It caches each entry point group for the lifetime of the process. Callers share the results, and `get_entry_point_one()` selects entries by name.

4. Several callers need the same groups. Caching individual names still requires a full scan for each previously unseen name. The restart requirement already applies to extensions and Admin API methods.

5. I'd check whether installing or updating a third-party driver leaves it unavailable until a manual restart, and whether any supported workflow relies on immediate discovery. I'd also check that duplicate and missing names behave as before, and that the measured startup improvement holds on real hardware.

6. I skimmed the breakdown of the 20 reads and the disclosure:

   > Importing qubes.api.admin takes ten reads to build the Admin API method lists.

   > One builds the AdminExtension handler list and one loads the extensions.

   > get_entry_point_one() accounts for eight more, one per new class, pool driver or device bus name.

   > Written with AI assistance: Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests; GPT 6.3 Astra reviewed the plan and the shape of the tree and cut this text; nothing was checked by hand.

7. Yes. The scan count explains the mechanism, but I'd want to see how much faster the whole daemon starts, how much the timings vary, and whether the tests cover the new restart requirement.
