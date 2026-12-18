The sort key for vms() and admin.vm.List was requested on #855. On main, every loop over app.domains sorts all qubes, and each comparison goes through `__lt__`, which reads both qube names again. With 316 qubes, one qubesd start sorts the collection 4,094 times and calls `__lt__` 2.4 million times. Most of these sorts come from lookups by name, which #1046 removes. The rest come from loops over all qubes, such as the netvm loop check and the block extension at load.

This change sorts with a key computed once per qube. The order is now defined only in that key: dom0 first, then the other qubes by name. admin.vm.List sorted twice, and it now keeps the order of the filtered collection because the policy filters only drop qubes. Tests pin that order. They add qubes out of name order, filter out a qube between listed ones, and list a qube named before dom0. With 316 qubes this saves about 0.4 s of a 2.9 s restart on main, and 0.1 s once #1046 is merged.

There is one behaviour change. A RemoteVM named before dom0 compared as both smaller and larger than dom0, so its place in the list depended on the order the qubes were added in. It now comes after dom0, like every other qube.

<details><summary><strong>Testing and verification</strong></summary>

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

The table gives medians in ms, with min-max in brackets, from 50 runs per arm in every row. The one exception is plain release4.3 with 316 qubes, which has 49 runs. One run printed no result while another test lane replaced packages on that machine.

"before" is main fb2b66d8 on R4.4 and release4.3 d092db8b on R4.3. On R4.3, this PR's three commits cherry-pick cleanly. The rows with #1046 have #1046 (head f191e17f) in both arms, to show what remains once it is merged.

I ran the restarts on Qubes OS 4.4 (devel weekly ISO of 6 Dec, updated from current-testing). It was nested in QEMU/KVM with 8 vCPUs and 16 GiB, and KSM was off on the host and in dom0. I built qubes-core-dom0 from each branch with the repository's spec and installed it with rpm. The 316 qubes are 300 halted AppVMs behind sys-firewall plus the 16 qubes of the image, 4 of them running. A restart is `systemctl restart qubesd`, then `qvm-ls --raw-list` until it succeeds. In each of 5 rounds, every arm got 1 untimed and 10 timed restarts, and the order of the arms rotated.

For import and load, a fresh process imports qubes.tools.qubesd and loads a copy of qubes.xml in offline mode, with the arm's code on PYTHONPATH. That is what qubesd does before it opens its sockets. The arms take turns and the order rotates. On R4.4, this ran in the same lab dom0, on copies of its qubes.xml with 16, 116 and 316 qubes. On R4.3, it ran on bare metal: Qubes OS 4.3.2, Xen 4.19.6, an AMD Ryzen 7 9700X and KSM off in dom0. The R4.3 copies of qubes.xml use clones of one AppVM behind one firewall qube.

In the lab, I installed each package and compared it with main. These outputs were identical to main's:

- qvm-ls
- admin.vm.List, both content and order
- admin.vmclass.List
- admin.deviceclass.List
- admin.pool.ListDrivers
- the list of 123 Admin API methods
- qubes.xml as qubesd writes it on stop

`qvm-prefs sys-net netvm sys-firewall` is refused on both. One qube started, ran a command and shut down. The qubesd journal has no tracebacks. The restart package was built before one unused import was removed. A package of the final head later passed the same checks, with 10 restarts at 2478 ms (2460-2538).

test_120_remotevm_sorted_after_dom0 fails on main, passes with the change, and fails again with the change reverted. In the CI container, the whole unit suite fails the same 139 tests on main and on the branch. Main failed one more, a disk usage test that changed while three suites shared one disk. black, pylint (10.00/10) and mypy give the same results as on main.

I didn't test a qubesd restart on bare metal. I also didn't test a system with remote qubes outside the unit tests, because the lab has none.

Full logs and method: PROOF_URL

</details>

<details><summary>Restart, R4.4 lab, 316 qubes</summary>

`summarize2.py` on the restart results; stock is main, sk this branch, pr1046 and pr1046sk the same with #1046, sk2 a package of the final head:

```text
| arm | restarts | median (min-max) ms | dom0 load before a run |
| stock | 50 | 2901 (2790-3293) | 0.52-0.81 |
| sk | 50 | 2508 (2344-2772) | 0.39-1.00 |
| pr1046 | 50 | 2414 (2322-2549) | 0.32-0.91 |
| pr1046sk | 50 | 2295 (2182-2391) | 0.29-1.05 |
| sk2 | 10 | 2478 (2460-2538) | 0.36-0.55 |
```

</details>

<details><summary>Call counts, one qubesd start with 316 qubes</summary>

cProfile of one start; `qubes/__init__.py:358` is `qubes.property.__lt__`. main:

```text
qubes/app.py:791(vms) calls=4094 cumtime=3.293
qubes/vm/__init__.py:316(__lt__) calls=1185664 cumtime=2.241
qubes/vm/qubesvm.py:1326(__lt__) calls=1189755 cumtime=3.107
qubes/__init__.py:358(__lt__) calls=1761 cumtime=0.001
```

this branch:

```text
qubes/app.py:791(vms) calls=4094 cumtime=1.372
qubes/vm/__init__.py:316(sort_key) calls=1189440 cumtime=0.938
qubes/vm/adminvm.py:149(sort_key) calls=4092 cumtime=0.011
qubes/__init__.py:358(__lt__) calls=1761 cumtime=0.001
```

</details>

<details><summary>Unit tests</summary>

`pytest qubes/tests/app.py::TC_90_Qubes::test_120_remotevm_sorted_after_dom0 qubes/tests/api_admin.py::TC_00_VMs::test_003_vm_list_remotevm` in the CI container:

```text
== arm main (non-test files of the fix: qubes/api/admin.py qubes/app.py qubes/vm/__init__.py qubes/vm/adminvm.py qubes/vm/qubesvm.py ): 1 failed, 1 passed in 0.47s
== arm fix (non-test files of the fix: qubes/api/admin.py qubes/app.py qubes/vm/__init__.py qubes/vm/adminvm.py qubes/vm/qubesvm.py ): 2 passed in 0.33s
== arm reverted (non-test files of the fix: qubes/api/admin.py qubes/app.py qubes/vm/__init__.py qubes/vm/adminvm.py qubes/vm/qubesvm.py ): 1 failed, 1 passed in 0.42s
```

A rerun of the main arm names the failing test:

```text
FAILED qubes/tests/app.py::TC_90_Qubes::test_120_remotevm_sorted_after_dom0
1 failed, 1 passed in 0.50s
```

</details>

Asked for in https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7837492022.

Written with AI assistance: Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests; GPT 6.3 Astra reviewed the plan and the shape of the tree and cut this text; nothing was checked by hand.
