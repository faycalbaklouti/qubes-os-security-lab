After "Apply Changes", Global Config shows the old value again for three settings although the new value was saved: the "Dom0 update proxy", the "check for updates" exceptions when there were none before, and the two memory fields. For the exceptions and the memory fields, the next Apply on the same page also undoes the change.

The first two are QubesOS/qubes-issues#8753. It was closed in July as probably fixed in 4.3 or by #319, but it still happens with 4.3.26 on Qubes OS 4.3.2, and the code is the same on `main`.

The page is reset to its initial values after every save, so a handler has to record what it saved as the new initial value. These three didn't; this adds that line to each.

| Case | 4.3.26-1 | With this change | 4.3.26-1 again |
|---|---|---|---|
| Change "Dom0 update proxy" to `sys-net`, Apply. | `qubes-prefs updatevm` is `sys-net`, the list shows `sys-firewall` | the list shows `sys-net` | as before |
| No exception yet. Tick "except the following qubes", add a qube, Apply, then Apply again. | The box unticks itself and the list is hidden. The second Apply removes the exception. | The box stays ticked and the exception is kept. | as before |
| Set "Minimum qube memory" to 250, Apply. Then change the dom0 field, Apply. | The field shows 190 again. The second Apply writes 190 back. | The field shows 250 and the file keeps 250. | as before |

The update proxy after `sys-net` was applied, before and after:

![4.3.26-1: sys-net was applied, the list shows sys-firewall](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-desktop-linux-manager__global-config-values-after-apply-8753/shots/1-official-update-proxy.png)

![With this change: the list shows sys-net](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-desktop-linux-manager__global-config-values-after-apply-8753/shots/2-with-the-commit-update-proxy.png)

The exceptions after the first Apply, before and after (the red notice is about a policy file of the test system):

![4.3.26-1: the box is unticked and the list is hidden](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-desktop-linux-manager__global-config-values-after-apply-8753/shots/1-official-exceptions.png)

![With this change: the box is ticked and the qube is listed](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-desktop-linux-manager__global-config-values-after-apply-8753/shots/2-with-the-commit-exceptions.png)

Tested on Qubes OS 4.3.2 in a nested lab with the official 4.3.26-1 package, a build of `v4.3.26` plus this commit made from the package's spec file, and the official package again. Adding an exception next to existing ones, removing one, and "Reset" after an Apply work with the change; Reset now goes back to the applied value instead of the one from before the Apply. The three tests fail on `main` without the fix, pass with it, and fail again with the fix reverted; the full suite goes from 355 to 356 passed on `main` and from 301 to 302 on `release4.3`, where the commit cherry-picks cleanly. The memory test couldn't see the problem before: its mock handed out its own dictionary, so the "initial" values changed with every save; it returns a copy now. The branch merges cleanly with #345, which changes the same function. Logs, screenshots, scripts and package checks: [README.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs/QubesOS__qubes-desktop-linux-manager__global-config-values-after-apply-8753/README.md)

Not tested: `main` on a live system (it needs a newer core-admin-client than 4.3.2 has; the change to the two source files is the same patch on the tag), and pointer or keyboard input: a script set the fields and pressed the tool's own buttons.

Fixes QubesOS/qubes-issues#8753

<details><summary>Official qubes-desktop-linux-manager 4.3.26-1</summary>

