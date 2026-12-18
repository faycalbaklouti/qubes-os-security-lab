# qubes-core-admin#1042: a failed firewall update no longer stops a default_netvm change

[QubesOS/qubes-core-admin#1042](https://github.com/QubesOS/qubes-core-admin/pull/1042) makes qubesd replace a qube's firewall rules in its old net qube with drop-all rules when the qube shuts down or changes its net qube. This page covers the revision of 18 Dec 2026. ben-grande pointed out on [#1044](https://github.com/QubesOS/qubes-core-admin/pull/1044#issuecomment-7821201640) that an error in a `property-set:netvm` handler stops a default_netvm change for the qubes that come after it. #1042 writes its drop-all rules in that handler, so this revision logs that write's errors instead of raising them. The packet test of the previous version is on [its own page](previous-version-20261217/README.md), in this folder.

## What changed since the previous version

| Change | Why |
|---|---|
| `block_in_netvm()` also catches `libvirt.libvirtError` and logs it with the qube's logger | Checking whether another qube with the same address runs can raise it, and the error would stop the default_netvm change |
| The snapshot in `property-pre-set:netvm` skips a netvm loop that loading qubes.xml breaks | Reading the IPv6 address through the loop hangs qubesd while it loads |
| `_address()` counts an address qubesd can't compute as none | A disposable with dispid 0 has no IPv4 address, so reading it raised `ValueError` |

The commits are in `patch/`: the fix a864a366 and its tests 9bcf46d5, on main fb2b66d8 (tree cf760e76).

## Result on bare-metal Qubes OS 4.3.2

Three packages ran in turn: the stock qubes-core-dom0 4.3.53-1, the previous version of this PR and this version. The two test builds are the v4.3.53 tag plus the fix commit: 4.3.53-2.setb with c99659fd, and 4.3.53-2.r1044g with a864a366. The stock package came back at the end. The test qubes have role names on this page.

| Step | Stock 4.3.53 | Previous version | This version |
|---|---|---|---|
| N1: default_netvm changes from the old to the new net qube while qube1 and qube2 run | The old net qube keeps both qubes' accept rules, and nftables applies them | The old net qube holds only the drop policy for both, and nftables applies it | The same as the previous version |
| N2: the same, with qube1 paused during the change and resumed after it | The accept rules stay | The drop policy is in place right after the change and stays after the resume | The same as the previous version |
| F1v: libvirt fails for the other qube that has qube1's manually set address | The change completes, and the old net qube gets no drop rules | The change returns an error at qube1, qube2 isn't handled, and qubes.xml keeps the old default | qubesd logs a warning on qube1, blocks the address of qube2 and saves the change |
| L1: qubesd starts with a netvm loop of two running net qubes in qubes.xml | qubesd starts in 0.6 s and breaks the loop | not run (see below) | qubesd starts in 0.7 s and breaks the loop |
| F1: libvirt stopped during the change, after a failed kill of the sharing qube | The change fails in qubesd's own check of the first qube, before this PR's code | The same | The same |

After N1 and N2, both qubes reached the new net qube with every package (ping).

The decisive lines of N1, from `live/run.log` with role names:

```text
stock 4.3.53:  old net qube, QubesDB for qube1 (10.137.0.13): 0000 = action=accept;policy = drop;
               old net qube, nft for qube1 (10.137.0.13): accept reject with icmp admin-prohibited
this version:  old net qube, QubesDB for qube1 (10.137.0.13): policy = drop;
               old net qube, nft for qube1 (10.137.0.13): reject with icmp admin-prohibited
```

The decisive lines of F1v, with role names. The error comes from checking the qube with the address of qube1:

```text
previous version:  exit code 1
  ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.property.Set' dest=b'dom0' arg=b'default_netvm' len(untrusted_payload)=13
    File "/usr/lib/python3.13/site-packages/qubes/vm/mix/net.py", line 543, in reload_firewall_for_vm
    File "/usr/lib/python3.13/site-packages/qubes/vm/qubesvm.py", line 2526, in is_running
  libvirt.libvirtError: Domain not found: no domain with matching uuid '76912793-9fde-47d9-b28d-34645247ceb1' (sharer)
  default_netvm in qubesd: [new net qube]; in qubes.xml: [old net qube]
  old net qube, QubesDB for qube2 (10.137.0.15): base=[Failed to read /qubes-firewall/10.137.0.15]
this version:  exit code 0
  WARNING: vm.qube1: Cannot block traffic in netvm: Domain not found: no domain with matching uuid '76912793-9fde-47d9-b28d-34645247ceb1' (sharer)
  default_netvm in qubesd: [new net qube]; in qubes.xml: [new net qube]
  old net qube, QubesDB for qube2 (10.137.0.15): base=[] policy = drop;
  old net qube, nft for qube2 (10.137.0.15): reject with icmp admin-prohibited
```

## The packet test of the previous version

On 17 Dec the previous version of this change (fix c99659fd) ran a packet test on the same host. With the stock package, the cases F2-2 to F2-5 let 247 to 415 packets to blocked addresses leave the net qube each, in both stock runs. With the fix none did, IPv6 included. The changes since then (the libvirt catch, the loop skip and `_address()`) don't touch the path those cases take. The table, the decisive lines and the logs are in [`previous-version-20261217/`](previous-version-20261217/README.md).

## Why F1v, and not only stopping libvirt

qubes-core-dom0 4.3.53 doesn't cache whether a qube runs, so every check asks libvirt. Main caches it since commit bec21370 ("Cache libvirt domain state"). With libvirt stopped, qubesd fails when it checks the first qube, before this PR's code runs, on every package. That is step F1, in `live/run.log`. F1v makes libvirt fail for one qube only. The qube with the address of qube1 loses its libvirt domain outside qubesd: `virsh undefine`, then `virsh destroy`. 4.3.53 still reports that qube as Halted, but checking whether it runs raises `libvirtError`, while libvirt answers for every other qube. On main, the same error comes from a qube whose kill failed while libvirt is down. The unit test test_213 covers that case.

## L1 and the previous version

The previous version read the IPv6 address through the loop, which hangs qubesd while it loads. The unit run with that version's fix shows it, with a mock in place of the endless loop (`unit/patch-round-1-fix`). It wasn't run live, to keep qubesd up on a host that other test runs share.

## Unit tests and CI

The unit runs used the repository's `./run-tests` in a Fedora 41 container. They ran the new and changed tests with the two default_netvm tests next to them.

| Code under the new tests | Result |
|---|---|
| this branch (tree cf760e76) | 18 passed, 1 skipped |
| a mutation: the shared-address check's `continue` changed to `return` | test_181 fails, the IPv6 accept rule stays |
| the fix of patch round 2 (313e3a22) | test_213 fails with `ValueError: vmid out of range` (dispid 0) |
| the fix of patch round 1 (af5bf2dd) | test_213 (dispid 0) and test_147 (the netvm loop) fail |
| the previous version's fix (c99659fd) | test_213 (the `libvirtError`) and test_147 fail |
| main fb2b66d8 | test_213, test_147 and test_181 fail |

The CI commands of the repository ran on each commit in the same container. The fix commit's tree had 1072 passed, and the tests commit 1075 passed. Both show the same 50 failing test IDs as main, storage tests that need loop devices the container doesn't have. pylint scored 10.00/10, and mypy and black were clean.

## How it ran

The host is bare-metal Qubes OS 4.3.2 with Xen 4.19.6 and dom0 kernel 6.18.66. Its dom0 runs without KSM (`/sys/kernel/mm/ksm/run` is 0), so page merging doesn't change the timing of these runs. Every log records boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd. Each run held the host lock, logged its package swaps, and ended with the stock package, `rpm -V` unchanged and no test qube left.

## Not tested

I didn't test qubes-mirage-firewall or a Debian net qube. The packet counts weren't measured again with this version: the run of 17 Dec covered the previous version, and the changes since then don't touch the path those cases take.

## Files

The logs use the real names of the test qubes. Their suffixes give the roles:

- `neta`: the old net qube
- `netb`: the new net qube
- `c1` and `c2`: qube1 and qube2
- `s`: the sharer, the qube with the address of qube1

The folders:

- `patch/`: the two commits as patches, and the package build log.
- `unit/`: one folder per unit run above, with its commit in `env.txt`.
- `ci/`: one folder per commit with the output of each CI command and the failing test IDs, next to the failing IDs of main.
- `live/`: the scripts and their logs. The first run (N1, N2, F1 and L1) is `run.log`, and F1v is `run-f1v.log`.
- `live/swaplog-lines.txt`: the package swaps the runs logged on the host.
- `live/rpmv-*.txt`: the `rpm -V` output before and after each run, empty because nothing changed.

Written with AI assistance: AI models found the bug, wrote the patch and this page and ran the tests, with no check by hand.
