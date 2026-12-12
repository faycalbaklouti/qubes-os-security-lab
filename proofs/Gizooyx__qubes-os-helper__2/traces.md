<details><summary>Before: stock 53da352 on bare-metal Qubes OS 4.3.2 dom0</summary>

```text
=== Gizooyx/qubes-os-helper#2 Live End-to-End Proof ===
Date (UTC): 2026-12-12T09:18:18Z
Host: bare-metal Qubes OS 4.3.2 dom0
Kernel: 6.18.64-1.qubes.fc41.x86_64
release                : 6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
qubes-core-dom0-4.3.53-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
python3-pyqt6-6.8.1-1.fc41.x86_64
tar-1.35-4.fc41.x86_64
Stock base SHA:   53da352311b1644cb6a540229494e5bfd26d3c6c
PR #2 head SHA:   ddc2c72b49029fa0d15bf046dc3d1365103b48a4
a3aa32346802016d94e072d8d83a9c55b315e8f59b4e9bba21f0f46391b421a5  /home/user/xfers/clean_folder/sub/hello.txt

------------------------------------------------------------
TESTING VARIANT: stock(SHA 53da352311b1644cb6a540229494e5bfd26d3c6c)
------------------------------------------------------------
[stock] core.py path: /tmp/e2e-test/qoh/stock/qubes_helper/core.py
[stock] TEST 1 detect_formulas over qvm-run -> names=['_grains', '_modules', 'my-valid-formula', 'top.sls'] err=None
[stock] TEST 2 FIFO archive extract -> rc=0 fifo_in_dom0=True stderr=''
[stock] TEST 3 hardlink archive extract -> rc=0 extracted_in_dom0=True stderr=''
[stock] TEST 4 remote_name='..' -> rc=0 stderr="tar: Removing leading `..' from member names\ntar: Removing leading `../' from member names\ntar: ../.ssh/agent/s.nXF3ul0Drh.agent.62pPDAQcxi: socket ignored\ntar: Removing leading `../' from hard link targets"
[stock] REGRESSION clean folder extract -> rc=0 exists=True sha256=a3aa32346802016d94e072d8d83a9c55b315e8f59b4e9bba21f0f46391b421a5
[stock] REGRESSION valid formula extract -> rc=0 init_sls=True

=== Gizooyx/qubes-os-helper#2 Live Hardlink (LNKTYPE) Archive Check ===
Date (UTC): 2026-12-12T11:19:11Z | Kernel: 6.18.64-1.qubes.fc41.x86_64 | Xen: 4.19.6
[stock] crafted LNKTYPE hardlink archive -> rc=2 stderr="tar: Removing leading `/' from hard link targets\ntar: Removing leading `/' from hard link targets\ntar: hl_dir/dom0_hostname_hardlink: Cannot hard link to ‘etc/hostname’: No such file or directory\ntar: Exiting with failure status due to previous errors"
```

</details>

<details><summary>After + regression: PR #2 (ddc2c72) on bare-metal Qubes OS 4.3.2 dom0</summary>

```text
=== Gizooyx/qubes-os-helper#2 Live End-to-End Proof ===
Date (UTC): 2026-12-12T09:18:18Z
Host: bare-metal Qubes OS 4.3.2 dom0
Kernel: 6.18.64-1.qubes.fc41.x86_64
release                : 6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
qubes-core-dom0-4.3.53-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
python3-pyqt6-6.8.1-1.fc41.x86_64
tar-1.35-4.fc41.x86_64
Stock base SHA:   53da352311b1644cb6a540229494e5bfd26d3c6c
PR #2 head SHA:   ddc2c72b49029fa0d15bf046dc3d1365103b48a4
a3aa32346802016d94e072d8d83a9c55b315e8f59b4e9bba21f0f46391b421a5  /home/user/xfers/clean_folder/sub/hello.txt

------------------------------------------------------------
TESTING VARIANT: patched(SHA ddc2c72b49029fa0d15bf046dc3d1365103b48a4)
------------------------------------------------------------
[patched] core.py path: /tmp/e2e-test/qoh/patched/qubes_helper/core.py
[patched] TEST 1 detect_formulas over qvm-run -> names=['my-valid-formula'] err=None
[patched] TEST 2 FIFO archive extract -> rc=1 fifo_in_dom0=False stderr='[!] Refusing to extract: archive from test-helper contains a symlink, link, or special file (CVE-2025-45582)'
[patched] TEST 3 hardlink archive extract -> rc=0 extracted_in_dom0=True stderr=''
[patched] TEST 4 remote_name='..' -> rc=1 stderr='[!] Refusing to extract: invalid target name'
[patched] REGRESSION clean folder extract -> rc=0 exists=True sha256=a3aa32346802016d94e072d8d83a9c55b315e8f59b4e9bba21f0f46391b421a5
[patched] REGRESSION valid formula extract -> rc=0 init_sls=True
=== CLEANUP COMPLETE ===

=== Gizooyx/qubes-os-helper#2 Live Hardlink (LNKTYPE) Archive Check ===
Date (UTC): 2026-12-12T11:19:11Z | Kernel: 6.18.64-1.qubes.fc41.x86_64 | Xen: 4.19.6
[patched] crafted LNKTYPE hardlink archive -> rc=1 stderr="tar: Removing leading `/' from hard link targets\n[!] Refusing to extract: archive from test-hlp contains a symlink, link, or special file (CVE-2025-45582)"
```

</details>
