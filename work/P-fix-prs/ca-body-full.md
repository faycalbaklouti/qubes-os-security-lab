When the clockvm accepts a `qubes.GetDate` call and never answers, dom0's `qubes.GetDate` and `qvm-sync-clock` wait forever, each keeping a `qrexec-client` in dom0. Any qube can call `qubes.GetDate`, so these pile up.

`qubes.GetDate` now passes requests to the clockvm one at a time and gives up on a request after 10 seconds. Waiting for other requests has its own 60 second limit, because every running qube asks at once after resume from suspend. `qvm-sync-clock` also gives up after 10 seconds.

The first commit fixes `qubes.GetDate` when dom0 is the clockvm. Reading `clockvm.klass` sends `admin.vm.List` to dom0, which lists every qube, so qubesadmin raises an `AssertionError`. It now compares the name.

Tested on bare-metal Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53`) with both files installed in dom0, a throwaway clock qube and six qubes calling `qubes.GetDate` at once:

| Case | main | this PR |
|---|---|---|
| 60 callers, clock qube answers normally | 60/60 get the time | 60/60 |
| 60 callers, clock qube takes 0.6 s | 31/60 | 60/60 (last one after 41 s) |
| 30 callers, clock qube never answers: `qrexec-client`s left in dom0 | 24 | at most 1 |
| clockvm = dom0: qube asks for the time / `qvm-sync-clock` | `AssertionError` / fails | works / works |
| `qvm-sync-clock`, clock qube never answers | still waiting after 40 s | exits after 10 s |

Normal `qvm-sync-clock` runs work with both. The new tests in `qubes/tests/rpc_getdate.py` fail on main and pass here. Not tested: real exhaustion of dom0's grant pages, and a real suspend/resume. The dom0 `xen_gntalloc` limit is raised separately in QubesOS/qubes-core-admin-linux#253.

Test traces (KSM was off on the test host):

<details><summary>Setup on the bare-metal host (versions, files, throwaway qubes)</summary>

```

### versions  [08:39:55]
qubes-core-dom0-4.3.53-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
xen-4.19.6-7.fc41.x86_64
6.18.64-1.qubes.fc41.x86_64
Qubes release 4.3.2 (R4.3)
gntalloc limit: 1024
clockvm before: '' (D)
f5d19dec3b2d13ca6f468cfd6ffe497ba271b9d5a49f512c4b73a4c602b40a79  /root/e2e/P/orig/qubes.GetDate
2d5d7bd783e32f061d61b4d0599fab080ba36f4789956aac32e0db2e68dcff74  /root/e2e/P/orig/qvm-sync-clock
f5d19dec3b2d13ca6f468cfd6ffe497ba271b9d5a49f512c4b73a4c602b40a79  /root/e2e/P/main/qubes.GetDate
2d5d7bd783e32f061d61b4d0599fab080ba36f4789956aac32e0db2e68dcff74  /root/e2e/P/main/qvm-sync-clock
121782a03c94294a1a713b4e9869b2e421aefe57dce993500013e7a1454d450e  /root/e2e/P/oldhead/qubes.GetDate
c8ed25a2bc9dda92f708dab6dc7453cba93959d943702583af436e7ce3452859  /root/e2e/P/oldhead/qvm-sync-clock
b024ecca338ba6643e09952fba5430737f41a20a79ecf91230841e7a9466c1b7  /root/e2e/P/new/qubes.GetDate
d6651b189c8401380aca554f4da91a9441df4a6b45f7eb9b095a3f4d071e75d5  /root/e2e/P/new/qvm-sync-clock
no lock files in /run/qubes yet

### create throwaway qubes  [08:39:55]
created e2e-p-clock
created e2e-p-c1
created e2e-p-c2
created e2e-p-c3
created e2e-p-c4
created e2e-p-c5
created e2e-p-c6
e2e-p-c1
e2e-p-c2
e2e-p-c3
e2e-p-c4
e2e-p-c5
e2e-p-c6
e2e-p-clock

