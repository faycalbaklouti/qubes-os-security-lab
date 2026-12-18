On every loop over app.domains, qubesd sorts all qubes, and each comparison reads both qube names again through `__lt__`. With 316 qubes, one qubesd start sorts the collection 4,094 times, which comes to 2.4 million `__lt__` calls. Most of these sorts come from lookups by name, which #1046 removes. The rest come from loops over all qubes, such as the netvm loop check and the block extension at load. admin.vm.List also sorts twice, once in vms() and again with sorted().

This PR defines the order in one place, a `sort_key` property: dom0 first, then the other qubes by name. vms() sorts with that key, so it reads each name only once, and `__lt__` compares the keys. admin.vm.List keeps the collection's order instead of sorting again.

As you asked on #855, tests now pin that order. They cover the collection with qubes added out of name order. They also cover admin.vm.List through a policy filter, with an excluded qube between the listed ones and a qube named before dom0.

One behaviour changes. A remote qube named before dom0 used to compare as both smaller and larger than dom0, so its place in the list depended on the order the qubes were added in. It now comes after dom0, like every other qube.

<details><summary><strong>Testing and verification</strong></summary>

| ms, median (min-max) | before | this PR |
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

The 316-qube rows are 50 runs per arm. "before" is main (fb2b66d8) on R4.4 and release4.3 (d092db8b) on R4.3, where the commits apply cleanly. The rows with #1046 have it (f191e17f) in both arms, to show what remains once it is merged. I installed each package in the lab and compared it with main's: qvm-ls, admin.vm.List order and content, the class and driver lists, the Admin API methods and qubes.xml as written on stop were all identical. A netvm loop was still refused, a qube started, ran a command and shut down, and there were no tracebacks. I didn't test a qubesd restart on bare metal, or remote qubes outside the unit tests. Full logs and method are at PROOF_URL.

</details>

<details><summary>Call counts, one qubesd start with 316 qubes (cProfile)</summary>

- `__lt__`: 2,375,419 -> 1,761 calls. The remaining calls are for qubes.property objects, not qubes.
- `sort_key`: 1,193,532 calls, one per qube per sort.
- Time in vms() under the profiler: 3.29 s -> 1.37 s.
- Number of sorts: 4,094 in both.

</details>

<details><summary>Unit tests and package</summary>

- `test_120_remotevm_sorted_after_dom0` fails on main's code, passes with the fix, and fails again with the fix reverted.
- The unit suite fails the same tests as main. black is clean, pylint gives 10.00, and mypy matches main.
- I built the RPM for the restart A/B before removing one unused import. Afterwards an RPM of the final head passed the same functional checks: 10 restarts at 2478 ms (2461-2538), identical outputs, no tracebacks.

</details>

Asked for in https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7837492022.

Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests; GPT 6.3 Astra reviewed the plan and the shape of the tree and cut this text; nothing was checked by hand.
