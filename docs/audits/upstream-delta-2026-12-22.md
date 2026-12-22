# Upstream audit: 22 December 2026

The audit covered 47 upstream commits across seven repositories. Two independent model families confirmed six functional regressions and refuted none: `qvm-ls -O MEMORY` can briefly show zero for a newly running qube, and the other five affect narrower API or library cases.

The audit compared 21 December 2026 at 10:30 UTC with 22 December 2026 at 19:33 UTC and covered 259 upstream repositories. The inventory later rose to 262 when three repositories returned. The scan didn't cover those three.

The findings come from source review and deterministic harnesses, not live Xen or dom0 tests. They aren't security claims.

## Findings

[QubesOS/qubes-core-admin#859][admin-pr] shares a cache for qube statistics (R1 to R5). [QubesOS/qubes-linux-utils#150][utils-pr] lets file-copy receivers choose what to do with existing files (R6).

| Lead | Result |
| --- | --- |
| [R4](#r4-running-qube-shows-zero-memory) | User-visible: zero memory until the cache refreshes |
| [R1](#r1-cpu-time-changes-units) | Minor: CPU-time units change in `CurrentState` |
| [R2](#r2-missing-dom0-sample-breaks-lookup) | Minor: missing dom0 sample breaks lookup |
| [R3](#r3-a-missing-name-persists-across-refreshes) | Minor: a missing name leaves an incomplete cache entry |
| [R5](#r5-a-halted-qubes-stats-stream-waits) | Minor: a halted qube's stats stream waits |
| [R6](#r6-a-file-skip-hides-the-checksum-message) | Minor: a file skip hides a checksum message in the library |

### R4: Running qube shows zero memory

The harness ran the stock `qvm-ls` client with simulated qube state and transport. The memory column showed 0 instead of 512 MiB until the cached sample expired. The default `stats_interval` is three seconds, but the wrong reading lasts only for the remainder of that interval. The qube's allocation and the default listing don't change.

Locations: [`qubes/app.py:507-515`][r4-cache], [`qubes/vm/qubesvm.py:3131-3136`][r4-mem], [`qubes/api/admin.py:2711-2717`][state].

<details><summary>Harness output: memory before and at cache expiry</summary>

```text
Parent:
R4 CLI 102.999 blue|Running|512
R4 CLI 103 blue|Running|512
Tip:
R4 100.001 mem=0 mem_static_max=1048576 cputime=0 power_state=Running qvm-ls MEMORY 0
R4 CLI 102.999 blue|Running|0
R4 CLI 103 blue|Running|512
R4 103 mem=524288 mem_static_max=1048576 cputime=2345 power_state=Running qvm-ls MEMORY 512
```

</details>

### R1: CPU time changes units

`CurrentState.cputime` changes from nanoseconds to whole milliseconds. `Stats.cpu_time` already used milliseconds and is unchanged. The review didn't identify an affected caller.

Locations: [`qubes/vm/qubesvm.py:3146-3157`][r1-guest], [`qubes/vm/adminvm.py:253-260`][r1-dom0], [`qubes/api/admin.py:2708-2717`][r1-state].

<details><summary>Observed values: parent and audited tip</summary>

| Observed | Parent | Tip |
|---|---:|---:|
| Guest getter and `CurrentState.cputime` | 2345678901 | 2345 |
| Dom0 getter and `CurrentState.cputime` | 9000000000 | 9000 |
| `Stats.cpu_time` in dom0, guest order | `[9000, 2345]` | `[9000, 2345]` |

</details>

### R2: Missing dom0 sample breaks lookup

When the sample lacks dom0 despite a valid handle, both dom0 getters raise `KeyError(0)`. Offline CPU-time lookup already failed on the parent. The harness didn't establish that a normal Xen sample omits dom0.

Locations: [`qubes/vm/adminvm.py:233-260`][r2-getters], [`qubes/app.py:514-522`][r2-enum].

<details><summary>Observed values and errors: dom0 getter fallbacks</summary>

```text
| Input | Parent memory, CPU | Tip memory, CPU |
|---|---|---|
| Valid dom0 handle, only ID 7 sampled | `524288, 9000000000` | `KeyError(0), KeyError(0)` |
| Offline, fresh AdminVM | `4242, AttributeError` | `4242, QubesException('VMM operations disabled in offline mode')` |
| Lookup returns None, only ID 7 sampled | `0, AttributeError` | `0, KeyError(0)` |
| Non-Xen domain `info()` raises libvirtError | `524288, 0` | `libvirtError('unavailable')` for both |
```

</details>

### R3: A missing name persists across refreshes

When the harness made the name lookup return no result, the entry stayed incomplete while the same ID was sampled. The parent getters still returned 524288 KiB and 2345678901 nanoseconds of CPU time. At the tip, `CurrentState` raises `KeyError` when it reads memory from that entry. The harness didn't establish a normal startup trigger.

Locations: [`qubes/app.py:604-623`][r3-name], [`qubes/vm/qubesvm.py:3131-3136`][r4-mem], [`qubes/vm/qubesvm.py:3154-3157`][r3-cpu], [`qubes/api/admin.py:2711-2717`][state].

<details><summary>Harness output: forced miss, refreshes and recovery</summary>

```text
R3 first {'name': None}
R3 refresh 103 {'name': None}
R3 refresh 106 {'name': None}
R3 refresh 109 {'name': None}
R3 getters and state ["KeyError('memory_assigned_usable')", "KeyError('cpu_time')", "KeyError('memory_assigned_usable')"]
R3 reappeared mem=524288 mem_static_max=1048576 cputime=2345 power_state=Running
```

</details>

### R5: A halted qube's stats stream waits

The stats method used to raise for a halted target. It now waits for samples for that qube, and the caller can cancel the subscription. Nonpositive intervals already allowed polling without a timer. With the clock held at one tick, the shared cache extends a pre-existing division error to independent reads.

Locations: [`qubes/api/admin.py:2617-2627`][r5-filter], [`qubes/api/admin.py:2674-2698`][r5-stream], [`qubes/app.py:540-542`][r5-divide], [`qubes/app.py:1301-1307`][r5-interval].

<details><summary>Harness output: halted target and fixed-clock check</summary>

```text
Parent: R5 3 halted step 3 [] ['connection-established'] QubesVMNotRunningError
Tip:    R5 3 halted step 3 [3, 3, 3] ['connection-established', 'vm-stats'] cancelled
```

```text
actual scheduler 0 ['connection-established', 'vm-stats', 'vm-stats', 'vm-stats']
actual scheduler -1 ['connection-established', 'vm-stats', 'vm-stats', 'vm-stats']
```

| Clock held at 100, nonempty sample | Parent | Tip |
|---|---|---|
| Second poll in one stream, interval 0 or -1 | `ZeroDivisionError` | `ZeroDivisionError` |
| Two independent `get_vm_stats()` calls, interval 0 or -1 | `OK` | `ZeroDivisionError` |
| One dom0 `CurrentState` request, interval 0 or -1 | `OK` | `ZeroDivisionError` |
| Independent calls and `CurrentState`, interval 3 | `OK` | `OK` |

</details>

### R6: A file skip hides the checksum message

With a skip callback enabled, the sender shows the skip message instead of the checksum error. The sender still exits nonzero. The stock `qvm-copy` receiver doesn't enable this callback.

Locations: [`qrexec-lib/pack.c:101-109`][r6-skip], [`qrexec-lib/pack.c:135-137`][r6-crc], [`qrexec-lib/unpack.c:503-535`][r6-result].

<details><summary>Compiled harness output: sender diagnostics by configuration</summary>

```text
mode   handler changed sentCRC  replyCRC receiver sender diagnostic
direct none False bf343ba2 bf343ba2 0 0 OK
direct none True bf343ba2 fa642425 0 1 File transfer failed: checksum mismatch
direct skip False bf343ba2 bf343ba2 125 1 Some files were not copied: they already exist in the target qube and were skipped there
direct skip True bf343ba2 fa642425 125 1 Some files were not copied: they already exist in the target qube and were skipped there
direct default False bf343ba2 5626059b 17 1 A file named "first" already exists in QubesIncoming dir
proc none False bf343ba2 bf343ba2 0 0 OK
proc none True bf343ba2 fa642425 0 1 File transfer failed: checksum mismatch
proc skip False bf343ba2 bf343ba2 125 1 Some files were not copied: they already exist in the target qube and were skipped there
proc skip True bf343ba2 fa642425 125 1 Some files were not copied: they already exist in the target qube and were skipped there
proc default False bf343ba2 7da237f5 17 1 A file named "first" already exists in QubesIncoming dir
```

</details>

## Upstream references

- R1 to R5: [QubesOS/qubes-core-admin#859][admin-pr], merge [`d2b121747a34`][admin-merge]. The harness compared its first parent [`965ef2d9be43`][admin-parent] with tip [`f4313e562fcf`][admin-tip]. Commit [`b49ff438b1c6`][admin-cache] adds the cache. Commit [`d4eb008c34e8`][admin-getters] uses it in the getters. Commit [`1ebd95a64bb2`][admin-host] moves cache validity checks into the host. The command check used the client at [`eef200fd55e2`][client-tip].
- R6: [QubesOS/qubes-linux-utils#150][utils-pr], merge [`02ed8b5dc0f5`][utils-merge]. The harness compiled [`384788e2375e`][utils-compiled]. The sender file was unchanged at the compared tip [`fc2391371f38`][utils-tip]. The stock receiver check used the agent at [`d96a7b236e16`][agent-tip].
- The audit snapshot showed that [QubesOS/qubes-app-linux-usb-proxy#65][usb-pr] conflicted with [`7c09f19ec505`][usb-tip] at [`qubesusbproxy/tests.py:1034`][usb-test]. This was a test-file merge conflict, not one of the six regressions.

The separate domid-wraparound lead (S1) remains unconfirmed and low-likelihood pending further review.

<details><summary>Models used</summary>

| Step | Model |
| --- | --- |
| Upstream delta audit | Gemini 4 Neon |
| Independent verification | GPT 6.3 Astra |
| Tracker prose | GPT 6.2 Sol |
| Prose council review | Gemini 4 Neon |

The Claude review for S1 is pending.

</details>

[admin-pr]: https://github.com/QubesOS/qubes-core-admin/pull/859
[admin-merge]: https://github.com/QubesOS/qubes-core-admin/commit/d2b121747a34475e8fd159bd94f7f0d2b5c6f5cf
[admin-parent]: https://github.com/QubesOS/qubes-core-admin/commit/965ef2d9be43c034e040246b647453923cf5863b
[admin-tip]: https://github.com/QubesOS/qubes-core-admin/commit/f4313e562fcf0f3937dc9ddde362396d8c079b17
[admin-cache]: https://github.com/QubesOS/qubes-core-admin/commit/b49ff438b1c6933580a37bcd6760a4ff34c8b353
[admin-getters]: https://github.com/QubesOS/qubes-core-admin/commit/d4eb008c34e8eb0a787c0c120ff3df9b57e5b26e
[admin-host]: https://github.com/QubesOS/qubes-core-admin/commit/1ebd95a64bb2b336641786623c84619e08edecfd
[client-tip]: https://github.com/QubesOS/qubes-core-admin-client/commit/eef200fd55e283319fbf12487c74e1ef2492de31
[utils-pr]: https://github.com/QubesOS/qubes-linux-utils/pull/150
[utils-merge]: https://github.com/QubesOS/qubes-linux-utils/commit/02ed8b5dc0f5fcbe06125155b4be50e1544e6cc4
[utils-compiled]: https://github.com/QubesOS/qubes-linux-utils/commit/384788e2375ecc6ef9bfea3d98d757af90dd8bb0
[utils-tip]: https://github.com/QubesOS/qubes-linux-utils/commit/fc2391371f38e23cd996822fb6950a18a0a311db
[agent-tip]: https://github.com/QubesOS/qubes-core-agent-linux/commit/d96a7b236e1628e39309d448119e9c8c1cd5e1ab
[usb-pr]: https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/65
[usb-tip]: https://github.com/QubesOS/qubes-app-linux-usb-proxy/commit/7c09f19ec50519fafa578d7edace23e6f8be8760
[usb-test]: https://github.com/QubesOS/qubes-app-linux-usb-proxy/blob/7c09f19ec50519fafa578d7edace23e6f8be8760/qubesusbproxy/tests.py#L1034
[r4-cache]: https://github.com/QubesOS/qubes-core-admin/blob/f4313e562fcf0f3937dc9ddde362396d8c079b17/qubes/app.py#L507-L515
[r4-mem]: https://github.com/QubesOS/qubes-core-admin/blob/f4313e562fcf0f3937dc9ddde362396d8c079b17/qubes/vm/qubesvm.py#L3131-L3136
[state]: https://github.com/QubesOS/qubes-core-admin/blob/f4313e562fcf0f3937dc9ddde362396d8c079b17/qubes/api/admin.py#L2711-L2717
[r1-guest]: https://github.com/QubesOS/qubes-core-admin/blob/f4313e562fcf0f3937dc9ddde362396d8c079b17/qubes/vm/qubesvm.py#L3146-L3157
[r1-dom0]: https://github.com/QubesOS/qubes-core-admin/blob/f4313e562fcf0f3937dc9ddde362396d8c079b17/qubes/vm/adminvm.py#L253-L260
[r1-state]: https://github.com/QubesOS/qubes-core-admin/blob/f4313e562fcf0f3937dc9ddde362396d8c079b17/qubes/api/admin.py#L2708-L2717
[r2-getters]: https://github.com/QubesOS/qubes-core-admin/blob/f4313e562fcf0f3937dc9ddde362396d8c079b17/qubes/vm/adminvm.py#L233-L260
[r2-enum]: https://github.com/QubesOS/qubes-core-admin/blob/f4313e562fcf0f3937dc9ddde362396d8c079b17/qubes/app.py#L514-L522
[r3-name]: https://github.com/QubesOS/qubes-core-admin/blob/f4313e562fcf0f3937dc9ddde362396d8c079b17/qubes/app.py#L604-L623
[r3-cpu]: https://github.com/QubesOS/qubes-core-admin/blob/f4313e562fcf0f3937dc9ddde362396d8c079b17/qubes/vm/qubesvm.py#L3154-L3157
[r5-filter]: https://github.com/QubesOS/qubes-core-admin/blob/f4313e562fcf0f3937dc9ddde362396d8c079b17/qubes/api/admin.py#L2617-L2627
[r5-stream]: https://github.com/QubesOS/qubes-core-admin/blob/f4313e562fcf0f3937dc9ddde362396d8c079b17/qubes/api/admin.py#L2674-L2698
[r5-divide]: https://github.com/QubesOS/qubes-core-admin/blob/f4313e562fcf0f3937dc9ddde362396d8c079b17/qubes/app.py#L540-L542
[r5-interval]: https://github.com/QubesOS/qubes-core-admin/blob/f4313e562fcf0f3937dc9ddde362396d8c079b17/qubes/app.py#L1301-L1307
[r6-skip]: https://github.com/QubesOS/qubes-linux-utils/blob/384788e2375ecc6ef9bfea3d98d757af90dd8bb0/qrexec-lib/pack.c#L101-L109
[r6-crc]: https://github.com/QubesOS/qubes-linux-utils/blob/384788e2375ecc6ef9bfea3d98d757af90dd8bb0/qrexec-lib/pack.c#L135-L137
[r6-result]: https://github.com/QubesOS/qubes-linux-utils/blob/384788e2375ecc6ef9bfea3d98d757af90dd8bb0/qrexec-lib/unpack.c#L503-L535

Written with AI assistance: AI reviewed source, ran the harnesses, and wrote and reviewed this note without human testing.
