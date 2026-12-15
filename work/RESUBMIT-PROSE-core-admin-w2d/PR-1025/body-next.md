You can't create a disposable from a disposable template whose creator qube no longer exists, and the tools print "Got empty response from qubesd". A paranoid mode restore leaves such templates: the restore disposable creates the restored qubes and is removed afterwards, but the qubes keep its tag `created-by-disp-backup-restore`. The same happens when you remove a management qube that created disposable templates through the Admin API. `qvm-tags` fails the same way when it adds a `created-by-*` tag that names a qube that no longer exists.

A new disposable copies its template's tags. When a `created-by-*` tag is added to a qube, two qubesd handlers look up the creator to apply its features, one in the admin extension and one in the GUI extension. That lookup raises `KeyError` once the creator is gone, and qubesd logs it as an unhandled exception without answering. Both handlers now skip the creator's features in that case. Disposables still copy the tag, so policy rules on `@tag:created-by-*` still apply to them.

I tested the fix on Qubes OS 4.3.2 in a virtual machine, with a disposable template restored in paranoid mode. The runs used `qubes-core-dom0` 4.3.53 stock, then rebuilt with the commit's two guards, then stock again. With the guards, a named disposable and a disposable for `qvm-run --dispvm` started from that template, and `qvm-tags` added the tag. Stock failed each of these steps in both of its runs. When the creator exists, its features still apply. The two new unit tests fail on `main` and pass with the commit. Only dom0 may add `created-by-*` tags, and that check doesn't change. The existing `test_000_tags_permission` covers it, but I didn't test it live. The [test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/36a8911223cec98769b63613604ef0ef2423cc33/proofs/QubesOS__qubes-core-admin__created-by-removed-qube/README.md) has the logs of every run.

Qubes OS 4.3 is affected. The cherry-pick onto `release4.3` will conflict in the surrounding lines, but the guarded line is the same there.

<details><summary>Before: stock qubes-core-dom0 4.3.53</summary>

Raw log: [live/02-stock.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/36a8911223cec98769b63613604ef0ef2423cc33/proofs/QubesOS__qubes-core-admin__created-by-removed-qube/live/02-stock.log)

