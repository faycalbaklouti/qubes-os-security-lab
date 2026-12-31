# QubesDB and core-admin defensive fixes

Seven small fixes for two Qubes OS components. A QubesDB request with an empty path reads one byte before its buffer. A local QubesDB client that stops halfway through a request freezes the daemon for every other client. Two smaller QubesDB client bugs, and three qubesd bugs around device attach, device assign and qube removal events, are fixed as well. This bundle stays in the tracker. Nothing here was sent upstream.

## Fixes

| Repository | What breaks | Fix |
| --- | --- | --- |
| qubes-core-qubesdb | A `QDB_CMD_RM` request with an empty path makes `qubesdb_remove()` read `path[-1]`, one byte before the string. | Return early when the path is empty. |
| qubes-core-qubesdb | The Python binding tests the address of its handle instead of the handle, so a closed QubesDB object ends in a `SystemError`. | Test `*qdb`. |
| qubes-core-qubesdb | After the daemon closes the socket, `qdb_read_watch()` keeps the dead descriptor, so a watch loop spins on `EPIPE` and never reconnects. | Drop the connection as `get_response()` does. |
| qubes-core-qubesdb | `qubesdb-daemon` reads local client requests with blocking `read()` calls. A client that sends part of a request and stops blocks every other client and the vchan. | Non-blocking client sockets and a per client read queue. |
| qubes-core-admin | `admin.vm.device.<class>.Attach` takes the mode from the payload, and `devices_denied` was only checked for mode `manual`. | Check the denied list for every mode. |
| qubes-core-admin | `DeviceCollection.assign()` stored the assignment before `device-pre-assign`, so a vetoed assignment stayed and was saved to `qubes.xml`. | Fire the event first, as `update_assignment()` does. |
| qubes-core-admin | `domain-delete` never reaches a non dom0 `admin.Events` subscriber. The qube is already gone when the policy runs, so tag and type rules do not match. | Add the removed qube to the system info for that one policy check. |

The `devices_denied` fix has a security reason. The attacker is a qube that holds `admin.vm.device.<class>.Attach` for another qube, such as a GUI or management qube. It crosses the `devices_denied` setting of the target qube, which refuses devices with a banned interface. The precondition is an opt in `devices_denied` value plus that non dom0 Attach permission, so the priority is low. The test shows a device with interface `u030101` refused for every mode and allowed once its interface is not on the list.

Every change has its own patch under `patches/<repository>/`. In core-admin each fix is followed by a `tests:` patch. qubes-core-qubesdb has no unit test directory, so its tests are the harnesses in `harnesses/qubesdb/`.

## Evidence

`verify.sh` rebuilds both trees from the patches and compares them with `trees.json`. It runs every test on the base and on the patched tree. `verification.log` holds the last run, which ended with `VERIFY OK`.

| Check | Base | Patched |
| --- | --- | --- |
| qubesdb daemon sockets (10 tests, also under ASan and UBSan) | 5 passed, 5 failed | 10 passed |
| qubesdb empty path, closed handle, watch EOF | 3 failed | 3 passed |
| core-admin new tests (4) | 3 failed, 1 passed | 4 passed |
| core-admin ext_admin, devices, api_internal, events | not run | 73 passed |
| core-admin api_admin | not run | 299 passed, 5 skipped |

One test in the core-admin API suite fails on the base without these patches, so `verify.sh` leaves it out. The fixes were not run on a live Qubes OS system. The QubesDB checks use a stub vchan, and the core-admin checks use mock qubes and the real qrexec policy parser.

The QubesDB fixes stay apart from other open work on watch queue order, write allocation order, the maximum VM database size and the send buffer limit, which they do not touch.

Written with AI assistance: Gemini 4 Neon found the problems, Claude Sonnet 5.5 wrote the patches, tests and harnesses and ran them, and Gemini 4 Carbon reviewed the code and this text.