### clock qube: qubes.GetDate wrapper with a mode switch (normal answers like stock)  [08:40:19]
-rwxr-xr-x. 1 root root 891 Sep 15 00:00 /etc/qubes-rpc/qubes.GetDate
#!/usr/bin/sh --
#
# The Qubes OS Project, http://www.qubes-os.org
#
#
# This program is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License
# as published by the Free Software Foundation; either version 2
# of the License, or (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program; if not, write to the Free Software
# Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301, USA.

export LC_ALL=C
case ${1-} in
'') exec date -u -Iseconds;;
nanosecond|nanoseconds|ns|*) exec date -u -Ins;;
esac
clock qube mode: normal
clockvm now: e2e-p-clock
```
</details>

<details><summary>(a) 60 callers at once, clock qube normal and slow: main, earlier PR head, this PR</summary>

```

### (a) healthy clock qube, 6 qubes x 10 calls at once (60 callers)  [08:40:43]
clock qube mode: normal
installed main: f5d19dec3b2d 2d5d7bd783e3 
variant=main clock=normal wall=1688 ms
  e2e-p-c1: ok=10 rc= 10 0
  e2e-p-c2: ok=10 rc= 10 0
  e2e-p-c3: ok=10 rc= 10 0
  e2e-p-c4: ok=10 rc= 10 0
  e2e-p-c5: ok=10 rc= 10 0
  e2e-p-c6: ok=10 rc= 10 0
  TOTAL got a valid date: 60
installed oldhead: 121782a03c94 c8ed25a2bc9d 
variant=oldhead clock=normal wall=3521 ms
  e2e-p-c1: ok=10 rc= 10 0
  e2e-p-c2: ok=10 rc= 10 0
  e2e-p-c3: ok=10 rc= 10 0
  e2e-p-c4: ok=10 rc= 10 0
  e2e-p-c5: ok=10 rc= 10 0
  e2e-p-c6: ok=10 rc= 10 0
  TOTAL got a valid date: 60
installed new: b024ecca338b d6651b189c84 
variant=new clock=normal wall=4419 ms
  e2e-p-c1: ok=10 rc= 10 0
  e2e-p-c2: ok=10 rc= 10 0
  e2e-p-c3: ok=10 rc= 10 0
  e2e-p-c4: ok=10 rc= 10 0
  e2e-p-c5: ok=10 rc= 10 0
  e2e-p-c6: ok=10 rc= 10 0
  TOTAL got a valid date: 60
clock qube mode: slow
installed main: f5d19dec3b2d 2d5d7bd783e3 
variant=main clock=slow wall=2167 ms
  e2e-p-c1: ok=6 rc= 10 0
  e2e-p-c2: ok=4 rc= 10 0
  e2e-p-c3: ok=6 rc= 10 0
  e2e-p-c4: ok=7 rc= 10 0
  e2e-p-c5: ok=5 rc= 10 0
  e2e-p-c6: ok=3 rc= 10 0
  TOTAL got a valid date: 31
installed oldhead: 121782a03c94 c8ed25a2bc9d 
variant=oldhead clock=slow wall=11392 ms
  e2e-p-c1: ok=2 rc= 2 0 8 1
  e2e-p-c2: ok=2 rc= 2 0 8 1
  e2e-p-c3: ok=4 rc= 4 0 6 1
  e2e-p-c4: ok=4 rc= 4 0 6 1
  e2e-p-c5: ok=0 rc= 10 1
  e2e-p-c6: ok=2 rc= 2 0 8 1
  TOTAL got a valid date: 14
installed new: b024ecca338b d6651b189c84 
variant=new clock=slow wall=41452 ms
  e2e-p-c1: ok=10 rc= 10 0
  e2e-p-c2: ok=10 rc= 10 0
  e2e-p-c3: ok=10 rc= 10 0
  e2e-p-c4: ok=10 rc= 10 0
  e2e-p-c5: ok=10 rc= 10 0
  e2e-p-c6: ok=10 rc= 10 0
  TOTAL got a valid date: 60
clock qube mode: normal
```
</details>

<details><summary>(b) clock qube never answers, 30 callers: stalled qrexec-client count</summary>

```