```
=== RUN: stock (qubes-core-dom0-4.3.53-1.fc41.noarch) ===
### 2026-12-14T14:59:41Z $ qvm-tags office-dvm list
audiovm-dom0
created-by-disp-backup-restore
guivm-dom0
keep-me
restored-from-backup-at-2026-12-14
### exit=0
--- Case 1: named disposable from the restored disposable template ---
### 2026-12-14T14:59:44Z $ qvm-create --class DispVM --template office-dvm --label red named-disp
app: Error creating VM: Got empty response from qubesd. See journalctl in dom0 for details.
### exit=1
### 2026-12-14T14:59:44Z $ qvm-check named-disp
qvm-check: named-disp: non-existent!
### exit=1
### 2026-12-14T14:59:44Z $ qvm-tags named-disp list
usage: qvm-tags [--verbose] [--quiet] [--help] [--version]
                VMNAME {list,ls,l,add,a,set,del,d,unset,u} ...
qvm-tags: error: no such domain: 'named-disp'
### exit=2
### $ journalctl -u qubesd --since '2026-12-14 14:59:43' | grep -v pam_unix
(1 lines about application menus cut; full log: live/02-stock.log)
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]: ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.vm.Create.DispVM' dest=b'dom0' arg=b'office-dvm' len(untrusted_payload)=33
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]: Traceback (most recent call last):
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/api/__init__.py", line 339, in respond
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:     response = await self.mgmt.execute(
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:                ^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:         untrusted_payload=untrusted_payload
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:     )
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:     ^
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/api/admin.py", line 1305, in _vm_create
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:     vm = self.app.add_new_vm(vm_class, **kwargs)
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/app.py", line 1439, in add_new_vm
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:     return self.domains.add(cls(self, None, qid=qid, **kwargs))
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:                             ~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/vm/dispvm.py", line 405, in __init__
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:     self.tags.update(template.tags)
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:     ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/vm/__init__.py", line 176, in update
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:     self.add(elem)
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:     ~~~~~~~~^^^^^^
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/vm/__init__.py", line 186, in add
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:     self.vm.fire_event("domain-tag-add:" + elem, tag=elem)
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:     ~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/events.py", line 201, in fire_event
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:     sync_effects, async_effects = self._fire_event(
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:                                   ~~~~~~~~~~~~~~~~^
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:         event, kwargs, pre_event=pre_event
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:     )
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:     ^
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/events.py", line 170, in _fire_event
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:     effect = func(self, event, **kwargs)
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/ext/gui.py", line 184, in set_guivm_on_created_by
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:     created_by = vm.app.domains[tag.partition("created-by-")[2]]
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:                  ~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/app.py", line 546, in __getitem__
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]:     raise KeyError(key)
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]: KeyError: 'disp-backup-restore'
### KeyError lines: 2
--- Case 2: qvm-run --dispvm on the restored disposable template ---
### 2026-12-14T14:59:47Z $ timeout 600 qvm-run -p --no-gui --dispvm=office-dvm echo ok
@dispvm:office-dvm: Got empty response from qubesd. See journalctl in dom0 for details.
### exit=255
### $ journalctl -u qubesd --since '2026-12-14 14:59:46' | grep -v pam_unix
(1 lines about application menus cut; full log: live/02-stock.log)
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]: ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.vm.CreateDisposable' dest=b'office-dvm' arg=b'' len(untrusted_payload)=0
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]: Traceback (most recent call last):
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/api/__init__.py", line 339, in respond
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:     response = await self.mgmt.execute(
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:                ^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:         untrusted_payload=untrusted_payload
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:     )
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:     ^
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/api/admin.py", line 1344, in create_disposable
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:     dispvm = await qubes.vm.dispvm.DispVM.from_appvm(appvm)
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:              ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/vm/dispvm.py", line 789, in from_appvm
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:     dispvm = await cls.gen_disposable(appvm, preload=preload, **kwargs)
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:              ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/vm/dispvm.py", line 827, in gen_disposable
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:     dispvm = app.add_new_vm(
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:         cls, template=appvm, auto_cleanup=True, **kwargs
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:     )
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/app.py", line 1439, in add_new_vm
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:     return self.domains.add(cls(self, None, qid=qid, **kwargs))
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:                             ~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/vm/dispvm.py", line 405, in __init__
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:     self.tags.update(template.tags)
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:     ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/vm/__init__.py", line 176, in update
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:     self.add(elem)
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:     ~~~~~~~~^^^^^^
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/vm/__init__.py", line 186, in add
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:     self.vm.fire_event("domain-tag-add:" + elem, tag=elem)
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:     ~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/events.py", line 201, in fire_event
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:     sync_effects, async_effects = self._fire_event(
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:                                   ~~~~~~~~~~~~~~~~^
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:         event, kwargs, pre_event=pre_event
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:     )
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:     ^
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/events.py", line 170, in _fire_event
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:     effect = func(self, event, **kwargs)
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/ext/gui.py", line 184, in set_guivm_on_created_by
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:     created_by = vm.app.domains[tag.partition("created-by-")[2]]
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:                  ~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/app.py", line 546, in __getitem__
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]:     raise KeyError(key)
2026-12-14T14:59:47+00:00 dom0 qubesd[2695]: KeyError: 'disp-backup-restore'
(10 lines about application menus cut; full log: live/02-stock.log)
### KeyError lines: 2
--- Case 3: admin.vm.CreateDisposable, tags of the new disposable ---
### 2026-12-14T14:59:55Z $ python3: app.qubesd_call('office-dvm', 'admin.vm.CreateDisposable')
CreateDisposable failed: QubesDaemonAccessError: Got empty response from qubesd. See journalctl in dom0 for details.
### exit=1
### $ journalctl -u qubesd --since '2026-12-14 14:59:54' | grep -v pam_unix
(1 lines about application menus cut; full log: live/02-stock.log)
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]: ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.vm.CreateDisposable' dest=b'office-dvm' arg=b'' len(untrusted_payload)=0
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]: Traceback (most recent call last):
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/api/__init__.py", line 339, in respond
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:     response = await self.mgmt.execute(
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:                ^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:         untrusted_payload=untrusted_payload
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:     )
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:     ^
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/api/admin.py", line 1344, in create_disposable
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:     dispvm = await qubes.vm.dispvm.DispVM.from_appvm(appvm)
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:              ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/vm/dispvm.py", line 789, in from_appvm
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:     dispvm = await cls.gen_disposable(appvm, preload=preload, **kwargs)
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:              ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/vm/dispvm.py", line 827, in gen_disposable
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:     dispvm = app.add_new_vm(
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:         cls, template=appvm, auto_cleanup=True, **kwargs
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:     )
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/app.py", line 1439, in add_new_vm
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:     return self.domains.add(cls(self, None, qid=qid, **kwargs))
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:                             ~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/vm/dispvm.py", line 405, in __init__
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:     self.tags.update(template.tags)
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:     ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/vm/__init__.py", line 176, in update
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:     self.add(elem)
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:     ~~~~~~~~^^^^^^
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/vm/__init__.py", line 186, in add
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:     self.vm.fire_event("domain-tag-add:" + elem, tag=elem)
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:     ~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/events.py", line 201, in fire_event
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:     sync_effects, async_effects = self._fire_event(
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:                                   ~~~~~~~~~~~~~~~~^
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:         event, kwargs, pre_event=pre_event
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:     )
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:     ^
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/events.py", line 170, in _fire_event
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:     effect = func(self, event, **kwargs)
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/ext/gui.py", line 184, in set_guivm_on_created_by
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:     created_by = vm.app.domains[tag.partition("created-by-")[2]]
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:                  ~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/app.py", line 546, in __getitem__
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]:     raise KeyError(key)
2026-12-14T14:59:55+00:00 dom0 qubesd[2695]: KeyError: 'disp-backup-restore'
### KeyError lines: 2
--- Case 4: qvm-tags add created-by-<removed qube> ---
### 2026-12-14T14:59:57Z $ qvm-tags plain list
audiovm-dom0
created-by-dom0
guivm-dom0
### exit=0
### 2026-12-14T14:59:58Z $ qvm-tags plain add created-by-disp-backup-restore
qvm-tags: error: Got empty response from qubesd. See journalctl in dom0 for details.
### exit=1
### 2026-12-14T14:59:58Z $ qvm-tags plain list
audiovm-dom0
created-by-disp-backup-restore
created-by-dom0
guivm-dom0
### exit=0
### $ journalctl -u qubesd --since '2026-12-14 14:59:56' | grep -v pam_unix
(10 lines about application menus cut; full log: live/02-stock.log)
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]: ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.vm.tag.Set' dest=b'plain' arg=b'created-by-disp-backup-restore' len(untrusted_payload)=0
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]: Traceback (most recent call last):
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/api/__init__.py", line 339, in respond
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:     response = await self.mgmt.execute(
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:                ^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:         untrusted_payload=untrusted_payload
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:     )
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:     ^
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/api/admin.py", line 625, in vm_tag_set
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:     self.dest.tags.add(self.arg)
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:     ~~~~~~~~~~~~~~~~~~^^^^^^^^^^
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/vm/__init__.py", line 186, in add
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:     self.vm.fire_event("domain-tag-add:" + elem, tag=elem)
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:     ~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/events.py", line 201, in fire_event
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:     sync_effects, async_effects = self._fire_event(
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:                                   ~~~~~~~~~~~~~~~~^
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:         event, kwargs, pre_event=pre_event
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:     )
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:     ^
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/events.py", line 170, in _fire_event
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:     effect = func(self, event, **kwargs)
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/ext/gui.py", line 184, in set_guivm_on_created_by
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:     created_by = vm.app.domains[tag.partition("created-by-")[2]]
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:                  ~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:   File "/usr/lib/python3.13/site-packages/qubes/app.py", line 546, in __getitem__
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]:     raise KeyError(key)
2026-12-14T14:59:58+00:00 dom0 qubesd[2695]: KeyError: 'disp-backup-restore'
### KeyError lines: 2
--- Keep 1: a creator that exists still passes on its tag and GuiVM ---
### 2026-12-14T15:00:00Z $ qvm-create --class AppVM --template fedora-44-xfce --label red mgmt-gui
### exit=0
### 2026-12-14T15:00:02Z $ qvm-create --class AppVM --template fedora-44-xfce --label red mgmt
### exit=0
### 2026-12-14T15:00:04Z $ qvm-features mgmt tag-created-vm-with propagated-tag
### exit=0
### 2026-12-14T15:00:04Z $ qvm-features mgmt set-created-guivm mgmt-gui
### exit=0
### 2026-12-14T15:00:04Z $ qvm-create --class AppVM --template fedora-44-xfce --label red mgmt-child
### exit=0
### 2026-12-14T15:00:05Z $ qvm-prefs mgmt-child guivm
dom0
### exit=0
### 2026-12-14T15:00:06Z $ qvm-tags mgmt-child add created-by-mgmt
### exit=0
### 2026-12-14T15:00:06Z $ qvm-tags mgmt-child list
audiovm-dom0
created-by-dom0
created-by-mgmt
guivm-mgmt-gui
propagated-tag
### exit=0
### 2026-12-14T15:00:06Z $ qvm-prefs mgmt-child guivm
mgmt-gui
### exit=0
### $ journalctl -u qubesd --since '2026-12-14 14:59:59' | grep -v pam_unix
2026-12-14T15:00:00+00:00 dom0 qubesd[2695]: INFO: vm.mgmt-gui: Creating directory: /var/lib/qubes/appvms/mgmt-gui
(2 lines about application menus cut; full log: live/02-stock.log)
2026-12-14T15:00:02+00:00 dom0 qubesd[2695]: INFO: vm.mgmt: Creating directory: /var/lib/qubes/appvms/mgmt
(2 lines about application menus cut; full log: live/02-stock.log)
2026-12-14T15:00:04+00:00 dom0 qubesd[2695]: INFO: vm.mgmt-child: Creating directory: /var/lib/qubes/appvms/mgmt-child
(3 lines about application menus cut; full log: live/02-stock.log)
2026-12-14T15:00:06+00:00 dom0 qubesd[2695]: WARNING: GUI VM for 'mgmt-child' is not running, queueing menu update
### KeyError lines: 0
--- Keep 2: disposable of a template whose creator exists ---
### 2026-12-14T15:00:08Z $ qvm-create --class AppVM --template fedora-44-xfce --label red mgmt-dvm
### exit=0
### 2026-12-14T15:00:10Z $ qvm-prefs mgmt-dvm template_for_dispvms True
### exit=0
### 2026-12-14T15:00:11Z $ qvm-tags mgmt-dvm add created-by-mgmt
### exit=0
### 2026-12-14T15:00:11Z $ qvm-create --class DispVM --template mgmt-dvm --label red mgmt-disp
### exit=0
### 2026-12-14T15:00:11Z $ qvm-tags mgmt-disp list
audiovm-dom0
created-by-dom0
created-by-mgmt
guivm-mgmt-gui
propagated-tag
### exit=0
### 2026-12-14T15:00:11Z $ qvm-prefs mgmt-disp guivm
mgmt-gui
### exit=0
### $ journalctl -u qubesd --since '2026-12-14 15:00:07' | grep -v pam_unix
2026-12-14T15:00:08+00:00 dom0 qubesd[2695]: INFO: vm.mgmt-dvm: Creating directory: /var/lib/qubes/appvms/mgmt-dvm
(3 lines about application menus cut; full log: live/02-stock.log)
2026-12-14T15:00:11+00:00 dom0 qubesd[2695]: WARNING: GUI VM for 'mgmt-dvm' is not running, queueing menu update
2026-12-14T15:00:11+00:00 dom0 qubesd[2695]: INFO: vm.mgmt-disp: Creating directory: /var/lib/qubes/appvms/mgmt-disp
2026-12-14T15:00:11+00:00 dom0 qubesd[2695]: WARNING: GUI VM for 'mgmt-disp' is not running, queueing menu update
2026-12-14T15:00:11+00:00 dom0 qubesd[2695]: WARNING: GUI VM for 'mgmt-disp' is not running, queueing menu update
2026-12-14T15:00:11+00:00 dom0 qubesd[2695]: WARNING: GUI VM for 'mgmt-disp' is not running, queueing menu update
### KeyError lines: 0
--- Keep 3: ordinary tags, and a disposable of the default disposable template ---
### 2026-12-14T15:00:14Z $ qvm-tags plain add work-tag
### exit=0
### 2026-12-14T15:00:14Z $ qvm-tags plain list
audiovm-dom0
created-by-disp-backup-restore
created-by-dom0
guivm-dom0
work-tag
### exit=0
### 2026-12-14T15:00:14Z $ qvm-tags plain del work-tag
### exit=0
### 2026-12-14T15:00:14Z $ timeout 600 qvm-run -p --no-gui --dispvm=default-dvm echo ok
ok
### exit=0
### $ journalctl -u qubesd --since '2026-12-14 15:00:13' | grep -v pam_unix
2026-12-14T15:00:14+00:00 dom0 qubesd[2695]: INFO: vm.disp7678: Creating directory: /var/lib/qubes/appvms/disp7678
(2 lines about application menus cut; full log: live/02-stock.log)
2026-12-14T15:00:15+00:00 dom0 qubesd[2695]: INFO: vm.disp7678: Starting qube disp7678
2026-12-14T15:00:18+00:00 dom0 qubesd[2695]: INFO: vm.disp7678: Setting Qubes DB info for the qube
2026-12-14T15:00:18+00:00 dom0 qubesd[2695]: INFO: vm.disp7678: Starting Qubes DB
2026-12-14T15:00:18+00:00 dom0 qubesd[2695]: INFO: vm.disp7678: Activating qube
(1 lines about application menus cut; full log: live/02-stock.log)
2026-12-14T15:00:52+00:00 dom0 qubesd[2695]: INFO: vm.disp7678: Removing volume root: qubes_dom0/vm-disp7678-root
2026-12-14T15:00:52+00:00 dom0 qubesd[2695]: INFO: vm.disp7678: Removing volume private: qubes_dom0/vm-disp7678-private
2026-12-14T15:00:52+00:00 dom0 qubesd[2695]: INFO: vm.disp7678: Removing volume volatile: qubes_dom0/vm-disp7678-volatile
2026-12-14T15:00:52+00:00 dom0 qubesd[2695]: INFO: vm.disp7678: Removing volume kernel: 6.18.66-2.fc41
### KeyError lines: 0
### 2026-12-14T15:00:57Z $ qvm-remove -f mgmt-disp
### exit=0
### 2026-12-14T15:00:57Z $ qvm-remove -f mgmt-dvm
### exit=0
### 2026-12-14T15:00:58Z $ qvm-remove -f mgmt-child
### exit=0
### 2026-12-14T15:00:59Z $ qvm-remove -f mgmt
### exit=0
### 2026-12-14T15:01:05Z $ qvm-remove -f mgmt-gui
### exit=0
### $ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep '^<prefix of this run>'
backup-store|AppVM|Running|fedora-44-xfce
office-dvm|AppVM|Halted|fedora-44-xfce
plain|AppVM|Halted|fedora-44-xfce
=== stock done 2026-12-14T15:01:11Z ===
```

