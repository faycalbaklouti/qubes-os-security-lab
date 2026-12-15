Every `qubes-vm-update` run leaves one `/tmp/tmpXXXXXXXX/agent.tar.gz` in dom0 per updated qube, until the next reboot. `transfer_agent()` builds the archive in `tempfile.mkdtemp()` and never removes it. This builds it in a `TemporaryDirectory` instead, right before it is copied.

Tested on Qubes OS 4.3.2 by updating a test qube twice with `qubes-vm-update --targets <qube> --force-update --no-refresh` as the dom0 user:

| Version | Directories left in `/tmp` | Update result |
|---|---|---|
| 4.3.26 package | 2 (91 KB archive each) | OK |
| main | 2 (44 KB archive each) | OK |
| main + this commit | 0 | OK |

The new test fails on main and passes with the change; all 46 tests in `vmupdate/tests` pass, and black, pylint and mypy are clean.

Raw logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b82e73a93ca2844df003124d6943ec724919e96b/proofs/QubesOS__qubes-core-admin-linux__vmupdate-agent-archive-cleanup/README.md

<details><summary>Before: qubes-core-dom0-linux 4.3.26 (installed)</summary>

```text
### host dom0 boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a date 2026-12-12T16:32:36Z
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
rpm -V qubes-core-dom0-linux: clean
### dom0 /tmp before:
  count=0
$ runuser -u user -- env VMUPD_INSTALLED=1 qubes-vm-update --targets u1bver-upd --force-update --no-refresh --no-progress   (run 1)
OK
exit status: 0
$ runuser -u user -- env VMUPD_INSTALLED=1 qubes-vm-update --targets u1bver-upd --force-update --no-refresh --no-progress   (run 2)
OK
exit status: 0
### dom0 /tmp after:
  user 700 /tmp/tmp9ia3dxsh: 91246 agent.tar.gz
  user 700 /tmp/tmpxb0mez7o: 91246 agent.tar.gz
  count=2
```

</details>

<details><summary>Before: main f2120f6</summary>

```text
### host dom0 boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a date 2026-12-12T16:36:57Z
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
rpm -V qubes-core-dom0-linux: clean
### dom0 /tmp before:
  count=0
$ runuser -u user -- env PYTHONPATH=/home/user/u1bver/trees/vmupd-main python3 -c '...vmupdate.vmupdate.main()' --targets u1bver-upd --force-update --no-refresh --no-progress   (run 1)
vmupdate loaded from /home/user/u1bver/trees/vmupd-main/vmupdate/__init__.py
OK
exit status: 0
$ runuser -u user -- env PYTHONPATH=/home/user/u1bver/trees/vmupd-main python3 -c '...vmupdate.vmupdate.main()' --targets u1bver-upd --force-update --no-refresh --no-progress   (run 2)
vmupdate loaded from /home/user/u1bver/trees/vmupd-main/vmupdate/__init__.py
OK
exit status: 0
### dom0 /tmp after:
  user 700 /tmp/tmp18i4q4m7: 44123 agent.tar.gz
  user 700 /tmp/tmpykfw7lh4: 44123 agent.tar.gz
  count=2
```

</details>

<details><summary>After: main f2120f6 + this commit</summary>

```text
### host dom0 boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a date 2026-12-12T16:37:32Z
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
rpm -V qubes-core-dom0-linux: clean
### dom0 /tmp before:
  count=0
$ runuser -u user -- env PYTHONPATH=/home/user/u1bver/trees/vmupd-fixed python3 -c '...vmupdate.vmupdate.main()' --targets u1bver-upd --force-update --no-refresh --no-progress   (run 1)
vmupdate loaded from /home/user/u1bver/trees/vmupd-fixed/vmupdate/__init__.py
OK
exit status: 0
$ runuser -u user -- env PYTHONPATH=/home/user/u1bver/trees/vmupd-fixed python3 -c '...vmupdate.vmupdate.main()' --targets u1bver-upd --force-update --no-refresh --no-progress   (run 2)
vmupdate loaded from /home/user/u1bver/trees/vmupd-fixed/vmupdate/__init__.py
OK
exit status: 0
### dom0 /tmp after:
  count=0
```

</details>

<details><summary>Unit tests, black, pylint, mypy (Fedora 41 container)</summary>

```text
### qubes-core-admin-linux cda3a83 vmupdate: remove the local agent archive after copying it
$ git checkout f2120f6 -- vmupdate/qube_connection.py   # main code, new test
$ python3 -m pytest -q -p no:warnings vmupdate/tests/test_qube_connection.py
E       AssertionError: assert not ['tmpnd2gi6a9']
E        +  where ['tmpnd2gi6a9'] = <built-in function listdir>(PosixPath('/tmp/pytest-of-root/pytest-0/test_transfer_agent_removes_lo0'))
E        +    where <built-in function listdir> = os.listdir
FAILED vmupdate/tests/test_qube_connection.py::test_transfer_agent_removes_local_archive
1 failed, 7 passed in 0.05s

$ python3 -m pytest -q -p no:warnings vmupdate/tests   # with the fix
46 passed in 0.62s

$ black --check -l 80 vmupdate/qube_connection.py vmupdate/tests/test_qube_connection.py
All done! ✨ 🍰 ✨
2 files would be left unchanged.
$ pylint --rcfile=.pylintrc vmupdate/qube_connection.py
Your code has been rated at 10.00/10

$ mypy --ignore-missing-imports vmupdate/qube_connection.py
Success: no issues found in 1 source file
```

</details>

Written with AI assistance.
