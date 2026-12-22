# VM statistics and file-copy regressions, 22 December 2026

Only R4 showed a wrong value in a stock command under ordinary inputs. A running qube with 512 MiB appeared as `blue|Running|0` until the next sample. The other five leads have narrower effects than the original report suggested.

| Lead | Verdict | Scope |
|---|---|---|
| R1 | CONFIRMED-MINOR | The API changed units. Neither tree uses the returned field for a calculation or display. |
| R2 | CONFIRMED-MINOR | A missing dom0 entry now breaks lookup. Offline CPU access already failed. |
| R3 | CONFIRMED-MINOR | The error persists while the ID remains sampled. A normal startup trigger was not established. |
| R4 | CONFIRMED-REAL-IMPACT | `qvm-ls` can show zero memory for a running qube on the default interval. |
| R5 | CONFIRMED-MINOR | A halted subscription now waits. Nonpositive sleep and same-tick division in a stream predate the merge. |
| R6 | CONFIRMED-MINOR | The library hides the checksum diagnostic after a skip. The stock receiver does not enable skipping. |

These are source and deterministic harness results, not live Xen or inter-qube tests. Only R4 meets the user-impact threshold for a short factual note on this evidence. None is a security claim.

## Revisions and method

Paths below refer to these archives from the lab's `origin/main` history. “Parent” means the first parent of the stats merge, not the prior day's snapshot.

| Tree | Revision |
|---|---|
| qubes-core-admin, parent | `965ef2d9be43c034e040246b647453923cf5863b` |
| qubes-core-admin, merge | `d2b121747a34475e8fd159bd94f7f0d2b5c6f5cf` |
| qubes-core-admin, tested tip | `f4313e562fcf0f3937dc9ddde362396d8c079b17` |
| qubes-core-admin-client | `eef200fd55e283319fbf12487c74e1ef2492de31` |
| qubes-linux-utils, compiled | `384788e2375ecc6ef9bfea3d98d757af90dd8bb0` |
| qubes-linux-utils, compared tip | `fc2391371f38e23cd996822fb6950a18a0a311db` |
| qubes-core-agent-linux | `d96a7b236e1628e39309d448119e9c8c1cd5e1ab` |

| Core change | Commit |
|---|---|
| Share the cache | `b49ff438b1c6933580a37bcd6760a4ff34c8b353` |
| Read the cache in the getters | `d4eb008c34e8eb0a787c0c120ff3df9b57e5b26e` |
| Move validity checks into the host | `1ebd95a64bb2b336641786623c84619e08edecfd` |

Core line numbers are at the tested tip unless marked otherwise. Later changes did not touch the tested methods.

`evidence/probe.py` imports the real host, property, name lookup, VM getters, API methods and client parser. It supplies Xen rows, XenStore reads, libvirt answers, guest lifecycle state, permissions, event sink and clock. `intervals.py` also runs the real asyncio scheduler. `cli.py` feeds the API response through a stub transport to the client and calls `qvm_ls.main`. No daemon, policy enforcement, real VM start or physical memory measurement is involved.

## R1. CPU time changes units on CurrentState, not Stats

The parent returned the fifth libvirt field directly (`qubes/vm/qubesvm.py:3156-3193`, `qubes/vm/adminvm.py:260-270`). This was already nanoseconds, not microseconds as stated in the commit message. Libvirt documents `virDomainInfo.cpuTime` in nanoseconds. The Python binding puts that value into list slot 4 unchanged (`libvirt-python/libvirt-override.c:2485-2514`).

`qubes/app.py:463-466,514-528,676` documents nanoseconds and stores the Xen or libvirt counter without scaling. `qubes/vm/qubesvm.py:3146-3157` says nanoseconds but divides by 1,000,000 and converts to `int`. `qubes/vm/adminvm.py:253-260` refers to that getter and does the same. This returns whole milliseconds, dropping the sub-millisecond part for ordinary positive counters.

| Observed | Parent | Tip |
|---|---:|---:|
| Guest getter and `CurrentState.cputime` | 2345678901 | 2345 |
| Dom0 getter and `CurrentState.cputime` | 9000000000 | 9000 |
| `Stats.cpu_time` in dom0, guest order | `[9000, 2345]` | `[9000, 2345]` |

Caller inventory across both trees:

- `qubes/api/admin.py:2708-2717` is the sole production call, serializing the value unchanged. The stats stream reads the host directly and already converted to milliseconds (`qubes/api/admin.py:2617,2636`, parent `2619-2621,2638`).
- `qubes/tests/app.py:1246-1254` calls the independent remote VM implementation, which returns zero (`qubes/vm/remotevm.py:69-70`). `qubes/tests/api_admin.py:5640-5657` checks halted output and substitutes a lambda for the running getter.
- There is no `get_cputime` reference in core-admin-client. `qubesadmin/vm/__init__.py:229-255` parses every key but uses only power state and memory. `qubesadmin/tests/app.py:966` contains a fixture, not a consumer.

External readers expecting nanoseconds would get the wrong scale. No affected external reader was established.

## R2. Dom0 fallback behavior depends on the failure

`qubes/vm/adminvm.py:174-184,192-204,233-243,253-260` fixes the ID at zero. Memory still guards offline mode and a missing handle. CPU time checks neither. Both index the stats map directly, unlike `qubes/vm/qubesvm.py:3131-3136,3152-3157`. `qubes/app.py:193-197,231-234,514-522` explains the offline exception and the non-Xen enumeration path.

| Input | Parent memory, CPU | Tip memory, CPU |
|---|---|---|
| Valid dom0 handle, only ID 7 sampled | `524288, 9000000000` | `KeyError(0), KeyError(0)` |
| Offline, fresh AdminVM | `4242, AttributeError` | `4242, QubesException('VMM operations disabled in offline mode')` |
| Lookup returns None, only ID 7 sampled | `0, AttributeError` | `0, KeyError(0)` |
| Non-Xen domain `info()` raises libvirtError | `524288, 0` | `libvirtError('unavailable')` for both |

An empty result also raised `KeyError(0)` for both getters on distinct ticks. With ID 0 absent and a valid handle, `CurrentState` failed at memory. A missing handle alone does not determine CPU behavior: that getter no longer reads the handle. The old CPU handler caught only libvirt errors (`qubes/vm/adminvm.py:266-270`, parent). No ordinary Xen sample missing dom0 was demonstrated.

## R3. One missed name survives expiry, not eviction

`qubes/app.py:2156-2175` returns `None` for a missing XenStore name. The first sample stops at `617-623`. Each later sample sees the ID, copies `None` and stops at `604-607`. Neither reaches `641` or `676`. Each refresh replaces the whole map (`511-515,594-598,714-716`).

After the first miss, the real name lookup returned `blue`. The guest remained present. The following lines are from the tip:

```text
R3 first {'name': None}
R3 refresh 103 {'name': None}
R3 refresh 106 {'name': None}
R3 refresh 109 {'name': None}
R3 getters and state ["KeyError('memory_assigned_usable')", "KeyError('cpu_time')", "KeyError('memory_assigned_usable')"]
R3 reappeared mem=524288 mem_static_max=1048576 cputime=2345 power_state=Running
```

The last line follows a refresh without ID 7 at 112 and a new sample with it at 115. Retaining `None` already happened when passing the previous sample on the parent (`qubes/app.py:628-631,641-647`). Its direct getters still returned `524288` and `2345678901`. The regression is sharing this incomplete entry with `CurrentState`.

`qubes/vm/qubesvm.py:3133-3136,3154-3157` checks ID membership, not field presence. `qubes/api/admin.py:2711-2717` reads memory first. The protocol logs an unexpected exception and aborts that request (`qubes/api/__init__.py:518-541`), not the daemon. `Stats` skips unnamed entries (`qubes/api/admin.py:2618-2621`). Normal startup creates the domain and writes XenStore entries without an intervening await (`qubes/vm/qubesvm.py:1640-1646`). The forced lookup miss does not prove a routine startup race.

## R4. A running qube can show zero memory

`qubes/app.py:386-401,507-515,1301-1307` reuses a nonempty snapshot while time remains. There is no refresh on a missing ID. With a running guest, `qubes/vm/qubesvm.py:3131-3136,3152-3157` returns zero for both fields if its ID is absent. `qubes/api/admin.py:2711-2717` obtains power state separately.

At time 100 the sample contained only dom0. ID 7 then became active with 524288 KiB. The client ran `qvm-ls --raw-data -O NAME,STATE,MEMORY` against the simulated response transport (`qubesadmin/tools/qvm_ls.py:62-95,194-200,211-213,390-395,767-775`).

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

The window is the remainder of the sample's lifetime, not three seconds from every start. Startup itself may consume it (`qubes/vm/qubesvm.py:1693-1725`). No missing name, unusual configuration or failed backend is needed. The wrong reading affects an explicit memory column, not allocation or the default listing.

