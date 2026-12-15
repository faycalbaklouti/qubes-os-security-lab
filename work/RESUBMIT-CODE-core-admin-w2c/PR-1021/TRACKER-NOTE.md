# Tracker notes from the rework of QubesOS/qubes-core-admin#1021

Four things seen while reworking the PR. None is part of it. All four are non-security, found by
reading code and by scratch probes, with no user report; they stay in the tracker.

## 1. `read-only` in a required block assignment is not normalised at qube start

What breaks: `qvm-block assign --required -o read-only=true QUBE BACKEND:DEV` attaches the device
writable. Only the literal `yes` gives a read-only device.

How to see it: `templates/libvirt/devices/block.xml:14` tests
`options.get('read-only', 'no') == 'yes'`. Hot attach normalises any boolean value to `yes` or `no`
in `pre_attachment_internal()` (`qubes/ext/block.py:532-535`, Marek's 451cc339); a required
assignment never reaches that function, and `admin.vm.device.block.Assign` stores the options as
sent. `qubes/tests/vm/qubesvm.py::test_615_libvirt_xml_block_devices` already expects no
`<readonly/>` for `{"read-only": True}`. `qvm-block assign --ro` sends `read-only=yes`, so the
usual command is not affected.

Evidence tier: source reading and the existing unit test. Not run live.

Patch: none written. The owner would be the place where the assignment's options are stored
(`qubes/ext/block.py` has no `device-pre-assign:block` handler).

## 2. `BlockDevice.mode` fails when the backend's QubesDB handle is None

What breaks: `BlockDevice.mode`, `.size` and the description read
`self.backend_domain.untrusted_qdb.read(...)` without checking for None
(`qubes/ext/block.py:106,138,158,215`). `untrusted_qdb` is None while a running qube's QubesDB
daemon isn't reachable (`qubes/vm/qubesvm.py:1165-1175`). f94d372e added that check for listing
devices only.

How to see it: `PR-1021/evidence/detach_probe.py`, third probe, on the old PR head: reading `mode`
from the template raises `jinja2.exceptions.UndefinedError`. On main and on the reworked PR the
detach path doesn't read `mode`, so nothing fails there today.

Evidence tier: unit-level probe with the module's own fixtures.

Patch: none written.

## 3. The libvirt config can't be rendered for a required block device that is not available

What breaks: `vm.create_config_file()` raises `jinja2.exceptions.UndefinedError`
(`'UnknownDevice object' has no attribute 'device_node'`) when a required block assignment's device
is not available, for example because its backend is halted. `QubesVM.start()` refuses such a qube
earlier with "device ... not available" (`qubes/vm/qubesvm.py:1593-1606`), so starting is not
affected; other callers of `create_config_file()` would see the template error.

How to see it: `PR-1021/evidence/unknown_probe.py` on main d6f47cb4.

Evidence tier: unit-level probe. Not run live; no user-visible symptom was looked for.

Patch: none written.
## 4. `DeviceAssignment.clone()` shares the options dict, so an attach can change a stored assignment

What breaks: when an auto-attach assignment has at least one option, attaching its device writes
`read-only` and `frontend-dev` into the stored assignment's options. The next `app.save()` writes
them to `qubes.xml`, although nobody set them.

How to see it: `PR-1021/evidence/alias_probe.py` on main d6f47cb4. `clone()` of an assignment with
empty options gets its own dict; with `{"frontend-dev": "xvdi"}` the clone and the original share
one, and a value written through the clone shows in the original. `on_domain_start()` attaches with
`assignment.clone(device=device)` and `pre_attachment_internal()` fills in `options["read-only"]`
and `options["frontend-dev"]` (`qubes/ext/block.py:547-548,587-590`).

Evidence tier: unit-level probe of `qubes.device_protocol`. Not run live.

Patch: none written. The owner is `DeviceAssignment.clone()` (`qubes/device_protocol.py`).
