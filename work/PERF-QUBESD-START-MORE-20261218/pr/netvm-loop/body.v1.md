At load, qubesd checks every qube that has a netvm for a netvm loop with `get_vms_connected_to()`. That collects every qube downstream of the qube and reads netvm on all qubes at each step, so the cost grows with the square of the number of qubes. With 316 qubes, 300 of them behind sys-firewall, one load reads a netvm default 187,270 times. Apart from the block extension's handler that #1047 changes, this is the largest cost of a qubesd start left after #1046.

This PR walks up the netvm chain of the proposed netvm instead and looks for the qube there, like the guivm loop checks do. The load check and the netvm and default_netvm setters all use this walk. The answer is the same, and the walk stops at a loop that doesn't pass through the qube, as the old search does. The messages and `get_vms_connected_to()` are unchanged. On R4.4 with 316 qubes, a qubesd restart answers the Admin API after 2.6 s instead of 2.9 s (medians).

<details><summary><strong>Testing and verification</strong></summary>

| | before | this PR |
|---|---|---|
| R4.4, qubesd restart until the Admin API answers, 316 qubes (50 per arm) | 2901 (2790-3293) | 2617 (2480-2804) |
| R4.4, import of qubesd and load of qubes.xml, 316 qubes (50 per arm) | 1136 (1084-1247) | 857 (817-975) |
| R4.4, same, 116 qubes | 456 (427-496) | 415 (395-498) |
| R4.4, same, 16 qubes | 322 (306-352) | 324 (307-364) |
| R4.3, import of qubesd and load of qubes.xml, 316 qubes (50 per arm) | 4600 (4516-4957) | 3885 (3815-4198) |
| R4.3, same, 116 qubes | 1394 (1371-1471) | 1305 (1282-1374) |
| R4.3, same, 16 qubes | 398 (383-832) | 399 (379-900) |

The table shows medians with min-max, in ms. I installed each package on lab systems running R4.4 and R4.3. With each one, qvm-ls (including every qube's netvm), admin.vm.List, the other Admin API methods I checked and the qubes.xml written on stop were identical to main's. `qvm-prefs sys-net netvm sys-firewall` is refused with "Loops in network are unsupported" on both, and one qube started, ran a command and shut down with no tracebacks. I didn't test a qubesd restart on bare metal, or the installed qubesd service starting from a qubes.xml that has a loop. The offline load below runs the same load check. Full logs: PROOF_URL

</details>

<details><summary>Call counts, one qubesd start with 316 qubes</summary>

- `get_vms_connected_to`: 306 calls (1.43 s under the profiler) before, 0 after
- `is_connected_to`: 306 calls (3 ms)
- sorts: 4,094 before, 3,177 after
- `connected_vms` loops: 916 before, 0 after

</details>

<details><summary>Loop at load</summary>

I loaded a copy of qubes.xml offline with the code of each arm. In that copy, sys-net has sys-firewall as its netvm and sys-firewall has sys-net. Both arms log:

    netvm loop detected on 'sys-firewall', breaking the connection

After the load, sys-firewall has no netvm and sys-net keeps sys-firewall.

</details>

<details><summary>Unit tests</summary>

The new tests in TC_00_NetVMMixin check three cases at load: the check breaks a loop, keeps a valid chain and leaves alone a qube whose chain ends in a loop elsewhere. The new TC_90_Qubes test checks that a default_netvm is refused when it loops through a qube that uses the default netvm. These tests pass on main and with the fix. test_149 checks that the setter and the load check don't iterate over app.domains. It fails on main's code, passes with the fix and fails again with the fix reverted. The unit suite has the same failures as on main. black and mypy give the same results as on main, and pylint scores 10.00.

</details>

Asked for in https://github.com/QubesOS/qubes-core-admin/pull/1046#issuecomment-7837353740.

Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests; GPT 6.3 Astra reviewed the plan and the shape of the tree and cut this text; nothing was checked by hand.