</details>

<details><summary>After: qubes-core-dom0 4.3.53 rebuilt with the commit's two guards (package swap, all steps, swap back)</summary>

Raw log: [live/03-rebuilt.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/36a8911223cec98769b63613604ef0ef2423cc33/proofs/QubesOS__qubes-core-admin__created-by-removed-qube/live/03-rebuilt.log)

```
=== INSTALL THE REBUILT PACKAGE ===
### 2026-12-14T15:31:16Z $ rpm -Uvh --oldpackage /root/proof/rpms/qubes-core-dom0-4.3.53-1.pr1025.fc41.noarch.rpm
qubes-core-dom0-4.3.53-1.pr1025.fc41  ########################################
qubes-core-dom0-4.3.53-1.fc41         ########################################
### exit=0
### 2026-12-14T15:31:23Z $ rpm -q qubes-core-dom0
qubes-core-dom0-4.3.53-1.pr1025.fc41.noarch
### exit=0
### 2026-12-14T15:31:23Z $ systemctl restart qubesd
### exit=0
### 2026-12-14T15:31:29Z $ systemctl is-active qubesd qubes-qrexec-policy-daemon
active
active
### exit=0
### 2026-12-14T15:31:29Z $ sha256sum /usr/lib/python3.13/site-packages/qubes/ext/admin.py /usr/lib/python3.13/site-packages/qubes/ext/gui.py /etc/qubes/policy.d/85-admin-backup-restore.policy
8ea9f1dd83d677fbcd783704b4cb85a23ef7ecabb7dd3d6bd8ad19c4c14b4792  /usr/lib/python3.13/site-packages/qubes/ext/admin.py
cd4baa4aeca8c3396f3163f49fc83c7918100b0272d179eb25f9da868534487e  /usr/lib/python3.13/site-packages/qubes/ext/gui.py
6b899b5fe4291ff990ed9077362bcb855db3af9e60e655eaca65f4d539c9d62e  /etc/qubes/policy.d/85-admin-backup-restore.policy
### exit=0
### 2026-12-14T15:31:29Z $ find /etc/qubes/policy.d -name *.rpm*
### exit=0
### identity 2026-12-14T15:31:29Z
### 2026-12-14T15:31:29Z $ hostname
dom0
### exit=0
### 2026-12-14T15:31:29Z $ cat /proc/sys/kernel/random/boot_id
bc0c5942-3438-4f30-a797-90a308f0e0b7
### exit=0
### 2026-12-14T15:31:29Z $ rpm -q qubes-core-dom0 qubes-core-admin-client xen-hypervisor
qubes-core-dom0-4.3.53-1.pr1025.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
xen-hypervisor-4.19.6-7.fc41.x86_64
### exit=0
(1 check of the test system cut; full log: live/03-rebuilt.log)
### 2026-12-14T15:31:29Z $ sha256sum /usr/lib/python3.13/site-packages/qubes/ext/admin.py /usr/lib/python3.13/site-packages/qubes/ext/gui.py /etc/qubes/policy.d/85-admin-backup-restore.policy
8ea9f1dd83d677fbcd783704b4cb85a23ef7ecabb7dd3d6bd8ad19c4c14b4792  /usr/lib/python3.13/site-packages/qubes/ext/admin.py
cd4baa4aeca8c3396f3163f49fc83c7918100b0272d179eb25f9da868534487e  /usr/lib/python3.13/site-packages/qubes/ext/gui.py
6b899b5fe4291ff990ed9077362bcb855db3af9e60e655eaca65f4d539c9d62e  /etc/qubes/policy.d/85-admin-backup-restore.policy
### exit=0
=== RUN: patched (qubes-core-dom0-4.3.53-1.pr1025.fc41.noarch) ===
### 2026-12-14T15:31:29Z $ qvm-tags office-dvm list
audiovm-dom0
created-by-disp-backup-restore
guivm-dom0
keep-me
restored-from-backup-at-2026-12-14
### exit=0
--- Case 1: named disposable from the restored disposable template ---
### 2026-12-14T15:31:33Z $ qvm-create --class DispVM --template office-dvm --label red named-disp
### exit=0
### 2026-12-14T15:31:35Z $ qvm-check named-disp
qvm-check: named-disp: exists
### exit=0
### 2026-12-14T15:31:35Z $ qvm-tags named-disp list
audiovm-dom0
created-by-disp-backup-restore
created-by-dom0
guivm-dom0
keep-me
restored-from-backup-at-2026-12-14
### exit=0
### $ journalctl -u qubesd --since '2026-12-14 15:31:32' | grep -v pam_unix
2026-12-14T15:31:33+00:00 dom0 qubesd[75624]: INFO: vm.named-disp: Creating directory: /var/lib/qubes/appvms/named-disp
(2 lines about application menus cut; full log: live/03-rebuilt.log)
### KeyError lines: 0
### 2026-12-14T15:31:35Z $ qvm-remove -f named-disp
### exit=0
--- Case 2: qvm-run --dispvm on the restored disposable template ---
### 2026-12-14T15:31:46Z $ timeout 600 qvm-run -p --no-gui --dispvm=office-dvm echo ok
ok
### exit=0
### $ journalctl -u qubesd --since '2026-12-14 15:31:45' | grep -v pam_unix
2026-12-14T15:31:46+00:00 dom0 qubesd[75624]: INFO: vm.disp3652: Creating directory: /var/lib/qubes/appvms/disp3652
(2 lines about application menus cut; full log: live/03-rebuilt.log)
2026-12-14T15:31:47+00:00 dom0 qubesd[75624]: INFO: vm.disp3652: Starting qube disp3652
2026-12-14T15:31:52+00:00 dom0 qubesd[75624]: INFO: vm.disp3652: Setting Qubes DB info for the qube
2026-12-14T15:31:52+00:00 dom0 qubesd[75624]: INFO: vm.disp3652: Starting Qubes DB
2026-12-14T15:31:52+00:00 dom0 qubesd[75624]: INFO: vm.disp3652: Activating qube
(1 lines about application menus cut; full log: live/03-rebuilt.log)
2026-12-14T15:32:33+00:00 dom0 qubesd[75624]: INFO: vm.disp3652: Removing volume root: qubes_dom0/vm-disp3652-root
2026-12-14T15:32:33+00:00 dom0 qubesd[75624]: INFO: vm.disp3652: Removing volume private: qubes_dom0/vm-disp3652-private
2026-12-14T15:32:33+00:00 dom0 qubesd[75624]: INFO: vm.disp3652: Removing volume volatile: qubes_dom0/vm-disp3652-volatile
2026-12-14T15:32:33+00:00 dom0 qubesd[75624]: INFO: vm.disp3652: Removing volume kernel: 6.18.66-2.fc41
### KeyError lines: 0
--- Case 3: admin.vm.CreateDisposable, tags of the new disposable ---
### 2026-12-14T15:32:40Z $ python3: app.qubesd_call('office-dvm', 'admin.vm.CreateDisposable')
created disp4125
tags: audiovm-dom0 created-by-disp-backup-restore created-by-dom0 disp-created-by-dom0 guivm-dom0 keep-me restored-from-backup-at-2026-12-14
removed disp4125
### exit=0
### $ journalctl -u qubesd --since '2026-12-14 15:32:39' | grep -v pam_unix
2026-12-14T15:32:40+00:00 dom0 qubesd[75624]: INFO: vm.disp4125: Creating directory: /var/lib/qubes/appvms/disp4125
(3 lines about application menus cut; full log: live/03-rebuilt.log)
2026-12-14T15:32:41+00:00 dom0 qubesd[75624]: INFO: vm.disp4125: Removing volume root: qubes_dom0/vm-disp4125-root
2026-12-14T15:32:41+00:00 dom0 qubesd[75624]: INFO: vm.disp4125: Removing volume private: qubes_dom0/vm-disp4125-private
2026-12-14T15:32:41+00:00 dom0 qubesd[75624]: INFO: vm.disp4125: Removing volume volatile: qubes_dom0/vm-disp4125-volatile
2026-12-14T15:32:41+00:00 dom0 qubesd[75624]: INFO: vm.disp4125: Removing volume kernel: 6.18.66-2.fc41
### KeyError lines: 0
--- Case 4: qvm-tags add created-by-<removed qube> ---
### 2026-12-14T15:32:44Z $ qvm-tags plain list
audiovm-dom0
created-by-dom0
guivm-dom0
### exit=0
### 2026-12-14T15:32:44Z $ qvm-tags plain add created-by-disp-backup-restore
### exit=0
### 2026-12-14T15:32:44Z $ qvm-tags plain list
audiovm-dom0
created-by-disp-backup-restore
created-by-dom0
guivm-dom0
### exit=0
### $ journalctl -u qubesd --since '2026-12-14 15:32:43' | grep -v pam_unix
-- No entries --
### KeyError lines: 0
--- Keep 1: a creator that exists still passes on its tag and GuiVM ---
### 2026-12-14T15:32:46Z $ qvm-create --class AppVM --template fedora-44-xfce --label red mgmt-gui
### exit=0
### 2026-12-14T15:32:48Z $ qvm-create --class AppVM --template fedora-44-xfce --label red mgmt
### exit=0
### 2026-12-14T15:32:51Z $ qvm-features mgmt tag-created-vm-with propagated-tag
### exit=0
### 2026-12-14T15:32:51Z $ qvm-features mgmt set-created-guivm mgmt-gui
### exit=0
### 2026-12-14T15:32:51Z $ qvm-create --class AppVM --template fedora-44-xfce --label red mgmt-child
### exit=0
### 2026-12-14T15:32:52Z $ qvm-prefs mgmt-child guivm
dom0
### exit=0
### 2026-12-14T15:32:52Z $ qvm-tags mgmt-child add created-by-mgmt
### exit=0
### 2026-12-14T15:32:53Z $ qvm-tags mgmt-child list
audiovm-dom0
created-by-dom0
created-by-mgmt
guivm-mgmt-gui
propagated-tag
### exit=0
### 2026-12-14T15:32:53Z $ qvm-prefs mgmt-child guivm
mgmt-gui
### exit=0
### $ journalctl -u qubesd --since '2026-12-14 15:32:45' | grep -v pam_unix
2026-12-14T15:32:47+00:00 dom0 qubesd[75624]: INFO: vm.mgmt-gui: Creating directory: /var/lib/qubes/appvms/mgmt-gui
(2 lines about application menus cut; full log: live/03-rebuilt.log)
2026-12-14T15:32:48+00:00 dom0 qubesd[75624]: INFO: vm.mgmt: Creating directory: /var/lib/qubes/appvms/mgmt
(2 lines about application menus cut; full log: live/03-rebuilt.log)
2026-12-14T15:32:51+00:00 dom0 qubesd[75624]: INFO: vm.mgmt-child: Creating directory: /var/lib/qubes/appvms/mgmt-child
(3 lines about application menus cut; full log: live/03-rebuilt.log)
2026-12-14T15:32:53+00:00 dom0 qubesd[75624]: WARNING: GUI VM for 'mgmt-child' is not running, queueing menu update
### KeyError lines: 0
--- Keep 2: disposable of a template whose creator exists ---
### 2026-12-14T15:32:55Z $ qvm-create --class AppVM --template fedora-44-xfce --label red mgmt-dvm
### exit=0
### 2026-12-14T15:32:57Z $ qvm-prefs mgmt-dvm template_for_dispvms True
### exit=0
### 2026-12-14T15:32:57Z $ qvm-tags mgmt-dvm add created-by-mgmt
### exit=0
### 2026-12-14T15:32:57Z $ qvm-create --class DispVM --template mgmt-dvm --label red mgmt-disp
### exit=0
### 2026-12-14T15:32:58Z $ qvm-tags mgmt-disp list
audiovm-dom0
created-by-dom0
created-by-mgmt
guivm-mgmt-gui
propagated-tag
### exit=0
### 2026-12-14T15:32:58Z $ qvm-prefs mgmt-disp guivm
mgmt-gui
### exit=0
### $ journalctl -u qubesd --since '2026-12-14 15:32:54' | grep -v pam_unix
2026-12-14T15:32:55+00:00 dom0 qubesd[75624]: INFO: vm.mgmt-dvm: Creating directory: /var/lib/qubes/appvms/mgmt-dvm
(3 lines about application menus cut; full log: live/03-rebuilt.log)
2026-12-14T15:32:57+00:00 dom0 qubesd[75624]: WARNING: GUI VM for 'mgmt-dvm' is not running, queueing menu update
2026-12-14T15:32:58+00:00 dom0 qubesd[75624]: INFO: vm.mgmt-disp: Creating directory: /var/lib/qubes/appvms/mgmt-disp
2026-12-14T15:32:58+00:00 dom0 qubesd[75624]: WARNING: GUI VM for 'mgmt-disp' is not running, queueing menu update
2026-12-14T15:32:58+00:00 dom0 qubesd[75624]: WARNING: GUI VM for 'mgmt-disp' is not running, queueing menu update
2026-12-14T15:32:58+00:00 dom0 qubesd[75624]: WARNING: GUI VM for 'mgmt-disp' is not running, queueing menu update
### KeyError lines: 0
--- Keep 3: ordinary tags, and a disposable of the default disposable template ---
### 2026-12-14T15:33:00Z $ qvm-tags plain add work-tag
### exit=0
### 2026-12-14T15:33:00Z $ qvm-tags plain list
audiovm-dom0
created-by-disp-backup-restore
created-by-dom0
guivm-dom0
work-tag
### exit=0
### 2026-12-14T15:33:01Z $ qvm-tags plain del work-tag
### exit=0
### 2026-12-14T15:33:01Z $ timeout 600 qvm-run -p --no-gui --dispvm=default-dvm echo ok
ok
### exit=0
### $ journalctl -u qubesd --since '2026-12-14 15:32:59' | grep -v pam_unix
2026-12-14T15:33:01+00:00 dom0 qubesd[75624]: INFO: vm.disp9626: Creating directory: /var/lib/qubes/appvms/disp9626
(2 lines about application menus cut; full log: live/03-rebuilt.log)
2026-12-14T15:33:02+00:00 dom0 qubesd[75624]: INFO: vm.disp9626: Starting qube disp9626
2026-12-14T15:33:04+00:00 dom0 qubesd[75624]: INFO: vm.disp9626: Setting Qubes DB info for the qube
2026-12-14T15:33:04+00:00 dom0 qubesd[75624]: INFO: vm.disp9626: Starting Qubes DB
2026-12-14T15:33:04+00:00 dom0 qubesd[75624]: INFO: vm.disp9626: Activating qube
(1 lines about application menus cut; full log: live/03-rebuilt.log)
2026-12-14T15:33:44+00:00 dom0 qubesd[75624]: INFO: vm.disp9626: Removing volume root: qubes_dom0/vm-disp9626-root
2026-12-14T15:33:44+00:00 dom0 qubesd[75624]: INFO: vm.disp9626: Removing volume private: qubes_dom0/vm-disp9626-private
2026-12-14T15:33:44+00:00 dom0 qubesd[75624]: INFO: vm.disp9626: Removing volume volatile: qubes_dom0/vm-disp9626-volatile
2026-12-14T15:33:44+00:00 dom0 qubesd[75624]: INFO: vm.disp9626: Removing volume kernel: 6.18.66-2.fc41
### KeyError lines: 0
### 2026-12-14T15:33:50Z $ qvm-remove -f mgmt-disp
### exit=0
### 2026-12-14T15:33:50Z $ qvm-remove -f mgmt-dvm
### exit=0
### 2026-12-14T15:33:51Z $ qvm-remove -f mgmt-child
### exit=0
### 2026-12-14T15:33:52Z $ qvm-remove -f mgmt
### exit=0
### 2026-12-14T15:34:00Z $ qvm-remove -f mgmt-gui
### exit=0
### $ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep '^<prefix of this run>'
backup-store|AppVM|Running|fedora-44-xfce
office-dvm|AppVM|Halted|fedora-44-xfce
plain|AppVM|Halted|fedora-44-xfce
=== patched done 2026-12-14T15:34:09Z ===
=== PUT THE STOCK PACKAGE BACK ===
### 2026-12-14T15:34:09Z $ rpm -Uvh --oldpackage /root/proof/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
qubes-core-dom0-4.3.53-1.fc41         ########################################
qubes-core-dom0-4.3.53-1.pr1025.fc41  ########################################
### exit=0
### 2026-12-14T15:34:15Z $ rpm -q qubes-core-dom0
qubes-core-dom0-4.3.53-1.fc41.noarch
### exit=0
### 2026-12-14T15:34:15Z $ systemctl restart qubesd
### exit=0
### 2026-12-14T15:34:21Z $ systemctl is-active qubesd qubes-qrexec-policy-daemon
active
active
### exit=0
### 2026-12-14T15:34:21Z $ sha256sum /usr/lib/python3.13/site-packages/qubes/ext/admin.py /usr/lib/python3.13/site-packages/qubes/ext/gui.py /etc/qubes/policy.d/85-admin-backup-restore.policy
c5ddf2ec5cd47f2cc7fe29cea0959e55ade515279d6a22af35899ae069c6d2e6  /usr/lib/python3.13/site-packages/qubes/ext/admin.py
fa23a879509022a45dc42c176240feba84ff47f0d04d98136e69a10a665c5315  /usr/lib/python3.13/site-packages/qubes/ext/gui.py
6b899b5fe4291ff990ed9077362bcb855db3af9e60e655eaca65f4d539c9d62e  /etc/qubes/policy.d/85-admin-backup-restore.policy
### exit=0
### 2026-12-14T15:34:22Z $ find /etc/qubes/policy.d -name *.rpm*
### exit=0
### 2026-12-14T15:34:22Z $ rpm -V qubes-core-dom0
.M.......    /var/run/qubes
### exit=1
(7 lines of test-system bookkeeping cut; full log: live/03-rebuilt.log)
```

