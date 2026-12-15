### Qubes OS release

R4.3 (`qubes-core-dom0` 4.3.53-1)

### Brief summary

An unnamed disposable stays listed as a halted qube when it fails to start, for example because there isn't enough memory. Each failed start leaves one more behind.

### Steps to reproduce

In dom0:

1. Create a disposable template that asks for more memory than the system has:

   ```sh
   qvm-create --class=AppVM --template=fedora-44-xfce --label=red --property=template_for_dispvms=True --property=memory=999999 --property=maxmem=999999 --property=netvm= dvm-oom
   ```

2. Run a command in a new disposable based on it, twice:

   ```sh
   qvm-run -p --dispvm=dvm-oom true
   qvm-run -p --dispvm=dvm-oom true
   ```

3. List the disposables:

   ```sh
   qvm-ls --class DispVM
   ```

### Expected behavior

The two disposables that failed to start are removed.

### Actual behavior

Each `qvm-run` reports that there isn't enough memory and exits with an error. Both disposables stay in the list as halted:

```text
$ qvm-run -p --dispvm=dvm-oom true
@dispvm:dvm-oom: Not enough memory to start domain 'disp4899'
Traceback (most recent call last):
[...]
qubesadmin.exc.QubesVMNotStartedError: Domain is powered off: 'disp4899'
[...]
$ qvm-ls --class DispVM
[...]
NAME          STATE    CLASS   LABEL  TEMPLATE     NETVM
disp3983      Halted   DispVM  red    dvm-oom      -
disp4899      Halted   DispVM  red    dvm-oom      -
[...]
```

The leftover I checked has no logical volume in LVM. It still has an entry in `qubes.xml` and an empty directory under `/var/lib/qubes/appvms`.

### Additional information

Workaround: remove each leftover by name, for example `qvm-remove -f disp4899`.

Commit [a91f44d](https://github.com/QubesOS/qubes-core-admin/commit/a91f44d43350a03b4fbabf6b41eacb46acb88085) on `release4.3` reverted the cleanup on failed start, because that cleanup also removed named disposables (#11042). QubesOS/qubes-core-admin#867 later brought it back on `main` for unnamed disposables only, and 4.3.53 doesn't have that change. Related: #10928.

Fix: QubesOS/qubes-core-admin#1005, merged into `release4.3` and included in `qubes-core-dom0` 4.3.55 (QubesOS/updates-status#7106).

I ran only `qvm-run` in dom0, not a call to `@dispvm` from a qube through qrexec.

<details><summary>Stock qubes-core-dom0 4.3.53: the steps, a check of one leftover, and the workaround</summary>

```text
$ rpm -q qubes-core-dom0
qubes-core-dom0-4.3.53-1.fc41.noarch
exit status: 0
$ qvm-create --class=AppVM --template=fedora-44-xfce --label=red --property=template_for_dispvms=True --property=memory=999999 --property=maxmem=999999 --property=netvm= dvm-oom
exit status: 0
$ qvm-run -p --dispvm=dvm-oom true
@dispvm:dvm-oom: Not enough memory to start domain 'disp4899'
Traceback (most recent call last):
  File "/usr/bin/qvm-run", line 5, in <module>
    sys.exit(main())
             ~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_run.py", line 466, in main
    dispvm.cleanup()
    ~~~~~~~~~~~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/vm/__init__.py", line 545, in cleanup
    self.kill()
    ~~~~~~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/vm/__init__.py", line 131, in kill
    self.qubesd_call(self._method_dest, "admin.vm.Kill")
    ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/base.py", line 96, in qubesd_call
    return self.app.qubesd_call(dest, method, arg, payload,
           ~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^
        payload_stream)
        ^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/app.py", line 883, in qubesd_call
    return self._parse_qubesd_response(return_data)
           ~~~~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/base.py", line 130, in _parse_qubesd_response
    raise exc_class(format_string, *args)
qubesadmin.exc.QubesVMNotStartedError: Domain is powered off: 'disp4899'
exit status: 1
$ qvm-run -p --dispvm=dvm-oom true
@dispvm:dvm-oom: Not enough memory to start domain 'disp3983'
Traceback (most recent call last):
  File "/usr/bin/qvm-run", line 5, in <module>
    sys.exit(main())
             ~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_run.py", line 466, in main
    dispvm.cleanup()
    ~~~~~~~~~~~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/vm/__init__.py", line 545, in cleanup
    self.kill()
    ~~~~~~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/vm/__init__.py", line 131, in kill
    self.qubesd_call(self._method_dest, "admin.vm.Kill")
    ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/base.py", line 96, in qubesd_call
    return self.app.qubesd_call(dest, method, arg, payload,
           ~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^
        payload_stream)
        ^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/app.py", line 883, in qubesd_call
    return self._parse_qubesd_response(return_data)
           ~~~~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/base.py", line 130, in _parse_qubesd_response
    raise exc_class(format_string, *args)
qubesadmin.exc.QubesVMNotStartedError: Domain is powered off: 'disp3983'
exit status: 1
$ qvm-ls --class DispVM
please wait... ..........................
NAME          STATE    CLASS   LABEL  TEMPLATE     NETVM
disp3983      Halted   DispVM  red    dvm-oom      -
disp4899      Halted   DispVM  red    dvm-oom      -
sys-firewall  Running  DispVM  green  default-dvm  sys-net
sys-usb       Halted   DispVM  red    default-dvm  -
exit status: 0
$ qvm-prefs disp3983 auto_cleanup
True
exit status: 0
$ grep -c '<property name="name">disp3983</property>' /var/lib/qubes/qubes.xml
1
exit status: 0
$ qvm-volume list disp3983
POOL:VOLUME                              VMNAME    VOLUME_NAME  REVERT_POSSIBLE
linux-kernel:6.18.64-1.fc41              disp3983  kernel       No
vm-pool:qubes_dom0/vm-disp3983-private   disp3983  private      No
vm-pool:qubes_dom0/vm-disp3983-root      disp3983  root         No
vm-pool:qubes_dom0/vm-disp3983-volatile  disp3983  volatile     No
exit status: 0
$ sudo lvs --noheadings -o lv_name qubes_dom0 | grep -c -- '-disp3983-'
0
exit status: 1
$ ls -la /var/lib/qubes/appvms/disp3983
total 8
drwxr-sr-x  2 root qubes 4096 Dec 14 21:20 .
drwxrws--- 26 root qubes 4096 Dec 14 21:20 ..
exit status: 0
$ qvm-remove -f disp3983
exit status: 0
$ qvm-remove -f disp4899
exit status: 0
$ qvm-ls --class DispVM
please wait... ..............
NAME          STATE    CLASS   LABEL  TEMPLATE     NETVM
sys-firewall  Running  DispVM  green  default-dvm  sys-net
sys-usb       Halted   DispVM  red    default-dvm  -
exit status: 0
```

</details>

Raw log: [run.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs/QubesOS__qubes-issues__11348__stock-4.3.53/run.txt)

Models used: finding by an unknown model, verification by Claude Opus 5.5, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Fable 5.2, text by Claude Opus 5.5 and Claude Fable 5.2 (title first written by Gemini 4 Carbon).

Written with AI assistance.
