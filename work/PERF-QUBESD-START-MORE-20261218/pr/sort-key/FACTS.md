# Facts for the PR body: QubesOS/qubes-core-admin, branch faycalbaklouti:domains-sort-key, base main (fb2b66d8)

Every fact below is from the final tree cd15dcee21f5c88c4714e8beb0e838685f9c7f4d (head 94482949), the proof page
(PROOF_URL) or ben-grande's words. V: visible text. T: the bold Testing and verification spoiler. F: the plain folds.

## Reader
Ben Grande requested this PR on #855 (18 Dec 10:19 UTC,
https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7837492022), answering the sort key we proposed
there: "Yes, separate PRs." and "We could try to guarantee that whatever happens in admin.vm.list, it doesn't mess with
the ordering, so sorted() isn't needed, but a bit risky, unless there are tests that validate it for it to continue
working in the future." Marek merges. Title: "Sort qubes by a key instead of comparisons [perf:low]".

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
- Every loop over app.domains sorts all qubes, and each comparison calls __lt__ (QubesVM.__lt__, then
  BaseVM.__lt__), which reads both qube names again.
- One qubesd start with 316 qubes sorts the collection 4,094 times, with 2.4 million __lt__ calls. Most of these sorts
  come from lookups by name, which #1046 removes; the rest come from loops over all qubes (for example the netvm loop
  check and the block extension at load). admin.vm.List sorts twice: in vms(), then with sorted().

## What the change does (V)
- The order, dom0 first and then the other qubes by name, is written once: a sort_key property, (1, name) on BaseVM
  and (0, name) on AdminVM. vms() sorts with that key, which reads each name once; BaseVM.__lt__ compares the keys; the
  __lt__ methods of QubesVM and AdminVM go.
- admin.vm.List keeps the order of the filtered collection instead of sorting again, because the policy filters only
  drop qubes. Tests pin that order, as ben asked: the collection test adds qubes out of name order, and the
  admin.vm.List test creates qubes out of order, filters out a qube between the listed ones and lists a qube named
  before dom0.
- Behaviour change, one or two sentences: a RemoteVM named before "dom0" compared as both smaller and larger than
  dom0 (RemoteVM used BaseVM.__lt__, which compares names only), so where it was listed depended on the order the qubes
  were added in. It now comes after dom0, like every other qube.
- Gain for the visible text: with 316 qubes about 0.4 s of a 2.9 s restart on main, and 0.1 s once #1046 is merged.

## Testing and verification spoiler (T)
- The table, medians in ms with min-max:
  | | before | this PR |
  |---|---|---|
  | R4.4, qubesd restart until the Admin API answers, 316 qubes | 2901 (2790-3293) | 2508 (2344-2772) |
  | R4.4, same, both arms with #1046 | 2414 (2322-2549) | 2295 (2182-2391) |
  | R4.4, import of qubesd and load of qubes.xml, 316 qubes | 1136 (1084-1247) | 831 (803-926) |
  | R4.4, same, 116 qubes | 456 (427-496) | 411 (393-471) |
  | R4.4, same, 16 qubes | 322 (306-352) | 324 (310-357) |
  | R4.4, same, 316 qubes, both arms with #1046 | 749 (725-801) | 678 (652-733) |
  | R4.3, import of qubesd and load of qubes.xml, 316 qubes | 4600 (4516-4957) | 3767 (3712-4014) |
  | R4.3, same, 116 qubes | 1394 (1371-1471) | 1289 (1277-1378) |
  | R4.3, same, 16 qubes | 398 (383-832) | 400 (382-756) |
- "before" is main fb2b66d8 on R4.4 and release4.3 d092db8b on R4.3. The rows with #1046 have #1046 (head f191e17f)
  in both arms, to show what remains once it is merged.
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
  qubes.xml with clones of one AppVM behind one firewall qube. The R4.3 arm is release4.3 d092db8b with the three commits cherry-picked, which apply cleanly.
- Runs: 50 per arm in every row of the table.
  Exception for the runs line: plain release4.3 with 316 qubes has 49 runs, because one run printed no result while
  another test lane replaced packages on that machine.
