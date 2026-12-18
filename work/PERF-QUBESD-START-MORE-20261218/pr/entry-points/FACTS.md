# Facts for the PR body: QubesOS/qubes-core-admin, branch faycalbaklouti:entry-points-once, base main (fb2b66d8)

Every fact below is from the final tree af23c83d4b5c61fe638c9f0e7eff7ca4a85f438c (head af882cdb), the proof page
(PROOF_URL) or ben-grande's words. V: visible text. T: the bold Testing and verification spoiler. F: the plain folds.

## Reader
Ben Grande requested this PR on #855 (18 Dec 10:19 UTC,
https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7837492022): "If it saves 0,1s, that is good" and
"Yes, separate PRs." He wrote the existing entry point cache (b02b513c). Marek merges. Title: "Read each entry point
group once [perf:low]".

## How to write it
- Order: the visible what and why (two or three short paragraphs, V facts only); then the bold spoiler
  `<details><summary><strong>Testing and verification</strong></summary>` with the table and the T facts; then the
  plain folds given under F, pasted as given (their code blocks are verbatim log lines: don't change, reorder or round
  them); then the "Asked for in" line; then the disclosure sentence, exactly as given, as the last line.
- The visible text may state the gain in one clause. Everything about how it was measured goes in the spoiler.
- Refer to the request as "requested on #855" or "asked for on #1046"; don't address anyone as "you".
- Use only the numbers given here; no arrows (use "before" and "after", or "instead of"); ASCII only.
- Readers know qubesd well: no Qubes basics, no restating the diff line by line.

## What is slow on main (V)
- Each qubesd start reads the metadata of all installed packages (importlib.metadata.entry_points()) 20 times: 10
  times for the lists of Admin API methods built when qubes.api.admin is imported (admin.vm.Create.*,
  admin.vm.CreateInPool.* and eight admin.vm.device.* methods), once for the AdminExtension handler list, once for the
  extensions, and 8 times in get_entry_point_one(), once for each class, pool driver or device bus name it hasn't seen.
- Each read parses the entry points of every installed package again. Together that is about 0.1 s per start,
  whatever the number of qubes.

## What the change does (V)
- qubes.utils.get_entry_points(group) reads a group once per process and keeps it (functools.cache, as
  get_entry_point_one() keeps the names it found since b02b513c). get_entry_point_one() filters that group by name, and
  every other reader uses it: the Admin API method lists, the AdminExtension, get_extensions(), admin.vmclass.List,
  admin.deviceclass.List and qubes.storage.pool_drivers(). A start reads 4 times instead of 20, once per group
  (qubes.ext, qubes.vm, qubes.devices, qubes.storage).
- Behaviour change, one sentence: a package that adds an entry point (a VM class, device class or pool driver) is seen
  after a qubesd restart. Its qubesd extension and its Admin API methods already need that restart, and updating
  qubes-core-dom0 restarts qubesd.
- Gain for the visible text: about 0.1 s per start at every size, on R4.3 and R4.4.

## Testing and verification spoiler (T)
- The table, medians in ms with min-max:
  | | before | this PR |
  |---|---|---|
  | R4.4, qubesd restart until the Admin API answers, 316 qubes | 2901 (2790-3293) | 2874 (2665-3557) |
  | R4.4, import of qubesd and load of qubes.xml, 316 qubes | 1136 (1084-1247) | 1028 (980-1089) |
  | R4.4, same, 116 qubes | 456 (427-496) | 355 (331-382) |
  | R4.4, same, 16 qubes | 322 (306-352) | 226 (214-256) |
  | R4.3, import of qubesd and load of qubes.xml, 316 qubes | 2405 (2372-2620) | 2311 (2276-2791) |
  | R4.3, same, 116 qubes | 612 (601-761) | 516 (509-824) |
  | R4.3, same, 16 qubes | 308 (293-653) | 214 (195-706) |
- "before" is main fb2b66d8 on R4.4. On R4.3 it is release4.3 d092db8b with b02b513c cherry-picked, because
  release4.3 doesn't have that cache yet.
- One sentence: the restart difference is within the noise of the nested lab (the medians of the five rounds differ by
  -42 to +121 ms); the import and load runs measure the same start without libvirt and systemd and show about 0.1 s.
