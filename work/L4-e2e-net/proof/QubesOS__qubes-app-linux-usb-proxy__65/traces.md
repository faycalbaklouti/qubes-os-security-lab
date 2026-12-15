<details><summary>Before: qubes-usb-proxy-dom0 from main 4591e95</summary>

```

### run base-main-4591e95: install rpms/usb/qubes-usb-proxy-dom0-4.3.8-1.l4base65.fc41.noarch.rpm  [2026-12-12T19:26:56Z]
rpms/usb/qubes-usb-proxy-dom0-4.3.8-1.l4base65.fc41.noarch.rpm: digests OK
Updating / installing...
Cleaning up / removing...
qubes-usb-proxy-dom0-4.3.8-1.l4base65.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
9a69714d96bd1e94c3e8d5dac7a76d5c626a46e4edb27197a9027aa25c97cd6e  /usr/lib/python3.13/site-packages/qubesusbproxy/core3ext.py
qubes-usb-proxy-4.3.6-1.fc44.noarch
6.18.66-2.qubes.fc41.x86_64
Bus 001 Device 002: ID 1d6b:0104 Linux Foundation Multifunction Composite Gadget

### dom0: qvm-usb list  [2026-12-12T19:27:22Z]
e2e-l4-ub:1-1  USB_Storage: Linux Foundation Multifunction Composite Gadget  
virtual stick: e2e-l4-ub:1-1

### attach to e2e-l4-uf  [2026-12-12T19:27:22Z]
attach rc=0
e2e-l4-ub:1-1  USB_Storage: Linux Foundation Multifunction Composite Gadget  
Bus 001 Device 002: ID 1d6b:0104 Linux Foundation Multifunction Composite Gadget

### restart qubesd while attached  [2026-12-12T19:27:28Z]
e2e-l4-ub:1-1  USB_Storage: Linux Foundation Multifunction Composite Gadget  
[qvm-device usb list e2e-l4-uf]
e2e-l4-uf:1-1  ?******: unknown vendor unknown usb device  

### detach from e2e-l4-uf  [2026-12-12T19:27:34Z]
Error: Device detach failed:  Device 1-1 not found or not attached to any VM!_
detach rc=1
Bus 001 Device 002: ID 1d6b:0104 Linux Foundation Multifunction Composite Gadget
e2e-l4-ub:1-1  USB_Storage: Linux Foundation Multifunction Composite Gadget  

### regression: attach + list + detach again without restart  [2026-12-12T19:27:40Z]
Error: "'Device e2e-l4-ub:1-1:1d6b:0104:L4TEST001:u080650 already attached to e2e-l4-uf'"
attach rc=1
e2e-l4-ub:1-1  USB_Storage: Linux Foundation Multifunction Composite Gadget  
Error: Device detach failed:  Device 1-1 not found or not attached to any VM!_
detach rc=1
1
Traceback (most recent call last):
ERROR: Failed to update appmenus for 'e2e-l4-n10b' in 'dom0': Traceback (most recent call last):_  File "/usr/bin/qvm-appmenus", line 33, in <module>_    sys.exit(load_entry_point('qubesdesktop==4.3.1', 'console_scripts', 'qvm-appmenus')())_             ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~^^_  File "/usr/lib/python3.13/site-packages/qubesappmenus/__init__.py", line 853, in main_    appmenus.appmenus_update(vm, force=args.force)_    ~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^_  File "/usr/lib/python3.13/site-packages/qubesappmenus/__init__.py", line 698, in appmenus_update_    self.appicons_create(vm, force=force)_    ~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^_  File "/usr/lib/python3.13/site-packages/qubesappmenus/__init__.py", line 532, in appicons_create_    os.makedirs(dstdir)_    ~~~~~~~~~~~^^^^^^^^_  File "<frozen os>", line 228, in makedirs_FileExistsError: [Errno 17] File exists: '/home/user/.local/share/qubes-appmenus/e2e-l4-n10b/apps.icons'_
Traceback (most recent call last):
(qubesd journal end)

### end base-main-4591e95  [2026-12-12T19:27:49Z]
```

Full log: `logs/before-main-4591e95.txt`
</details>