```
## host: dom0 boot_id=c9003412-a75d-4e74-b4a9-3f31cef0422d 2026-12-14T06:26:36Z
qubes-desktop-linux-manager-4.3.26-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
/etc/qubes/qmemman.conf: qubes-core-dom0-4.3.53-1.fc41.noarch, root:qubes 664, sha256 e4c5ac91428e20c5 (as installed)

=== updatevm: change the dom0 update qube and Apply
$ t04.py updatevm stock1    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/basics_handler.py sha256=71ab8018f3814f6d
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/updates_handler.py sha256=5a4cb99a5ccb4a1e
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/global_config.py sha256=f192c7094570e1d3
  qubes-prefs updatevm at start: sys-firewall; combo shows: sys-firewall
  selected sys-net; page reports unsaved: 'dom0 Update Proxy'
  Apply -> save_page() returned True
  qubes-prefs updatevm after Apply: sys-net; combo shows: sys-firewall
  page reports unsaved: ''
  [full-screen screenshot] stock1-updatevm-1-after-apply.png
  driver finished
  (driver exit 0)
  (updatevm restored to sys-firewall)

=== checker-exceptions-none: no 'check for updates' exception exists at start; add one and Apply, then Apply again (qubes-issues#8753)
  lab-only: service.qubes-update-check was set for [sys-net sys-usb ]; unset for this scenario and put back afterwards
$ t04.py checker-exceptions stock1-none    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/basics_handler.py sha256=71ab8018f3814f6d
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/updates_handler.py sha256=5a4cb99a5ccb4a1e
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/global_config.py sha256=f192c7094570e1d3
  default 'check for updates' is enabled: True
  at start: 'except the following qubes' ticked=False, list visible=False, qubes in the list=[]
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): None; page reports unsaved: ''
  ticked it and added e2e-u14-c: 'except the following qubes' ticked=True, list visible=True, qubes in the list=['e2e-u14-c']
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): None; page reports unsaved: "Qubes selected for unusual 'check for updates' behaviors"
  Apply -> save_page() returned True
  right after Apply: 'except the following qubes' ticked=False, list visible=False, qubes in the list=['e2e-u14-c']
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): ''; page reports unsaved: "Qubes selected for unusual 'check for updates' behaviors"
  [full-screen screenshot] stock1-none-checker-exceptions-1-after-apply.png
  Apply again, nothing touched -> save_page() returned True
  after the second Apply: 'except the following qubes' ticked=False, list visible=False, qubes in the list=[]
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): None; page reports unsaved: ''
  driver finished
  (driver exit 0)
$ qvm-features e2e-u14-c service.qubes-update-check
  service.qubes-update-check put back for [sys-net="" sys-usb="" ]

=== checker-exceptions: add a 'check for updates' exception and Apply, then Apply again (qubes-issues#8753)
$ t04.py checker-exceptions stock1    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/basics_handler.py sha256=71ab8018f3814f6d
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/updates_handler.py sha256=5a4cb99a5ccb4a1e
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/global_config.py sha256=f192c7094570e1d3
  default 'check for updates' is enabled: True
  at start: 'except the following qubes' ticked=True, list visible=True, qubes in the list=['sys-net', 'sys-usb']
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): None; page reports unsaved: ''
  ticked it and added e2e-u14-c: 'except the following qubes' ticked=True, list visible=True, qubes in the list=['e2e-u14-c', 'sys-net', 'sys-usb']
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): None; page reports unsaved: "Qubes selected for unusual 'check for updates' behaviors"
  Apply -> save_page() returned True
  right after Apply: 'except the following qubes' ticked=True, list visible=True, qubes in the list=['e2e-u14-c', 'sys-net', 'sys-usb']
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): ''; page reports unsaved: ''
  [full-screen screenshot] stock1-checker-exceptions-1-after-apply.png
  Apply again, nothing touched -> save_page() returned True
  after the second Apply: 'except the following qubes' ticked=True, list visible=True, qubes in the list=['e2e-u14-c', 'sys-net', 'sys-usb']
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): ''; page reports unsaved: ''
  driver finished
  (driver exit 0)
$ qvm-features e2e-u14-c service.qubes-update-check
  

=== checker-remove: remove an existing 'check for updates' exception and Apply (normal use)
$ qvm-features e2e-u14-c service.qubes-update-check 
$ t04.py checker-remove stock1    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/basics_handler.py sha256=71ab8018f3814f6d
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/updates_handler.py sha256=5a4cb99a5ccb4a1e
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/global_config.py sha256=f192c7094570e1d3
  at start: qubes in the exception list=['e2e-u14-c', 'sys-net', 'sys-usb']; service.qubes-update-check of e2e-u14-c: ''
  removed e2e-u14-c from the list: ['sys-net', 'sys-usb']; page reports unsaved: "Qubes selected for unusual 'check for updates' behaviors"
  Apply -> save_page() returned True
  after Apply: qubes in the exception list=['sys-net', 'sys-usb']; service.qubes-update-check of e2e-u14-c (fresh read from qubesd): None; page reports unsaved: ''
  driver finished
  (driver exit 0)
$ qvm-features e2e-u14-c | grep -c service.qubes-update-check
  0

=== mem: shipped qmemman.conf; change the memory fields in Global Config and Apply
$ t04.py mem stock1    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/basics_handler.py sha256=71ab8018f3814f6d
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/updates_handler.py sha256=5a4cb99a5ccb4a1e
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/global_config.py sha256=f192c7094570e1d3
  /etc/qubes/qmemman.conf at start: ['[global]', 'vm-min-mem = 200M', 'dom0-mem-boost = 350M', 'cache-margin-factor = 1.3', 'log-level = 30']
      parses OK
  spin buttons (min qube memory, dom0 boost) at start: (190, 333)
  set min qube memory to 250; page reports unsaved: 'Qube memory settings'
  Apply -> save_page() returned True
  /etc/qubes/qmemman.conf after the first Apply: ['[global]', 'vm-min-mem = 250MiB', 'dom0-mem-boost = 333MiB', 'cache-margin-factor = 1.3', 'log-level = 30']
      parses OK
  spin buttons right after Apply: (190, 333)
  page reports unsaved: ''
  [full-screen screenshot] stock1-mem-1-after-first-apply.png
  set dom0 boost to 400 (min qube memory field untouched, shows 190)
  Apply -> save_page() returned True
  /etc/qubes/qmemman.conf after the second Apply: ['[global]', 'vm-min-mem = 190MiB', 'dom0-mem-boost = 400MiB', 'cache-margin-factor = 1.3', 'log-level = 30']
      parses OK
  spin buttons right after Apply: (190, 333)
  driver finished
  (driver exit 0)
$ grep -n ^vm-min-mem\|^dom0-mem-boost /etc/qubes/qmemman.conf
  5:vm-min-mem = 190MiB
  9:dom0-mem-boost = 400MiB

=== updatevm-reset: change the dom0 update qube, Apply; pick another qube, press Reset (normal use)
$ t04.py updatevm-reset stock1    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/basics_handler.py sha256=71ab8018f3814f6d
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/updates_handler.py sha256=5a4cb99a5ccb4a1e
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/global_config.py sha256=f192c7094570e1d3
  qubes-prefs updatevm at start: sys-firewall; combo shows: sys-firewall
  selected sys-net; Apply -> save_page() returned True
  qubes-prefs updatevm after Apply: sys-net; combo shows: sys-firewall
  selected sys-firewall without saving; page reports unsaved: ''
  pressed Reset: combo shows: sys-firewall; qubes-prefs updatevm: sys-net; page reports unsaved: ''
  driver finished
  (driver exit 0)
  (updatevm restored to sys-firewall)
  (/etc/qubes/qmemman.conf restored: sha256 e4c5ac91428e20c5, root:qubes 664)
```