</details>

<details><summary>Stock package again</summary>

Raw log: [live/04-stock-again.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/36a8911223cec98769b63613604ef0ef2423cc33/proofs/QubesOS__qubes-core-admin__created-by-removed-qube/live/04-stock-again.log)

```
=== RUN: stock-again (qubes-core-dom0-4.3.53-1.fc41.noarch) ===
### 2026-12-14T15:34:22Z $ qvm-tags office-dvm list
audiovm-dom0
created-by-disp-backup-restore
guivm-dom0
keep-me
restored-from-backup-at-2026-12-14
### exit=0
--- Case 1: named disposable from the restored disposable template ---
### 2026-12-14T15:34:26Z $ qvm-create --class DispVM --template office-dvm --label red named-disp
app: Error creating VM: Got empty response from qubesd. See journalctl in dom0 for details.
### exit=1
### 2026-12-14T15:34:26Z $ qvm-check named-disp
qvm-check: named-disp: non-existent!
### exit=1
### 2026-12-14T15:34:26Z $ qvm-tags named-disp list
usage: qvm-tags [--verbose] [--quiet] [--help] [--version]
                VMNAME {list,ls,l,add,a,set,del,d,unset,u} ...
qvm-tags: error: no such domain: 'named-disp'
### exit=2
### $ journalctl -u qubesd --since '2026-12-14 15:34:25' | grep -v pam_unix
(1 lines about application menus cut; full log: live/04-stock-again.log)
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]: ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.vm.Create.DispVM' dest=b'dom0' arg=b'office-dvm' len(untrusted_payload)=33
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]: Traceback (most recent call last):
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/api/__init__.py", line 339, in respond
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:     response = await self.mgmt.execute(
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:                ^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:         untrusted_payload=untrusted_payload
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:     )
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:     ^
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/api/admin.py", line 1305, in _vm_create
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:     vm = self.app.add_new_vm(vm_class, **kwargs)
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/app.py", line 1439, in add_new_vm
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:     return self.domains.add(cls(self, None, qid=qid, **kwargs))
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:                             ~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/vm/dispvm.py", line 405, in __init__
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:     self.tags.update(template.tags)
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:     ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/vm/__init__.py", line 176, in update
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:     self.add(elem)
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:     ~~~~~~~~^^^^^^
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/vm/__init__.py", line 186, in add
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:     self.vm.fire_event("domain-tag-add:" + elem, tag=elem)
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:     ~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/events.py", line 201, in fire_event
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:     sync_effects, async_effects = self._fire_event(
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:                                   ~~~~~~~~~~~~~~~~^
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:         event, kwargs, pre_event=pre_event
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:     )
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:     ^
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/events.py", line 170, in _fire_event
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:     effect = func(self, event, **kwargs)
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/ext/gui.py", line 184, in set_guivm_on_created_by
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:     created_by = vm.app.domains[tag.partition("created-by-")[2]]
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:                  ~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/app.py", line 546, in __getitem__
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]:     raise KeyError(key)
2026-12-14T15:34:26+00:00 dom0 qubesd[84070]: KeyError: 'disp-backup-restore'
### KeyError lines: 2
--- Case 2: qvm-run --dispvm on the restored disposable template ---
### 2026-12-14T15:34:29Z $ timeout 600 qvm-run -p --no-gui --dispvm=office-dvm echo ok
@dispvm:office-dvm: Got empty response from qubesd. See journalctl in dom0 for details.
### exit=255
### $ journalctl -u qubesd --since '2026-12-14 15:34:28' | grep -v pam_unix
(1 lines about application menus cut; full log: live/04-stock-again.log)
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]: ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.vm.CreateDisposable' dest=b'office-dvm' arg=b'' len(untrusted_payload)=0
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]: Traceback (most recent call last):
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/api/__init__.py", line 339, in respond
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:     response = await self.mgmt.execute(
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:                ^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:         untrusted_payload=untrusted_payload
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:     )
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:     ^
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/api/admin.py", line 1344, in create_disposable
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:     dispvm = await qubes.vm.dispvm.DispVM.from_appvm(appvm)
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:              ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/vm/dispvm.py", line 789, in from_appvm
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:     dispvm = await cls.gen_disposable(appvm, preload=preload, **kwargs)
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:              ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/vm/dispvm.py", line 827, in gen_disposable
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:     dispvm = app.add_new_vm(
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:         cls, template=appvm, auto_cleanup=True, **kwargs
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:     )
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/app.py", line 1439, in add_new_vm
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:     return self.domains.add(cls(self, None, qid=qid, **kwargs))
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:                             ~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/vm/dispvm.py", line 405, in __init__
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:     self.tags.update(template.tags)
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:     ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/vm/__init__.py", line 176, in update
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:     self.add(elem)
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:     ~~~~~~~~^^^^^^
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/vm/__init__.py", line 186, in add
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:     self.vm.fire_event("domain-tag-add:" + elem, tag=elem)
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:     ~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/events.py", line 201, in fire_event
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:     sync_effects, async_effects = self._fire_event(
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:                                   ~~~~~~~~~~~~~~~~^
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:         event, kwargs, pre_event=pre_event
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:     )
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:     ^
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/events.py", line 170, in _fire_event
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:     effect = func(self, event, **kwargs)
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/ext/gui.py", line 184, in set_guivm_on_created_by
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:     created_by = vm.app.domains[tag.partition("created-by-")[2]]
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:                  ~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/app.py", line 546, in __getitem__
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]:     raise KeyError(key)
2026-12-14T15:34:29+00:00 dom0 qubesd[84070]: KeyError: 'disp-backup-restore'
(10 lines about application menus cut; full log: live/04-stock-again.log)
### KeyError lines: 2
--- Case 3: admin.vm.CreateDisposable, tags of the new disposable ---
### 2026-12-14T15:34:36Z $ python3: app.qubesd_call('office-dvm', 'admin.vm.CreateDisposable')
CreateDisposable failed: QubesDaemonAccessError: Got empty response from qubesd. See journalctl in dom0 for details.
### exit=1
### $ journalctl -u qubesd --since '2026-12-14 15:34:35' | grep -v pam_unix
(1 lines about application menus cut; full log: live/04-stock-again.log)
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]: ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.vm.CreateDisposable' dest=b'office-dvm' arg=b'' len(untrusted_payload)=0
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]: Traceback (most recent call last):
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/api/__init__.py", line 339, in respond
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:     response = await self.mgmt.execute(
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:                ^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:         untrusted_payload=untrusted_payload
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:     )
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:     ^
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/api/admin.py", line 1344, in create_disposable
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:     dispvm = await qubes.vm.dispvm.DispVM.from_appvm(appvm)
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:              ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/vm/dispvm.py", line 789, in from_appvm
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:     dispvm = await cls.gen_disposable(appvm, preload=preload, **kwargs)
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:              ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/vm/dispvm.py", line 827, in gen_disposable
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:     dispvm = app.add_new_vm(
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:         cls, template=appvm, auto_cleanup=True, **kwargs
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:     )
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/app.py", line 1439, in add_new_vm
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:     return self.domains.add(cls(self, None, qid=qid, **kwargs))
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:                             ~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/vm/dispvm.py", line 405, in __init__
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:     self.tags.update(template.tags)
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:     ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/vm/__init__.py", line 176, in update
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:     self.add(elem)
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:     ~~~~~~~~^^^^^^
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/vm/__init__.py", line 186, in add
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:     self.vm.fire_event("domain-tag-add:" + elem, tag=elem)
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:     ~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/events.py", line 201, in fire_event
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:     sync_effects, async_effects = self._fire_event(
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:                                   ~~~~~~~~~~~~~~~~^
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:         event, kwargs, pre_event=pre_event
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:     )
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:     ^
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/events.py", line 170, in _fire_event
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:     effect = func(self, event, **kwargs)
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/ext/gui.py", line 184, in set_guivm_on_created_by
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:     created_by = vm.app.domains[tag.partition("created-by-")[2]]
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:                  ~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/app.py", line 546, in __getitem__
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]:     raise KeyError(key)
2026-12-14T15:34:37+00:00 dom0 qubesd[84070]: KeyError: 'disp-backup-restore'
### KeyError lines: 2
--- Case 4: qvm-tags add created-by-<removed qube> ---
### 2026-12-14T15:34:39Z $ qvm-tags plain list
audiovm-dom0
created-by-dom0
guivm-dom0
### exit=0
### 2026-12-14T15:34:39Z $ qvm-tags plain add created-by-disp-backup-restore
qvm-tags: error: Got empty response from qubesd. See journalctl in dom0 for details.
### exit=1
### 2026-12-14T15:34:39Z $ qvm-tags plain list
audiovm-dom0
created-by-disp-backup-restore
created-by-dom0
guivm-dom0
### exit=0
### $ journalctl -u qubesd --since '2026-12-14 15:34:38' | grep -v pam_unix
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]: ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.vm.tag.Set' dest=b'plain' arg=b'created-by-disp-backup-restore' len(untrusted_payload)=0
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]: Traceback (most recent call last):
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/api/__init__.py", line 339, in respond
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:     response = await self.mgmt.execute(
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:                ^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:         untrusted_payload=untrusted_payload
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:     )
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:     ^
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/api/admin.py", line 625, in vm_tag_set
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:     self.dest.tags.add(self.arg)
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:     ~~~~~~~~~~~~~~~~~~^^^^^^^^^^
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/vm/__init__.py", line 186, in add
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:     self.vm.fire_event("domain-tag-add:" + elem, tag=elem)
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:     ~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/events.py", line 201, in fire_event
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:     sync_effects, async_effects = self._fire_event(
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:                                   ~~~~~~~~~~~~~~~~^
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:         event, kwargs, pre_event=pre_event
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:     )
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:     ^
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/events.py", line 170, in _fire_event
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:     effect = func(self, event, **kwargs)
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/ext/gui.py", line 184, in set_guivm_on_created_by
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:     created_by = vm.app.domains[tag.partition("created-by-")[2]]
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:                  ~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:   File "/usr/lib/python3.13/site-packages/qubes/app.py", line 546, in __getitem__
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]:     raise KeyError(key)
2026-12-14T15:34:39+00:00 dom0 qubesd[84070]: KeyError: 'disp-backup-restore'
### KeyError lines: 2
### $ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep '^<prefix of this run>'
backup-store|AppVM|Running|fedora-44-xfce
office-dvm|AppVM|Halted|fedora-44-xfce
plain|AppVM|Halted|fedora-44-xfce
=== stock-again done 2026-12-14T15:34:40Z ===
```

