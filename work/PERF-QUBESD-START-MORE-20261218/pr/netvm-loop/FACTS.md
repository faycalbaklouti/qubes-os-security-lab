# Facts for the PR body: QubesOS/qubes-core-admin, branch faycalbaklouti:netvm-loop-walk, base main (fb2b66d8)

Every fact below is from the final tree 2b2ce247b1ef0e3c5691dfdc0a17eefc654ff572 (head c1ae1db1), the proof page
(PROOF_URL) or ben-grande's words. V: visible text. T: the bold Testing and verification spoiler. F: the plain folds.

## Reader
Ben Grande asked on #1046 (18 Dec 10:14 UTC,
https://github.com/QubesOS/qubes-core-admin/pull/1046#issuecomment-7837353740): "Find other such cases that could speed
up qubesd start and add them to separate PRs. Even if the mehtod is not slow, also consider that it may be called
several times, as it was done for `__lt__` in this case." Marek merges and wrote the load check (0afee4b0, 2017).
Title: "Check for netvm loops by walking up the netvm chain [perf:low]".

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
- At load, qubesd checks every qube that has a netvm for a netvm loop: `self.netvm in
  self.app.domains.get_vms_connected_to(self)`. get_vms_connected_to() collects every qube downstream of the qube, and
  each step reads netvm on all qubes (connected_vms loops over app.domains, which also sorts them). So the cost grows
  with the square of the number of qubes.
- With 316 qubes, 300 of them behind sys-firewall, one qubesd start reads the netvm default 187,270 times. With 316
  qubes this check is the largest cost of a start left after #1046, apart from the block extension's handler that #1047
  changes.
- The netvm setter and the default_netvm setter use the same membership test at runtime.

## What the change does (V)
- A helper in qubes/vm/mix/net.py, is_connected_to(vm, netvm), walks up the netvm chain of vm with a set of the qubes
  it has seen, like the guivm loop checks do (GUI.displays_itself, 1f590d4d), and tells whether it reaches netvm. The
  load check, the netvm setter and the default_netvm setter use it. Same answer; the walk stops at a loop that doesn't
  pass through the qube, as the old search does. The messages, the repair at load (the netvm is set to none) and
  get_vms_connected_to() itself are unchanged.
- Gain for the visible text: with 316 qubes about 0.3 s of a 2.9 s restart; with 16 qubes nothing.

## Testing and verification spoiler (T)
- The table, medians in ms with min-max:
  | | before | this PR |
  |---|---|---|
  | R4.4, qubesd restart until the Admin API answers, 316 qubes | 2901 (2790-3293) | 2617 (2480-2804) |
  | R4.4, import of qubesd and load of qubes.xml, 316 qubes | 1136 (1084-1247) | 857 (817-975) |
  | R4.4, same, 116 qubes | 456 (427-496) | 415 (395-498) |
  | R4.4, same, 16 qubes | 322 (306-352) | 324 (307-364) |
  | R4.3, import of qubesd and load of qubes.xml, 316 qubes | 4600 (4516-4957) | 3885 (3815-4198) |
  | R4.3, same, 116 qubes | 1394 (1371-1471) | 1305 (1282-1374) |
  | R4.3, same, 16 qubes | 398 (383-832) | 399 (379-900) |
- "before" is main fb2b66d8 on R4.4 and release4.3 d092db8b on R4.3.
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
- Behaviour, lab, with each package installed: qvm-ls, admin.vm.List (with the netvm of every qube in qvm-ls), admin.vmclass.List,
  admin.deviceclass.List, admin.pool.ListDrivers, the list of 123 Admin API methods and qubes.xml as qubesd writes it
  on stop are identical to main's; `qvm-prefs sys-net netvm sys-firewall` is refused on both; one qube started, ran a
  command and shut down; no tracebacks in the qubesd journal.
  The refusal message is "Loops in network are unsupported" on both.
- Loop at load: a copy of qubes.xml in which sys-net has sys-firewall as its netvm, while sys-firewall has sys-net,
  loaded offline with the code of each arm: both log the same message and break the loop the same way (fold below).
- Unit tests: new tests in TC_00_NetVMMixin check that the load check breaks a loop, keeps a valid chain and leaves
  alone a qube whose chain ends in a loop elsewhere; in TC_90_Qubes, default_netvm can't be set to a qube that would
  loop through a qube using the default netvm, and another net qube is accepted. These pass on main and with the
  change. test_149_netvm_loop_checks_skip_other_qubes makes iteration over app.domains raise: it fails with the code
  of main, passes with the change and fails again with the change reverted. The whole unit suite in the CI container
  fails the same 139 tests on main and on the branch (main failed one more, a disk usage test that changed while three
  suites shared one disk). black, pylint (10.00/10) and mypy give the same results as on main.
- Not tested: a qubesd restart on bare metal, and the installed qubesd service starting from a qubes.xml with a loop
  (the offline load runs the same load check).
- Full logs and method: PROOF_URL

## Folds (F), in this order, each as `<details><summary>TITLE</summary>`, caption line, code block
1. TITLE "Restart, R4.4 lab, 316 qubes". Caption: "`summarize2.py` on the restart results; stock is main, nv is this
   branch:"
```text
| arm | restarts | median (min-max) ms | dom0 load before a run |
| stock | 50 | 2901 (2790-3293) | 0.52-0.81 |
| nv | 50 | 2617 (2480-2804) | 0.43-0.91 |
```
2. TITLE "Call counts, one qubesd start with 316 qubes". Caption: "cProfile of one start. main:" and the block
```text
qubes/app.py:791(vms) calls=4094 cumtime=3.293
qubes/app.py:885(get_vms_connected_to) calls=306 cumtime=1.428
qubes/vm/mix/net.py:258(connected_vms) calls=916 cumtime=1.039
```
   then one line "this branch, where get_vms_connected_to() and connected_vms() are not called at all:" and the block
```text
qubes/app.py:792(vms) calls=3177 cumtime=2.386
qubes/vm/mix/net.py:69(is_connected_to) calls=306 cumtime=0.003
```
3. TITLE "Loop at load". Caption: "Offline load of the copy of qubes.xml with the loop, with the code of main and of
   this branch:"
```text
== main fb2b66d8a11b8d11ded97decce978ce9b18c6f28
ERROR vm.DispVM.sys-firewall: netvm loop detected on 'sys-firewall', breaking the connection
sys-net netvm after load: sys-firewall
sys-firewall netvm after load: None
== nv c1ae1db1201564fd2c54444b36f5939a99c00013
ERROR vm.DispVM.sys-firewall: netvm loop detected on 'sys-firewall', breaking the connection
sys-net netvm after load: sys-firewall
sys-firewall netvm after load: None
```
4. TITLE "Unit tests". Caption: "`pytest
   qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_149_netvm_loop_checks_skip_other_qubes` in the CI container:"
```text
== arm main (non-test files of the fix: qubes/app.py qubes/vm/mix/net.py ): 1 failed in 0.35s
== arm fix (non-test files of the fix: qubes/app.py qubes/vm/mix/net.py ): 1 passed in 0.25s
== arm reverted (non-test files of the fix: qubes/app.py qubes/vm/mix/net.py ): 1 failed in 0.32s
```

## Trailer
- The line: "Asked for in https://github.com/QubesOS/qubes-core-admin/pull/1046#issuecomment-7837353740."
- The disclosure sentence, last, exactly: "Written with AI assistance: Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests; GPT 6.3 Astra reviewed the plan and the shape of the tree and cut this text; nothing was checked by hand."