- Method, R4.4 (one or two sentences): Qubes OS 4.4 (devel weekly ISO of 6 Dec, updated from current-testing)
  nested in QEMU/KVM, 8 vCPUs and 16 GiB, KSM off on the host and in dom0; qubes-core-dom0 built from main and from
  this branch with the repository's spec and installed with rpm; 316 qubes (300 halted AppVMs behind sys-firewall and
  the 16 qubes of the image, 4 of them running). A restart is `systemctl restart qubesd`, then `qvm-ls --raw-list`
  until it succeeds; 5 rounds, in each round every arm gets 1 untimed and 10 timed restarts, the order of the arms
  rotated; the dom0 load before each run was between 0.4 and 1.0.
- Method, import and load (one or two sentences): a fresh process imports qubes.tools.qubesd and loads a copy of
  qubes.xml in offline mode with the arm's code on PYTHONPATH, which is what qubesd does before it opens its sockets;
  the arms take turns and the order rotates. R4.4 in the same lab dom0, on copies of its qubes.xml with 16, 116 and 316
  qubes. R4.3 on bare metal: Qubes OS 4.3.2 with Xen 4.19.6, an AMD Ryzen 7 9700X, KSM off in dom0, copies of its
  qubes.xml with clones of one AppVM behind one firewall qube. The R4.3 arms are release4.3 d092db8b with b02b513c cherry-picked, and the same with this change on top.
- Runs: 50 per arm in every row of the table.
- Behaviour, lab, with each package installed: qvm-ls, admin.vm.List, admin.vmclass.List,
  admin.deviceclass.List, admin.pool.ListDrivers, the list of 123 Admin API methods and qubes.xml as qubesd writes it
  on stop are identical to main's; `qvm-prefs sys-net netvm sys-firewall` is refused on both; one qube started, ran a
  command and shut down; no tracebacks in the qubesd journal.
- Unit tests: the new test test_002_entry_points_read_once fails on main with only the test commit applied, passes
  with the change and fails again with the change reverted. The whole unit suite in the CI container fails the same 139
  tests on main and on the branch (main failed one more, a disk usage test that changed while three suites shared one
  disk). black, pylint (10.00/10) and mypy give the same results as on main.
- Not tested: a qubesd restart on bare metal, and a package that adds an entry point installed while qubesd runs.
- Full logs and method: PROOF_URL

## Folds (F), in this order, each as `<details><summary>TITLE</summary>`, caption line, code block
1. TITLE "Restart, R4.4 lab, 316 qubes". Caption: "`summarize2.py` on the restart results; stock is main, ep is this
   branch:"
```text
| arm | restarts | median (min-max) ms | dom0 load before a run |
| stock | 50 | 2901 (2790-3293) | 0.52-0.81 |
| ep | 50 | 2874 (2665-3557) | 0.49-0.81 |
```
2. TITLE "Import of qubesd and load of qubes.xml". Caption: "`summarize2.py` on the runs; the import of
   qubes.api.admin and the load both read less:". Then one line "R4.4 lab, main and this branch:" and the block
```text
| qubes | arm | runs | import + load ms | import ms | load ms | entry point reads | sorts | get_vms_connected_to |
| 316 | main | 50 | 1136 (1084-1247) | 171 | 957 | 20 | 3772 | 306 |
| 316 | ep | 50 | 1028 (980-1089) | 123 | 904 | 4 | 3772 | 306 |
| 16 | main | 50 | 322 (306-352) | 170 | 151 | 20 | 172 | 6 |
| 16 | ep | 50 | 226 (214-256) | 123 | 101 | 4 | 172 | 6 |
```
   then one line "R4.3 bare metal, release4.3 with b02b513c, and with this change:" and the block
```text
| qubes | arm | runs | import + load ms | import ms | load ms | entry point reads | sorts | get_vms_connected_to |
| 316 | cache43 | 50 | 2405 (2372-2620) | 174 | 2231 | 18 | 4102 | 313 |
| 316 | ep43 | 50 | 2311 (2276-2791) | 119 | 2185 | 4 | 4102 | 313 |
```
3. TITLE "Unit tests". Caption: "`pytest qubes/tests/init.py::TC_41_Utils_EntryPoint` in the CI container:"
```text
== arm main + test commit only (8c9c72d8):
E           AssertionError: Expected 'entry_points' to be called once. Called 2 times.
1 failed, 2 passed in 0.37s
== arm fix (af882cdb):
3 passed in 0.20s
== arm reverted (fix commit reverted):
E           AssertionError: Expected 'entry_points' to be called once. Called 2 times.
1 failed, 2 passed in 0.34s
```

## Trailer
- The line: "Asked for in https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7837492022."
- The disclosure sentence, last, exactly: "Written with AI assistance: Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests; GPT 6.3 Astra reviewed the plan and the shape of the tree and cut this text; nothing was checked by hand."