- Behaviour, lab, with each package installed: qvm-ls, admin.vm.List (content and order), admin.vmclass.List,
  admin.deviceclass.List, admin.pool.ListDrivers, the list of 123 Admin API methods and qubes.xml as qubesd writes it
  on stop are identical to main's; `qvm-prefs sys-net netvm sys-firewall` is refused on both; one qube started, ran a
  command and shut down; no tracebacks in the qubesd journal.
- The package of the restart runs was built before one unused import was removed from the change; a package of the
  final head passed the same checks afterwards, with 10 restarts at 2478 ms (2460-2538). The lab has no remote qubes,
  so the unit tests cover that case.
- Unit tests: test_120_remotevm_sorted_after_dom0 fails with the code of main, passes with the change and fails again
  with the change reverted. The whole unit suite in the CI container fails the same 139 tests on main and on the branch
  (main failed one more, a disk usage test that changed while three suites shared one disk). black, pylint (10.00/10)
  and mypy give the same results as on main.
- Not tested: a qubesd restart on bare metal, and a system with remote qubes outside the unit tests.
- Full logs and method: PROOF_URL

## Folds (F), in this order, each as `<details><summary>TITLE</summary>`, caption line, code block
1. TITLE "Restart, R4.4 lab, 316 qubes". Caption: "`summarize2.py` on the restart results; stock is main, sk this
   branch, pr1046 and pr1046sk the same with #1046, sk2 a package of the final head:"
```text
| arm | restarts | median (min-max) ms | dom0 load before a run |
| stock | 50 | 2901 (2790-3293) | 0.52-0.81 |
| sk | 50 | 2508 (2344-2772) | 0.39-1.00 |
| pr1046 | 50 | 2414 (2322-2549) | 0.32-0.91 |
| pr1046sk | 50 | 2295 (2182-2391) | 0.29-1.05 |
| sk2 | 10 | 2478 (2460-2538) | 0.36-0.55 |
```
2. TITLE "Call counts, one qubesd start with 316 qubes". Caption: "cProfile of one start; `qubes/__init__.py:358` is
   `qubes.property.__lt__`. main:" and the block
```text
qubes/app.py:791(vms) calls=4094 cumtime=3.293
qubes/vm/__init__.py:316(__lt__) calls=1185664 cumtime=2.241
qubes/vm/qubesvm.py:1326(__lt__) calls=1189755 cumtime=3.107
qubes/__init__.py:358(__lt__) calls=1761 cumtime=0.001
```
   then one line "this branch:" and the block
```text
qubes/app.py:791(vms) calls=4094 cumtime=1.372
qubes/vm/__init__.py:316(sort_key) calls=1189440 cumtime=0.938
qubes/vm/adminvm.py:149(sort_key) calls=4092 cumtime=0.011
qubes/__init__.py:358(__lt__) calls=1761 cumtime=0.001
```
3. TITLE "Unit tests". Caption: "`pytest qubes/tests/app.py::TC_90_Qubes::test_120_remotevm_sorted_after_dom0
   qubes/tests/api_admin.py::TC_00_VMs::test_003_vm_list_remotevm` in the CI container:"
```text
== arm main (non-test files of the fix: qubes/api/admin.py qubes/app.py qubes/vm/__init__.py qubes/vm/adminvm.py qubes/vm/qubesvm.py ): 1 failed, 1 passed in 0.47s
== arm fix (non-test files of the fix: qubes/api/admin.py qubes/app.py qubes/vm/__init__.py qubes/vm/adminvm.py qubes/vm/qubesvm.py ): 2 passed in 0.33s
== arm reverted (non-test files of the fix: qubes/api/admin.py qubes/app.py qubes/vm/__init__.py qubes/vm/adminvm.py qubes/vm/qubesvm.py ): 1 failed, 1 passed in 0.42s
```
   then one line "A rerun of the main arm names the failing test:" and the block
```text
FAILED qubes/tests/app.py::TC_90_Qubes::test_120_remotevm_sorted_after_dom0
1 failed, 1 passed in 0.50s
```

## Trailer
- The line: "Asked for in https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7837492022."
- The disclosure sentence, last, exactly: "Written with AI assistance: Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests; GPT 6.3 Astra reviewed the plan and the shape of the tree and cut this text; nothing was checked by hand."