</details>

<details><summary>4.3.26 plus this commit</summary>

```
## host: dom0 boot_id=c9003412-a75d-4e74-b4a9-3f31cef0422d 2026-12-14T06:35:45Z
qubes-desktop-linux-manager-4.3.26-1.0.u14r2pr.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
/etc/qubes/qmemman.conf: qubes-core-dom0-4.3.53-1.fc41.noarch, root:qubes 664, sha256 e4c5ac91428e20c5 (as installed)

=== updatevm: change the dom0 update qube and Apply
$ t04.py updatevm pr    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/basics_handler.py sha256=1d22e0a4fe592e0f
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/updates_handler.py sha256=937eb4cfd6c2a567
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/global_config.py sha256=f192c7094570e1d3
  qubes-prefs updatevm at start: sys-firewall; combo shows: sys-firewall
  selected sys-net; page reports unsaved: 'dom0 Update Proxy'
  Apply -> save_page() returned True
  qubes-prefs updatevm after Apply: sys-net; combo shows: sys-net
  page reports unsaved: ''
  [full-screen screenshot] pr-updatevm-1-after-apply.png
  driver finished
  (driver exit 0)
  (updatevm restored to sys-firewall)

=== checker-exceptions-none: no 'check for updates' exception exists at start; add one and Apply, then Apply again (qubes-issues#8753)
  lab-only: service.qubes-update-check was set for [sys-net sys-usb ]; unset for this scenario and put back afterwards
$ t04.py checker-exceptions pr-none    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/basics_handler.py sha256=1d22e0a4fe592e0f
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/updates_handler.py sha256=937eb4cfd6c2a567
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/global_config.py sha256=f192c7094570e1d3
  default 'check for updates' is enabled: True
  at start: 'except the following qubes' ticked=False, list visible=False, qubes in the list=[]
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): None; page reports unsaved: ''
  ticked it and added e2e-u14-c: 'except the following qubes' ticked=True, list visible=True, qubes in the list=['e2e-u14-c']
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): None; page reports unsaved: "Qubes selected for unusual 'check for updates' behaviors"
  Apply -> save_page() returned True
  right after Apply: 'except the following qubes' ticked=True, list visible=True, qubes in the list=['e2e-u14-c']
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): ''; page reports unsaved: ''
  [full-screen screenshot] pr-none-checker-exceptions-1-after-apply.png
  Apply again, nothing touched -> save_page() returned True
  after the second Apply: 'except the following qubes' ticked=True, list visible=True, qubes in the list=['e2e-u14-c']
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): ''; page reports unsaved: ''
  driver finished
  (driver exit 0)
$ qvm-features e2e-u14-c service.qubes-update-check
  
  service.qubes-update-check put back for [sys-net="" sys-usb="" ]

=== checker-exceptions: add a 'check for updates' exception and Apply, then Apply again (qubes-issues#8753)
$ t04.py checker-exceptions pr    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/basics_handler.py sha256=1d22e0a4fe592e0f
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/updates_handler.py sha256=937eb4cfd6c2a567
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/global_config.py sha256=f192c7094570e1d3
  default 'check for updates' is enabled: True
  at start: 'except the following qubes' ticked=True, list visible=True, qubes in the list=['sys-net', 'sys-usb']
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): None; page reports unsaved: ''
  ticked it and added e2e-u14-c: 'except the following qubes' ticked=True, list visible=True, qubes in the list=['e2e-u14-c', 'sys-net', 'sys-usb']
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): None; page reports unsaved: "Qubes selected for unusual 'check for updates' behaviors"
  Apply -> save_page() returned True
  right after Apply: 'except the following qubes' ticked=True, list visible=True, qubes in the list=['e2e-u14-c', 'sys-net', 'sys-usb']
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): ''; page reports unsaved: ''
  [full-screen screenshot] pr-checker-exceptions-1-after-apply.png
  Apply again, nothing touched -> save_page() returned True
  after the second Apply: 'except the following qubes' ticked=True, list visible=True, qubes in the list=['e2e-u14-c', 'sys-net', 'sys-usb']
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): ''; page reports unsaved: ''
  driver finished
  (driver exit 0)
$ qvm-features e2e-u14-c service.qubes-update-check
  

=== checker-remove: remove an existing 'check for updates' exception and Apply (normal use)
$ qvm-features e2e-u14-c service.qubes-update-check 
$ t04.py checker-remove pr    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/basics_handler.py sha256=1d22e0a4fe592e0f
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/updates_handler.py sha256=937eb4cfd6c2a567
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/global_config.py sha256=f192c7094570e1d3
  at start: qubes in the exception list=['e2e-u14-c', 'sys-net', 'sys-usb']; service.qubes-update-check of e2e-u14-c: ''
  removed e2e-u14-c from the list: ['sys-net', 'sys-usb']; page reports unsaved: "Qubes selected for unusual 'check for updates' behaviors"
  Apply -> save_page() returned True
  after Apply: qubes in the exception list=['sys-net', 'sys-usb']; service.qubes-update-check of e2e-u14-c (fresh read from qubesd): None; page reports unsaved: ''
  driver finished
  (driver exit 0)
$ qvm-features e2e-u14-c | grep -c service.qubes-update-check
  0

=== mem: shipped qmemman.conf; change the memory fields in Global Config and Apply
$ t04.py mem pr    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/basics_handler.py sha256=1d22e0a4fe592e0f
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/updates_handler.py sha256=937eb4cfd6c2a567
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/global_config.py sha256=f192c7094570e1d3
  /etc/qubes/qmemman.conf at start: ['[global]', 'vm-min-mem = 200M', 'dom0-mem-boost = 350M', 'cache-margin-factor = 1.3', 'log-level = 30']
      parses OK
  spin buttons (min qube memory, dom0 boost) at start: (190, 333)
  set min qube memory to 250; page reports unsaved: 'Qube memory settings'
  Apply -> save_page() returned True
  /etc/qubes/qmemman.conf after the first Apply: ['[global]', 'vm-min-mem = 250MiB', 'dom0-mem-boost = 333MiB', 'cache-margin-factor = 1.3', 'log-level = 30']
      parses OK
  spin buttons right after Apply: (250, 333)
  page reports unsaved: ''
  [full-screen screenshot] pr-mem-1-after-first-apply.png
  set dom0 boost to 400 (min qube memory field untouched, shows 250)
  Apply -> save_page() returned True
  /etc/qubes/qmemman.conf after the second Apply: ['[global]', 'vm-min-mem = 250MiB', 'dom0-mem-boost = 400MiB', 'cache-margin-factor = 1.3', 'log-level = 30']
      parses OK
  spin buttons right after Apply: (250, 400)
  driver finished
  (driver exit 0)
$ grep -n ^vm-min-mem\|^dom0-mem-boost /etc/qubes/qmemman.conf
  5:vm-min-mem = 250MiB
  9:dom0-mem-boost = 400MiB

=== updatevm-reset: change the dom0 update qube, Apply; pick another qube, press Reset (normal use)
$ t04.py updatevm-reset pr    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/basics_handler.py sha256=1d22e0a4fe592e0f
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/updates_handler.py sha256=937eb4cfd6c2a567
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/global_config.py sha256=f192c7094570e1d3
  qubes-prefs updatevm at start: sys-firewall; combo shows: sys-firewall
  selected sys-net; Apply -> save_page() returned True
  qubes-prefs updatevm after Apply: sys-net; combo shows: sys-net
  selected sys-firewall without saving; page reports unsaved: 'dom0 Update Proxy'
  pressed Reset: combo shows: sys-net; qubes-prefs updatevm: sys-net; page reports unsaved: ''
  driver finished
  (driver exit 0)
  (updatevm restored to sys-firewall)
  (/etc/qubes/qmemman.conf restored: sha256 e4c5ac91428e20c5, root:qubes 664)
```