### (b) stalled clock qube (service never answers), 6 qubes x 5 calls at once (30 callers)  [08:47:32]
clock qube mode: hang (wanted hang)
installed main: f5d19dec3b2d 2d5d7bd783e3 
variant=main stalled dom0 qrexec-client for qubes.GetDate: t=5s:24 t=15s:24 t=30s:24 t=45s:24 t=60s:24 t=75s:24 max=24
  dom0 qubes.GetDate processes still alive: 24
  e2e-p-c1: ok=0 rc= 3 0 2 124
  e2e-p-c2: ok=0 rc= 1 0 4 124
  e2e-p-c3: ok=0 rc= 1 0 4 124
  e2e-p-c4: ok=0 rc= 5 124
  e2e-p-c5: ok=0 rc= 5 124
  e2e-p-c6: ok=0 rc= 1 0 4 124
  TOTAL got a valid date: 0
  after cleanup: 1 stalled
installed oldhead: 121782a03c94 c8ed25a2bc9d 
variant=oldhead stalled dom0 qrexec-client for qubes.GetDate: t=5s:1 t=15s:0 t=30s:0 t=45s:0 t=60s:0 t=75s:0 max=1
  dom0 qubes.GetDate processes still alive: 0
  e2e-p-c1: ok=0 rc= 5 1
  e2e-p-c2: ok=0 rc= 5 1
  e2e-p-c3: ok=0 rc= 5 1
  e2e-p-c4: ok=0 rc= 5 1
  e2e-p-c5: ok=0 rc= 5 1
  e2e-p-c6: ok=0 rc= 5 1
  TOTAL got a valid date: 0
  after cleanup: 0 stalled
installed new: b024ecca338b d6651b189c84 
variant=new stalled dom0 qrexec-client for qubes.GetDate: t=5s:1 t=15s:1 t=30s:1 t=45s:1 t=60s:1 t=75s:1 max=1
  dom0 qubes.GetDate processes still alive: 2
  e2e-p-c1: ok=0 rc= 5 1
  e2e-p-c2: ok=0 rc= 5 1
  e2e-p-c3: ok=0 rc= 5 1
  e2e-p-c4: ok=0 rc= 5 1
  e2e-p-c5: ok=0 rc= 5 1
  e2e-p-c6: ok=0 rc= 5 1
  TOTAL got a valid date: 0
  after cleanup: 0 stalled
clock qube mode: normal (wanted normal)
```
</details>

<details><summary>(c) clockvm = dom0</summary>

```

### (c) clockvm = dom0 (temporarily)  [08:53:00]
clockvm now: dom0
installed main: f5d19dec3b2d 2d5d7bd783e3 
-- qube calls qubes.GetDate (stderr of the dom0 service is in the journal)
rc=1 out=
Dec 12 08:53:01 dom0 qrexec-policy-daemon[219878]: qrexec: qubes.GetDate+nanoseconds: e2e-p-c1 -> @default: allowed to dom0
-- dom0 qvm-sync-clock (as cron runs it)
Invalid date length (expected 26 or 36 bytes, got 0), aborting!
qvm-sync-clock rc=1
installed oldhead: 121782a03c94 c8ed25a2bc9d 
-- qube calls qubes.GetDate (stderr of the dom0 service is in the journal)
rc=1 out=
Dec 12 08:53:02 dom0 sudo[368562]:     root : PWD=/root/e2e/P ; USER=user ; COMMAND=/etc/qubes-rpc/qubes.GetDate nanoseconds
Dec 12 08:53:02 dom0 qrexec-policy-daemon[219878]: qrexec: qubes.GetDate+nanoseconds: e2e-p-c1 -> @default: allowed to dom0
-- dom0 qvm-sync-clock (as cron runs it)
Traceback (most recent call last):
  File "/usr/bin/qvm-sync-clock", line 201, in <module>
    main()
    ~~~~^^
  File "/usr/bin/qvm-sync-clock", line 194, in main
    _sync_clock()
    ~~~~~~~~~~~^^
  File "/usr/bin/qvm-sync-clock", line 130, in _sync_clock
    untrusted_date_out = _read_clockvm_date(clockvm, CLOCKVM_TIMEOUT)
  File "/usr/bin/qvm-sync-clock", line 61, in _read_clockvm_date
    if clockvm.klass != "AdminVM":
       ^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/vm/__init__.py", line 485, in klass
    assert vm_list_data.count(b"\n") == 1
           ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError
qvm-sync-clock rc=1
installed new: b024ecca338b d6651b189c84 
-- qube calls qubes.GetDate (stderr of the dom0 service is in the journal)
rc=0 out=2026-12-12T08:53:03,996303067+00:00
Dec 12 08:53:03 dom0 qrexec-policy-daemon[219878]: qrexec: qubes.GetDate+nanoseconds: e2e-p-c1 -> @default: allowed to dom0
-- dom0 qvm-sync-clock (as cron runs it)
qvm-sync-clock rc=0
clockvm back to: e2e-p-clock

### (c2) stock qubes.GetDate run directly as the dom0 service user with clockvm=dom0
  File "/usr/lib/python3.13/site-packages/qubesadmin/vm/__init__.py", line 485, in klass
    assert vm_list_data.count(b"\n") == 1
           ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError
rc=1
-- new
2026-12-12T08:54:42,619144380+00:00
rc=0
clockvm back: e2e-p-clock
```
</details>

<details><summary>(d) qvm-sync-clock with a healthy and a stalled clock qube; normal single calls</summary>

```

### (d) normal qvm-sync-clock with the healthy clock qube  [08:53:13]
clock qube mode: normal (wanted normal)
installed main: f5d19dec3b2d 2d5d7bd783e3 
variant=main qvm-sync-clock rc=0 took=104 ms
installed oldhead: 121782a03c94 c8ed25a2bc9d 
variant=oldhead qvm-sync-clock rc=0 took=987 ms
installed new: b024ecca338b d6651b189c84 
variant=new qvm-sync-clock rc=0 took=987 ms
-- stalled clock qube: qvm-sync-clock
clock qube mode: hang (wanted hang)
installed main: f5d19dec3b2d 2d5d7bd783e3 
variant=main qvm-sync-clock rc=124 (124 = still waiting after 40 s) took=40016 ms stalled-left=1
installed new: b024ecca338b d6651b189c84 
Invalid date length (expected 26 or 36 bytes, got 0), aborting!
variant=new qvm-sync-clock rc=1 (124 = still waiting after 40 s) took=10068 ms stalled-left=0
clock qube mode: normal (wanted normal)
-- single call from a qube with the new version (normal use)
installed new: b024ecca338b d6651b189c84 
2026-12-12T08:54:11+00:00
2026-12-12T08:54:11,616492750+00:00
-rw------- 1 user qubes 0 Dec 12 08:40 /run/qubes/qubes.GetDate.lock

# qvm-sync-clock repeated (it sets the clock it is timed with, so only rc matters)
main rc=0 1168 ms
new rc=0 992 ms
main rc=0 994 ms
new rc=0 994 ms
main rc=0 996 ms
new rc=0 993 ms
```
</details>

<details><summary>Restore (files back, rpm -V clean, clockvm default, qubes removed)</summary>

```