## R5. A halted stream waits; the interval problem is partly older

The parent announced the connection, then passed `only_vm` to the host (`qubes/api/admin.py:2619-2621,2676-2689`). A negative ID raised `QubesVMNotRunningError` (`qubes/app.py:500-503`). The tip filters by name after sampling all running domains (`qubes/api/admin.py:2617-2627,2674-2698`). It does not check whether the target is running.

```text
Parent: R5 3 halted step 3 [] ['connection-established'] QubesVMNotRunningError
Tip:    R5 3 halted step 3 [3, 3, 3] ['connection-established', 'vm-stats'] cancelled
```

The target was absent for two polls and added before poll three. The tip delivered its first sample then. A permanently halted target can leave a caller waiting, but the stream is cancellable. This is the Python method's exception, not proof that a client previously saw that exception type. The client event reader treats a non-event header as a communication error and normally reconnects (`qubesadmin/events/__init__.py:149-180,195-204`).

Both properties accept zero and negative one (`qubes/app.py:1323-1329` parent, `1301-1307` tip). Both loops pass the actual delay to asyncio without clamping it (parent `qubes/api/admin.py:2684-2689`, tip `2691-2695`). Python 3.13.9 yields without a timer for either. On both revisions, three scheduler turns with an advancing sample clock gave:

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

The parent divided by elapsed wall time when supplied a prior sample (`qubes/app.py:498,564-566`). The tip uses the shared monotonic timestamp (`392,507-512,540-542`). This extends the failure to independent reads. The same timestamp was forced. Nonpositive intervals alone did not cause division by zero. No CPU utilization figure was measured.

## R6. Skip hides a checksum error only with an enabled skip handler

`qrexec-lib/pack.c:22-33,101-109` exits 1 through `call_error_handler` before the check at **135-137**, not 131-133. Lines 131-133 are the generic error branch. `libqubes-rpc-filecopy.h:31-32` maps the skip to `ECANCELED`. The receiver counts skips and consumes file data (`unpack.c:293-297,320-329,366-386`). It reports the status and aggregate checksum after the end marker (`503-535,109-119`). This is one stream checksum, not a checksum per file.

The compiled sender packed two files. The harness changed only the first byte of the second payload, from `second input` to `Second input`. It checked the destination bytes, checked the receiver's checksum against Python `zlib.crc32` of the delivered stream and passed the real receiver reply unchanged to the sender.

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

`none` has no collision. `skip` registers a callback for the first file. `default` has a collision and no callback. `proc` enables the proc-fd path. All ten cases passed without sanitizer diagnostics. On skip, the existing first file stayed intact and the second was written. The skip masked the mismatch diagnostic, not the nonzero exit.

The stock agent tree never calls `register_conflict_handler`. `qubes-rpc/qvm-copy:100-112` uses `qfile-agent.c:79-81,115-120`. On the receiving side `qubes.Filecopy:6-11` runs `qfile-unpacker.c:284-305`. No handler means `EEXIST` at `qrexec-lib/unpack.c:270-274`, before the second file. The library behavior is confirmed, but a stock `qvm-copy` skip regression is not. `pack.c` is unchanged at the compared tip.

## Reproduction notes

The saved harnesses in `evidence/` need no upstream edits. For Python, mount the parent and tip archives at `/work/old` and `/work/new`. Mount the client at `/work/client`. Run in the respective core directory with the harnesses at `/h` and `PYTHONPATH=.:/work/client`. For the CLI, generate the client's egg metadata in a writable copy first.

```sh
python3 /h/probe.py old
python3 /h/intervals.py old
cp -r /work/client /tmp/client
(cd /tmp/client && python3 -c 'import setuptools; setuptools.setup(script_args=["egg_info"])')
PYTHONPATH=.:/tmp/client python3 /h/cli.py old
```

For the tip, use a fresh container in `/work/new` and pass `new` to each script. For the library, extract commit `384788e2375e` and enter `qrexec-lib/`. Copy `transfer.c` and `transfer.py` there and run:

```sh
gcc -O2 -g -Wall -Wextra -Werror -DQUBES_PURE_IMPLEMENTATION -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie -o transfer transfer.c pack.c unpack.c copy-file.c ioall.c crc32.c unicode.c qube-name.c
timeout 25 python3 -u transfer.py
```

Written with AI assistance: the verifier reviewed the code and ran the harnesses without human testing.