</details>

<details><summary>Official 4.3.26-1 again</summary>

```
## host: dom0 boot_id=c9003412-a75d-4e74-b4a9-3f31cef0422d 2026-12-14T06:38:49Z
qubes-desktop-linux-manager-4.3.26-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
/etc/qubes/qmemman.conf: qubes-core-dom0-4.3.53-1.fc41.noarch, root:qubes 664, sha256 e4c5ac91428e20c5 (as installed)

=== updatevm: change the dom0 update qube and Apply
$ t04.py updatevm stock2    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/basics_handler.py sha256=71ab8018f3814f6d
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/updates_handler.py sha256=5a4cb99a5ccb4a1e
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/global_config.py sha256=f192c7094570e1d3
  qubes-prefs updatevm at start: sys-firewall; combo shows: sys-firewall
  selected sys-net; page reports unsaved: 'dom0 Update Proxy'
  Apply -> save_page() returned True
  qubes-prefs updatevm after Apply: sys-net; combo shows: sys-firewall
  page reports unsaved: ''
  [full-screen screenshot] stock2-updatevm-1-after-apply.png
  driver finished
  (driver exit 0)
  (updatevm restored to sys-firewall)

=== checker-exceptions-none: no 'check for updates' exception exists at start; add one and Apply, then Apply again (qubes-issues#8753)
  lab-only: service.qubes-update-check was set for [sys-net sys-usb ]; unset for this scenario and put back afterwards
$ t04.py checker-exceptions stock2-none    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/basics_handler.py sha256=71ab8018f3814f6d
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/updates_handler.py sha256=5a4cb99a5ccb4a1e
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/global_config.py sha256=f192c7094570e1d3
  default 'check for updates' is enabled: True
  at start: 'except the following qubes' ticked=False, list visible=False, qubes in the list=[]
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): None; page reports unsaved: ''
  ticked it and added e2e-u14-c: 'except the following qubes' ticked=True, list visible=True, qubes in the list=['e2e-u14-c']
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): None; page reports unsaved: "Qubes selected for unusual 'check for updates' behaviors"
  Apply -> save_page() returned True
  right after Apply: 'except the following qubes' ticked=False, list visible=False, qubes in the list=['e2e-u14-c']
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): ''; page reports unsaved: "Qubes selected for unusual 'check for updates' behaviors"
  [full-screen screenshot] stock2-none-checker-exceptions-1-after-apply.png
  Apply again, nothing touched -> save_page() returned True
  after the second Apply: 'except the following qubes' ticked=False, list visible=False, qubes in the list=[]
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): None; page reports unsaved: ''
  driver finished
  (driver exit 0)
$ qvm-features e2e-u14-c service.qubes-update-check
  service.qubes-update-check put back for [sys-net="" sys-usb="" ]

=== checker-exceptions: add a 'check for updates' exception and Apply, then Apply again (qubes-issues#8753)
$ t04.py checker-exceptions stock2    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/basics_handler.py sha256=71ab8018f3814f6d
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/updates_handler.py sha256=5a4cb99a5ccb4a1e
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/global_config.py sha256=f192c7094570e1d3
  default 'check for updates' is enabled: True
  at start: 'except the following qubes' ticked=True, list visible=True, qubes in the list=['sys-net', 'sys-usb']
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): None; page reports unsaved: ''
  ticked it and added e2e-u14-c: 'except the following qubes' ticked=True, list visible=True, qubes in the list=['e2e-u14-c', 'sys-net', 'sys-usb']
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): None; page reports unsaved: "Qubes selected for unusual 'check for updates' behaviors"
  Apply -> save_page() returned True
  right after Apply: 'except the following qubes' ticked=True, list visible=True, qubes in the list=['e2e-u14-c', 'sys-net', 'sys-usb']
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): ''; page reports unsaved: ''
  [full-screen screenshot] stock2-checker-exceptions-1-after-apply.png
  Apply again, nothing touched -> save_page() returned True
  after the second Apply: 'except the following qubes' ticked=True, list visible=True, qubes in the list=['e2e-u14-c', 'sys-net', 'sys-usb']
      service.qubes-update-check of e2e-u14-c (fresh read from qubesd): ''; page reports unsaved: ''
  driver finished
  (driver exit 0)
$ qvm-features e2e-u14-c service.qubes-update-check
  

=== checker-remove: remove an existing 'check for updates' exception and Apply (normal use)
$ qvm-features e2e-u14-c service.qubes-update-check 
$ t04.py checker-remove stock2    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/basics_handler.py sha256=71ab8018f3814f6d
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/updates_handler.py sha256=5a4cb99a5ccb4a1e
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/global_config.py sha256=f192c7094570e1d3
  at start: qubes in the exception list=['e2e-u14-c', 'sys-net', 'sys-usb']; service.qubes-update-check of e2e-u14-c: ''
  removed e2e-u14-c from the list: ['sys-net', 'sys-usb']; page reports unsaved: "Qubes selected for unusual 'check for updates' behaviors"
  Apply -> save_page() returned True
  after Apply: qubes in the exception list=['sys-net', 'sys-usb']; service.qubes-update-check of e2e-u14-c (fresh read from qubesd): None; page reports unsaved: ''
  driver finished
  (driver exit 0)
$ qvm-features e2e-u14-c | grep -c service.qubes-update-check
  0

=== mem: shipped qmemman.conf; change the memory fields in Global Config and Apply
$ t04.py mem stock2    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/basics_handler.py sha256=71ab8018f3814f6d
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/updates_handler.py sha256=5a4cb99a5ccb4a1e
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/global_config.py sha256=f192c7094570e1d3
  /etc/qubes/qmemman.conf at start: ['[global]', 'vm-min-mem = 200M', 'dom0-mem-boost = 350M', 'cache-margin-factor = 1.3', 'log-level = 30']
      parses OK
  spin buttons (min qube memory, dom0 boost) at start: (190, 333)
  set min qube memory to 250; page reports unsaved: 'Qube memory settings'
  Apply -> save_page() returned True
  /etc/qubes/qmemman.conf after the first Apply: ['[global]', 'vm-min-mem = 250MiB', 'dom0-mem-boost = 333MiB', 'cache-margin-factor = 1.3', 'log-level = 30']
      parses OK
  spin buttons right after Apply: (190, 333)
  page reports unsaved: ''
  [full-screen screenshot] stock2-mem-1-after-first-apply.png
  set dom0 boost to 400 (min qube memory field untouched, shows 190)
  Apply -> save_page() returned True
  /etc/qubes/qmemman.conf after the second Apply: ['[global]', 'vm-min-mem = 190MiB', 'dom0-mem-boost = 400MiB', 'cache-margin-factor = 1.3', 'log-level = 30']
      parses OK
  spin buttons right after Apply: (190, 333)
  driver finished
  (driver exit 0)
$ grep -n ^vm-min-mem\|^dom0-mem-boost /etc/qubes/qmemman.conf
  5:vm-min-mem = 190MiB
  9:dom0-mem-boost = 400MiB

=== updatevm-reset: change the dom0 update qube, Apply; pick another qube, press Reset (normal use)
$ t04.py updatevm-reset stock2    # as user in the XFCE session on :0
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/basics_handler.py sha256=71ab8018f3814f6d
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/updates_handler.py sha256=5a4cb99a5ccb4a1e
  code under test: /usr/lib/python3.13/site-packages/qubes_config/global_config/global_config.py sha256=f192c7094570e1d3
  qubes-prefs updatevm at start: sys-firewall; combo shows: sys-firewall
  selected sys-net; Apply -> save_page() returned True
  qubes-prefs updatevm after Apply: sys-net; combo shows: sys-firewall
  selected sys-firewall without saving; page reports unsaved: ''
  pressed Reset: combo shows: sys-firewall; qubes-prefs updatevm: sys-net; page reports unsaved: ''
  driver finished
  (driver exit 0)
  (updatevm restored to sys-firewall)
  (/etc/qubes/qmemman.conf restored: sha256 e4c5ac91428e20c5, root:qubes 664)
```