### restore  [08:55:19]
f5d19dec3b2d13ca6f468cfd6ffe497ba271b9d5a49f512c4b73a4c602b40a79  /etc/qubes-rpc/qubes.GetDate
2d5d7bd783e32f061d61b4d0599fab080ba36f4789956aac32e0db2e68dcff74  /usr/bin/qvm-sync-clock
.......T.    /etc/qubes-rpc/qubes.GetDate
.......T.    /usr/bin/qvm-sync-clock
clockvm: '' (D)
removed e2e-p-clock
removed e2e-p-c1
removed e2e-p-c2
removed e2e-p-c3
removed e2e-p-c4
removed e2e-p-c5
removed e2e-p-c6
default-dvm
dom0
e2e-k1a-gpga
e2e-k1a-gpgb
e2e-k1a-kpapp
e2e-k1a-kpvault
e2e-k1a-shot
e2e-k1a-tpl
e2e-k1a-usb
e2e-k1a-vault
e2e-q-client
e2e-q-fw
e2e-q-net
fedora-44-xfce
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  4080     6     r-----   12370.4
e2e-q-net                                  492   384     2     -b----      20.7
e2e-k1a-usb                                531  3984     2     -b----      11.7
e2e-q-fw                                   532    64     1     -b----       0.1
e2e-q-client                               533   384     2     -b----       6.7
rpm -V: qubes.GetDate and qvm-sync-clock match the package (content, mode, mtime)
-rwxr-xr-x 1 root root 1780 Oct 17 00:00 /etc/qubes-rpc/qubes.GetDate
-rwxr-xr-x 1 root root 3249 Oct 17 00:00 /usr/bin/qvm-sync-clock
no lock files left
clockvm                   D  None
```
</details>

<details><summary>Unit tests: new tests on main, on commit 1, on commit 2; black and pylint (CI commands)</summary>

```
# test commits e56dd893/79a87d0b have the same trees as b70dffeb/d70e16bf
base=d6f47cb426bfe65aff8cc444d37cde7e147d5c3d c1=e56dd8935d83b79c7a7622b613108f5fc50c7b62 c2=79a87d0b5bd19016fdcd6d1e71ad13d04a85acf1
---- scripts from base-scripts, tests from 79a87d0b
/usr/lib64/python3.14/unittest/mock.py:697: AttributeError
E       AssertionError: 4.9929174449061975 not less than 2
qubes/tests/rpc_getdate.py:133: AssertionError
FAILED qubes/tests/rpc_getdate.py::TC_00_GetDate::test_000_getdate_dom0_clockvm
FAILED qubes/tests/rpc_getdate.py::TC_00_GetDate::test_001_getdate_clockvm_timeout
FAILED qubes/tests/rpc_getdate.py::TC_00_GetDate::test_002_getdate_one_request_at_a_time
FAILED qubes/tests/rpc_getdate.py::TC_00_GetDate::test_010_sync_clock_clockvm_timeout
4 failed in 7.17s
---- scripts from commit1, tests from e56dd893
1 passed in 0.09s
---- scripts from commit1-scripts, tests from 79a87d0b
E       AssertionError: 805521.201288887 not greater than or equal to 805521.8000953309
qubes/tests/rpc_getdate.py:118: AssertionError
E       AssertionError: 4.979472031001933 not less than 2
qubes/tests/rpc_getdate.py:133: AssertionError
FAILED qubes/tests/rpc_getdate.py::TC_00_GetDate::test_001_getdate_clockvm_timeout
FAILED qubes/tests/rpc_getdate.py::TC_00_GetDate::test_002_getdate_one_request_at_a_time
FAILED qubes/tests/rpc_getdate.py::TC_00_GetDate::test_010_sync_clock_clockvm_timeout
3 failed, 1 passed in 10.95s
---- scripts from commit2, tests from 79a87d0b
4 passed in 2.57s
---- also run the existing rpc_import tests and the tests/__init__ registration on commit2
........                                                                 [100%]
8 passed in 4.31s
qubes/tests/__init__.py:1918:        "qubes.tests.rpc_getdate",
rpm_spec/core-dom0.spec.in:471:%{python3_sitelib}/qubes/tests/rpc_getdate.py
---- 5 repeated runs of commit2 tests (timing stability)
4 passed in 3.28s
4 passed in 1.92s
4 passed in 1.77s
4 passed in 2.47s
4 passed in 1.80s
---- CI lint: black -l80 --check qubes (as .lint job, DIR=qubes)
All done! ✨ 🍰 ✨
135 files would be left unchanged.
---- CI checks:pylint: python3 -m pylint qubes (only the new test module, and full run summary)
---- py_compile scripts
ok
black black, 26.5.1 (compiled: no); pylint 4.0.5; Python 3.14.10
```
</details>

Related to QubesOS/qubes-issues#11373

Written with AI assistance.