# FACTS for QubesOS/qubes-app-linux-usb-proxy#65 (revision: bring the attachment cache back, with two fixes)

New title: see title.txt. Old title: "ext: pass backend VM to Port in on_device_list_attached [bug:mid]".

## What happened before (one sentence at most in the body; the maintainers know it)
ben-grande's commit fbe494a "Query attachments from cache" (merged with #58) made dom0 list a qube's attached USB
devices from the extension's `devices_cache` instead of asking every running qube for its USB devices. marmarek
reverted it on main on 15 Dec (9d4e53d) because `qvm-usb` showed nothing attached, to get the fix out quickly.
ben-grande said on this PR (16 Dec) that it is fine to reopen it and continue here, and on qubes-core-admin#855 that
the events that invalidate the cache are to be taken from this PR once it is done. So this PR now brings the cache
back with the fixes, instead of changing code that main no longer has.

## The change (four commits)
1. fbe494a "Query attachments from cache" by ben-grande, cherry-picked unchanged (his authorship kept).
2. "q-dev: list cached attachments with the backend qube": the listed device's Port named the frontend qube as its
   backend. So `qvm-usb detach` looked for the device in the frontend and failed, and dom0 read the device description
   from the frontend's QubesDB. It now uses the backend qube the cache entry belongs to. (This is the bug of
   QubesOS/qubes-issues#11379, which we closed after the revert.)
3. "q-dev: undo the cache update when attach or detach fails": the attach and detach handlers write the cache before
   calling the qrexec service (to avoid duplicated events) and never undo it when the call fails. With listing from the
   cache, a failed attach (for example to a qube without qubes-usb-proxy) left the device listed as attached to that
   qube, and a failed detach hid a device that was still attached, which then could not be detached again. Each handler
   now sets the entry back when the call fails, in the same port map it updated.
4. "q-dev: add tests for attachments listed from the cache": three tests in TC_30_USBProxy_core3 (test_031 detach goes
   to the backend, test_032 failed attach not listed, test_033 failed detach still listed).
Diff against main 9d4e53d: 2 files changed, 75 insertions(+), 16 deletions(-).

## Events that keep the cache right (answer to ben's question in the review thread; at most one clause in the body)
domain-delete needs no handler: qubesd deletes only halted qubes, and domain-shutdown has already cleared both the
backend's entry and the frontend's attachments. A qubesd restart rebuilds the cache on domain-load; plug, unplug and a
reused port come in as QubesDB changes. Only the two failure paths above were missing.

## Why this design
The owner of the state is `devices_cache`, written by the attach and detach handlers; the rollback sits in those two
handlers, next to the write it undoes. No second lookup of the cache is added (shape round 1 asked for the rollback to
reuse the map it updated, and it does).

## Verification (goes in the bold Testing and verification fold, three to five sentences, never visible text)
- Where: bare-metal Qubes OS 4.3.2 (Xen 4.19.6, qubes-core-dom0-4.3.53, KSM off). Two throwaway AppVMs from the
  Fedora 44 template with the 4.3.6 VM package; the backend has a USB mass-storage gadget made with dummy_hcd and
  configfs. dom0 packages built from the repository's spec for: stock 4.3.6, the cache commit alone (76f979f), and this
  branch's head (59d32b4); the branch was later rebuilt with a revert of 9d4e53d as its first commit, and its
  four commits have the same trees as 76f979f, d6a5723, 55f67c5 and 59d32b4. Four cases each: A attach then detach, B detach after a qubesd restart, C failed attach,
  D failed detach then detach.
- Before (cache commit alone): detach is refused in A, B and D; in C the device is listed as attached after the failed
  attach.
- After (branch head): all four cases behave like stock 4.3.6 (normal-use regression check: A and B are normal use).
- Unit tests: the three new tests fail on the reverted cache code (4591e95) and pass on the head, 18 tests OK. Reverting
  either fix makes two of them fail. Each commit passes the 15 existing tests on its own.
- Untested: one backend and one device only; no GUI widget clicked. A failed attach was forced by moving
  qubes.USBAttach away in the frontend, a failed detach by a qubes.USBDetach that exits 1.
- Proof page (full logs, scripts, the four commits as patches):
  https://github.com/faycalbaklouti/qubes-os-security-lab/blob/75eac08e9e63b1f5b00436574ee8b3c48ecf3084/proofs/QubesOS__qubes-app-linux-usb-proxy__65-cache-review/README.md

## Decisive lines: one plain fold per run, below the Testing fold. Quote these lines, nothing more.
Qubes by role: `sys-usb` is the backend, `work` the frontend (on the proof page e2e-v3usb-back and e2e-v3usb-front).

Fold "Cache commit alone (fbe494a)":
```
$ qvm-usb attach work sys-usb:1-1
rc=0
$ qvm-usb detach work sys-usb:1-1
Error: Device detach failed:  Device 1-1 not found or not attached to any VM!_
rc=1
--- failed attach (qubes.USBAttach moved away in work)
$ qvm-usb attach work sys-usb:1-1
Error: qubes-usb-proxy not installed in the VM
$ get_attached_devices(work)
  1 attached
  backend_domain=work port_id=1-1
```

Fold "With this PR":
```
$ qvm-usb attach work sys-usb:1-1
rc=0
$ qvm-usb list sys-usb
sys-usb:1-1  USB_Storage: Linux Foundation Multifunction Composite Gadget  work (attached)
$ qvm-usb detach work sys-usb:1-1
rc=0
--- failed attach (qubes.USBAttach moved away in work)
$ qvm-usb attach work sys-usb:1-1
Error: qubes-usb-proxy not installed in the VM
$ get_attached_devices(work)
  0 attached
```

Fold "Unit tests":
```
--- new tests on the reverted cache code 4591e95
$ python3 -m unittest -v qubesusbproxy.tests.TC_30_USBProxy_core3
qubesusbproxy.core3ext.QubesUSBException: Device sys-usb:1-1 not connected to VM front-vm
AssertionError: Lists differ: [(front-vm+1-1:0000:0000::?******, {})] != []
AssertionError: Lists differ: [front-vm+1-1] != [sys-usb+1-1]
FAILED (failures=2, errors=1)

--- with this PR
Ran 18 tests in 0.757s
OK
```

## References (last lines of the body, before the disclosure)
Related to QubesOS/qubes-issues#11379 (closed; the commit message of the backend fix says "Fixes" it)