</details>

<details><summary>Unit tests in a Fedora 41 container with the code of main, of the commit and with each guard taken out, then black, pylint, mypy and four unit test modules</summary>

Raw logs: [unit/](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/36a8911223cec98769b63613604ef0ef2423cc33/proofs/QubesOS__qubes-core-admin__created-by-removed-qube/unit)

```
### 2026-12-14T19:28:49Z commit 0d9fbc20c210b57359aa05e9193cc815bc16ff1b tree 5faa45102323a06f4dcb519afae1453f47b8c6f8, base a9419362d5b9acfb72f855c8037f8d7323180505
=== arm: main's code with the new tests ===
### files that differ from the commit: qubes/ext/admin.py qubes/ext/gui.py 
### ./run-tests qubes/tests/api_admin.py -k 'test_563_tag_set_created_by_removed_vm or test_644_vm_create_disposable_creator_removed'
losetup: /tmp/tmp.SLeJmKOwdv: failed to set up loop device: No such file or directory
E           KeyError: 'removed'
E           KeyError: 'test-vm2'
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_563_tag_set_created_by_removed_vm
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_644_vm_create_disposable_creator_removed
2 failed, 304 deselected, 1 warning in 1.39s
### exit 1
=== arm: the commit ===
### files that differ from the commit: 
### ./run-tests qubes/tests/api_admin.py -k 'test_563_tag_set_created_by_removed_vm or test_644_vm_create_disposable_creator_removed'
losetup: /tmp/tmp.DwFDF2aKf9: failed to set up loop device: No such file or directory
2 passed, 304 deselected, 1 warning in 0.54s
### exit 0
=== arm: the commit without the guard in qubes/ext/admin.py ===
### files that differ from the commit: qubes/ext/admin.py 
### ./run-tests qubes/tests/api_admin.py -k 'test_563_tag_set_created_by_removed_vm or test_644_vm_create_disposable_creator_removed'
losetup: /tmp/tmp.KSi7LAqMzn: failed to set up loop device: No such file or directory
E           KeyError: 'removed'
E           KeyError: 'test-vm2'
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_563_tag_set_created_by_removed_vm
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_644_vm_create_disposable_creator_removed
2 failed, 304 deselected, 1 warning in 1.30s
### exit 1
=== arm: the commit without the guard in qubes/ext/gui.py ===
### files that differ from the commit: qubes/ext/gui.py 
### ./run-tests qubes/tests/api_admin.py -k 'test_563_tag_set_created_by_removed_vm or test_644_vm_create_disposable_creator_removed'
losetup: /tmp/tmp.OTpfPQNvK7: failed to set up loop device: No such file or directory
E           KeyError: 'removed'
E           KeyError: 'test-vm2'
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_563_tag_set_created_by_removed_vm
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_644_vm_create_disposable_creator_removed
2 failed, 304 deselected, 1 warning in 1.43s
### exit 1
### 2026-12-14T18:10:51Z main: commit a9419362d5b9acfb72f855c8037f8d7323180505 tree 34616caaf50120896f5007a10897cebe09fd6af0
### black -l80 --check --extend-exclude artifacts/ qubes  (python -m black, 26.12.0 (compiled: yes))
All done! ✨ 🍰 ✨
134 files would be left unchanged.
### black exit 0
### python3 -m pylint qubes  (pylint 4.2.0)
Your code has been rated at 10.00/10
### pylint exit 0
### mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes  (mypy 1.16.0 (compiled: no))
Success: no issues found in 63 source files
### mypy exit 0
### ./run-tests qubes/tests/api_admin.py qubes/tests/ext_admin.py qubes/tests/ext_gui.py qubes/tests/backup.py
losetup: /tmp/tmp.DRWEjcE781: failed to set up loop device: No such file or directory
328 passed, 5 skipped, 1 warning in 40.28s
### run-tests exit 0 2026-12-14T18:12:09Z
### 2026-12-14T19:27:33Z revision of #1025: commit 0d9fbc20c210b57359aa05e9193cc815bc16ff1b tree 5faa45102323a06f4dcb519afae1453f47b8c6f8
### black -l80 --check --extend-exclude artifacts/ qubes  (python -m black, 26.12.0 (compiled: yes))
All done! ✨ 🍰 ✨
134 files would be left unchanged.
### black exit 0
### python3 -m pylint qubes  (pylint 4.2.0)
Your code has been rated at 10.00/10
### pylint exit 0
### mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes  (mypy 1.16.0 (compiled: no))
Success: no issues found in 63 source files
### mypy exit 0
### ./run-tests qubes/tests/api_admin.py qubes/tests/ext_admin.py qubes/tests/ext_gui.py qubes/tests/backup.py
losetup: /tmp/tmp.2nt0OyggI6: failed to set up loop device: No such file or directory
330 passed, 5 skipped, 1 warning in 39.50s
### run-tests exit 0 2026-12-14T19:28:49Z
```

</details>

Fixes QubesOS/qubes-issues#8618
Fixes QubesOS/qubes-issues#9963
Fixes QubesOS/qubes-issues#9256

Models used: patch and verification by Claude Fable 5.2, review by GPT 6.3 Astra, Claude Opus 5.5, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5. The first version's patch and verification were by Claude Opus 5.5, its review isn't recorded, and its text was by Gemini 4 Carbon and an unknown model.

Written with AI assistance.