<details><summary>After: qubes-usb-proxy-dom0 with #65</summary>

```

### run pr65: install rpms/usb/qubes-usb-proxy-dom0-4.3.8-1.l4pr65.fc41.noarch.rpm  [2026-12-12T19:27:49Z]
rpms/usb/qubes-usb-proxy-dom0-4.3.8-1.l4pr65.fc41.noarch.rpm: digests OK
Updating / installing...
Cleaning up / removing...
qubes-usb-proxy-dom0-4.3.8-1.l4pr65.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
cfe5be0fb87919caa8136ef822edd956ba9c4e804b7b6fa28ada7c5465b3f727  /usr/lib/python3.13/site-packages/qubesusbproxy/core3ext.py
qubes-usb-proxy-4.3.6-1.fc44.noarch
6.18.66-2.qubes.fc41.x86_64
Bus 001 Device 002: ID 1d6b:0104 Linux Foundation Multifunction Composite Gadget

### dom0: qvm-usb list  [2026-12-12T19:27:59Z]
e2e-l4-ub:1-1  USB_Storage: Linux Foundation Multifunction Composite Gadget  e2e-l4-uf (attached)
virtual stick: e2e-l4-ub:1-1

### attach to e2e-l4-uf  [2026-12-12T19:27:59Z]
Error: "'device e2e-l4-ub:1-1:1d6b:0104:L4TEST001:u080650 of class usb already attached to e2e-l4-uf'"
attach rc=1
e2e-l4-ub:1-1  USB_Storage: Linux Foundation Multifunction Composite Gadget  e2e-l4-uf (attached)
Bus 001 Device 002: ID 1d6b:0104 Linux Foundation Multifunction Composite Gadget

### restart qubesd while attached  [2026-12-12T19:28:04Z]
e2e-l4-ub:1-1  USB_Storage: Linux Foundation Multifunction Composite Gadget  e2e-l4-uf (attached)
[qvm-device usb list e2e-l4-uf]
e2e-l4-ub:1-1  USB_Storage: Linux Foundation Multifunction Composite Gadget  e2e-l4-uf (attached)

### detach from e2e-l4-uf  [2026-12-12T19:28:10Z]
detach rc=0
(stick no longer in frontend)
e2e-l4-ub:1-1  USB_Storage: Linux Foundation Multifunction Composite Gadget  

### regression: attach + list + detach again without restart  [2026-12-12T19:28:16Z]
attach rc=0
e2e-l4-ub:1-1  USB_Storage: Linux Foundation Multifunction Composite Gadget  e2e-l4-uf (attached)
detach rc=0
0
Traceback (most recent call last):
ERROR: Failed to update appmenus for 'e2e-l4-n10b' in 'dom0': Traceback (most recent call last):_  File "/usr/bin/qvm-appmenus", line 33, in <module>_    sys.exit(load_entry_point('qubesdesktop==4.3.1', 'console_scripts', 'qvm-appmenus')())_             ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~^^_  File "/usr/lib/python3.13/site-packages/qubesappmenus/__init__.py", line 853, in main_    appmenus.appmenus_update(vm, force=args.force)_    ~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^_  File "/usr/lib/python3.13/site-packages/qubesappmenus/__init__.py", line 698, in appmenus_update_    self.appicons_create(vm, force=force)_    ~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^_  File "/usr/lib/python3.13/site-packages/qubesappmenus/__init__.py", line 532, in appicons_create_    os.makedirs(dstdir)_    ~~~~~~~~~~~^^^^^^^^_  File "<frozen os>", line 228, in makedirs_FileExistsError: [Errno 17] File exists: '/home/user/.local/share/qubes-appmenus/e2e-l4-n10b/apps.icons'_
Traceback (most recent call last):
(qubesd journal end)

### end pr65  [2026-12-12T19:28:25Z]
```

Full log: `logs/after-pr65.txt`
</details>

<details><summary>Unit tests / CI</summary>

GitLab CI for head a6c13960: https://gitlab.com/QubesOS/qubes-app-linux-usb-proxy/-/pipelines/3187763531 (success).
</details>