</details>

<details><summary>Unit tests</summary>

```
## host: build-host boot_id=e8ad5338-df7d-4ce8-b79d-67546ebeb636 2026-12-14T06:13:42Z
core-admin-client main 9bd168a0688eb48ff711a45994b393adcb1d9945 Mon Dec 7 20:40:39 2026 +0100
core-admin-client release4.3 57a4b6c6baff05217abf071452da141e5a800f33 Mon Nov 16 05:55:28 2026 +0100
linux-utils 3272160ced6ab83cdb43549c19b9e0c049f52e13 Wed Dec 9 08:48:39 2026 +0100
core-qrexec af105736920a03d5ad1baa4c0406c67578404d20 Mon Dec 7 12:07:41 2026 +0100
=== qubes-desktop-linux-manager: the PR's new tests on testonly
## qubes-desktop-linux-manager testonly 05aa22a TEST ONLY (not for upstream): the PR's tests without the fix; qubesadmin from core-admin-client 9bd168a
FAILED qubes_config/tests/test_update_handler.py::test_updates_checker_save_first_exception
FAILED qubes_config/tests/test_update_handler.py::test_complete_handle_dom0updatevm
FAILED qubes_config/tests/test_basics_handler.py::test_memory_handler - asser...
3 failed, 2 warnings in 0.59s
UNIT_EXIT 1
=== qubes-desktop-linux-manager: the PR's new tests on pr
## qubes-desktop-linux-manager pr 74924d3 global config: show the saved values after Apply; qubesadmin from core-admin-client 9bd168a
3 passed, 2 warnings in 0.49s
UNIT_EXIT 0
=== qubes-desktop-linux-manager: the PR's new tests on pr-reverted
## qubes-desktop-linux-manager pr-reverted d2fcb57 TEST ONLY (not for upstream): the PR with its fix reverted, tests kept; qubesadmin from core-admin-client 9bd168a
FAILED qubes_config/tests/test_update_handler.py::test_updates_checker_save_first_exception
FAILED qubes_config/tests/test_update_handler.py::test_complete_handle_dom0updatevm
FAILED qubes_config/tests/test_basics_handler.py::test_memory_handler - asser...
3 failed, 2 warnings in 0.50s
UNIT_EXIT 1
=== qubes-desktop-linux-manager: full suite qubes_config/tests qui/tests on main
## qubes-desktop-linux-manager main 364dc8a Merge remote-tracking branch 'origin/pr/367'; qubesadmin from core-admin-client 9bd168a
355 passed, 1 skipped, 284 warnings in 35.47s
UNIT_EXIT 0
=== qubes-desktop-linux-manager: full suite qubes_config/tests qui/tests on pr
## qubes-desktop-linux-manager pr 74924d3 global config: show the saved values after Apply; qubesadmin from core-admin-client 9bd168a
356 passed, 1 skipped, 285 warnings in 36.13s
UNIT_EXIT 0

## host: build-host 2026-12-14T06:39:18Z; qubesadmin from core-admin-client release4.3
=== qubes-desktop-linux-manager: the three tests on release4.3 + commit
## qubes-desktop-linux-manager pr-r43 ad3cd5f global config: show the saved values after Apply; qubesadmin from core-admin-client 57a4b6c
3 passed, 2 warnings in 0.40s
UNIT_EXIT 0
=== qubes-desktop-linux-manager: full suite on release4.3
## qubes-desktop-linux-manager release4.3 abed786 Format with black 26.5.1; qubesadmin from core-admin-client 57a4b6c
301 passed, 249 warnings in 28.87s
UNIT_EXIT 0
=== qubes-desktop-linux-manager: full suite on release4.3 + commit
## qubes-desktop-linux-manager pr-r43 ad3cd5f global config: show the saved values after Apply; qubesadmin from core-admin-client 57a4b6c
302 passed, 250 warnings in 30.09s
UNIT_EXIT 0
```

</details>

Written with AI assistance.
