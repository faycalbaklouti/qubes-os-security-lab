Title: api: limit the number of entries in qubes.FeaturesRequest [bug:low]

Any running qube can stall `qubesd` for tens of seconds and bloat `qubes.xml` by writing thousands of `/features-request/` entries into its own QubesDB and calling `qubes.FeaturesRequest` (allowed for `@anyvm` by default policy). Reject requests with more than `MAX_FEATURES_REQUEST` (`1024`) entries before reading their values.

`qubes_features_request()` reads each key under `/features-request/` synchronously inside the `qubesd` event loop, and `SupportedFeaturesExtension.supported_rpc()` stores every `supported-rpc.*=1` entry on the calling qube (including AppVMs and disposables). Standard templates advertise 70 to 83 entries (`debian-13-xfce`: 70, `fedora-44-xfce`: 74, `whonix-gateway-18`: 79, `whonix-workstation-18`: 83; Windows QWT uses `qubes.NotifyTools` with 5 fixed keys), so 1024 leaves over 12x headroom. Individual key lengths (`< 64` bytes) and value lengths (`< 3072` bytes) are already bounded by `qubesdb-daemon`, and `supported_rpc()` replaces prior `supported-rpc.*` entries rather than accumulating across calls.

Tested end to end on Qubes OS 4.3.2 (`dom0` kernel `6.18.66-2.qubes.fc41`, Xen `4.19.6`, `qubes-db-dom0-4.3.3-1.fc41`, KSM off in `dom0`) by building Fedora 41 RPMs of `main` base (`d6f47cb4`) and this commit (`84dc557e`), plus a supporting bare-metal Qubes OS 4.3.2 run (`qubes-core-dom0-4.3.53-1.fc41`, KSM off). Full logs and patch: [proof README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/ad8449b9b08116d13cde1e12920967a89034e66d/proofs/QubesOS__qubes-core-admin__features-request-limit/README.md).

| Run | Input from unprivileged AppVM | `qubes.FeaturesRequest` | Concurrent `qubesd` / cross-qube wait | Stored `supported-rpc.*` / `qubes.xml` |
|---|---|---|---|---|
| Built `main` base RPM (`4.4.1-1.u7vbase`, nested lab) | 20,000 entries | `rc=0` in `24.31 s` | `dom0` `admin.vm.List` max `24,251 ms` (median `180 ms`); second-qube qrexec timed out at `120,090 ms` | `20,000` stored; `69 KB -> 1.38 MB` |
| Built PR RPM (`4.4.1-1.u7v84dc557e`, nested lab) | 20,000 entries | `rc=2` in `0.34 s` | `dom0` `admin.vm.List` max `434 ms` (median `229 ms`, 40/40 `rc=0`)* | `0` stored; `69 KB` (unchanged) |
| Boundary & CLI regression (`4.4.1-1.u7v84dc557e`) | `1025` / `1024` / `qvm-features-request --commit` (85 entries, 3 `supported-rpc.*`) | `1025`: `rc=2` (`0.39 s`); `1024`: `rc=0` (`1.48 s`); `85`: `rc=0` | normal | `1025`: `0`; `1024`: `1024`; `85`: 3 `supported-rpc.*` stored |
| Bare-metal 4.3.2 (`4.3.53-1.fc41`, KSM off) | 60,000 entries (before -> after) | `24.60 s` (`rc=0`) -> `0.34 s` (`rc=1`) | second-qube `GetRandomizedTime` max `24,150 ms` (median `22 ms`) -> max `61 ms` (median `26 ms`) | `60,000` stored (`3.50 MB`) -> `0` added |

*Note on the nested-lab `AFTER` run: during the preceding unpatched `main` base run, the secondary `sys-net` `qvm-run` probe timed out at `120,090 ms` (`rc=1`), leaving its `qvm-run` wrapper wedged during the `AFTER` round (where `dom0` `admin.vm.List` completed 40/40 samples at max `434 ms`); on bare metal the secondary qube probe completed 75/75 samples during the refused flood at max `61 ms`.

Unit and lint checks in Fedora 43 (`Python 3.14.10`): `test_004_features_request_too_many` fails on unpatched `main` and all 23 tests in `qubes/tests/api_misc.py` pass with this commit (`pylint 4.2.0` `10.00/10`, `black --check -l 80`, `mypy`). Affects `release4.3` as well (`enforce()` there omits `reason=`). Not tested on Qubes 4.2 or during a live `TemplateVM` package upgrade.

<details><summary>Before: stock 4.3.53 & built main base (d6f47cb4) RPMs on Qubes OS 4.3.2</summary>

```text
host=dom0 boot_id=67a87fa9-1d40-4abe-a6a0-7488be1aa60a ksm=0 date=2026-12-12T17:22:45Z
6.18.66-2.qubes.fc41.x86_64
xen_version            : 4.19.6
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-db-dom0-4.3.3-1.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
python3-qubesadmin-4.3.36-1.fc41.noarch
25:qubes.FeaturesRequest   *           @anyvm	        dom0	    allow
--- Acquiring /root/e2e/LOCK for RPM swap & qubesd stall test ---
--- Pre-swap rpm -V qubes-core-dom0 ---
.M.......    /var/run/qubes

=== ROUND: BEFORE-STOCK-4.3.53 (entries=20000, rpm=qubes-core-dom0-4.3.53-1.fc41.noarch) ===
before: qubes.xml_bytes=69161 atk_supported_rpc=0
entries=20000 qdb_write_s=41.77 features_request_rc=0 features_request_s=13.42
victim_samples=150 median_ms=61 max_ms=205 max_at=17:33:59 max_rc=0
  top_sample ts=17:33:39 call_ms=121 rc=0
  top_sample ts=17:33:58 call_ms=183 rc=0
  top_sample ts=17:33:59 call_ms=205 rc=0
dom0_admin_samples=99 median_ms=199 max_ms=400 max_at=17:33:59 max_rc=0
after:  qubes.xml_bytes=1318051 atk_supported_rpc=20000
reset:  qubes.xml_bytes=69161 atk_supported_rpc=0
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-core-dom0-4.4.1-1.u7vbase.fc41  ########################################
Cleaning up / removing...
qubes-core-dom0-4.3.53-1.fc41         ########################################
active

=== ROUND: BEFORE-MAIN-BASE-d6f47cb4 (entries=20000, rpm=qubes-core-dom0-4.4.1-1.u7vbase.fc41.noarch) ===
before: qubes.xml_bytes=68958 atk_supported_rpc=0
entries=20000 qdb_write_s=33.88 features_request_rc=0 features_request_s=24.31
victim_samples=4 median_ms=143 max_ms=120090 max_at=17:37:00 max_rc=1
  top_sample ts=17:34:59 call_ms=86 rc=0
  top_sample ts=17:35:00 call_ms=143 rc=0
  top_sample ts=17:37:00 call_ms=120090 rc=1
dom0_admin_samples=92 median_ms=180 max_ms=24251 max_at=17:35:57 max_rc=0
after:  qubes.xml_bytes=1377848 atk_supported_rpc=20000
reset:  qubes.xml_bytes=68958 atk_supported_rpc=0
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-core-dom0-4.4.1-1.u7v84dc557e.fc########################################
Cleaning up / removing...
qubes-core-dom0-4.4.1-1.u7vbase.fc41  ########################################
active
```

</details>

<details><summary>After, boundary (1024/1025), CLI regression (85 entries) & restore: built PR RPM (84dc557e)</summary>

```text
=== ROUND: AFTER-MAIN-FIX-84dc557e (entries=20000, rpm=qubes-core-dom0-4.4.1-1.u7v84dc557e.fc41.noarch) ===
before: qubes.xml_bytes=68958 atk_supported_rpc=0
entries=20000 qdb_write_s=77.41 features_request_rc=2 features_request_s=0.34
dom0_admin_samples=40 median_ms=229 max_ms=434 max_at=17:38:03 max_rc=0
after:  qubes.xml_bytes=68958 atk_supported_rpc=0

=== BOUNDARY & REGRESSION CHECKS ON 4.4.1-1.u7v84dc557e ===
--- Boundary 1025 entries (must fail with rc=1, 0 stored) ---
entries=1025 qdb_write_s=1.58 features_request_rc=2 features_request_s=0.39
atk_supported_rpc=0
--- Boundary 1024 entries (must succeed with rc=0, 1024 stored) ---
entries=1024 qdb_write_s=1.47 features_request_rc=0 features_request_s=1.48
atk_supported_rpc=1024
reset:  qubes.xml_bytes=70400 atk_supported_rpc=0
--- Normal-use regression: qvm-features-request CLI with 85 entries (typical template size) & 3 AppVM supported-rpc entries ---
qvm_features_request_rc=0
EMERGENCY RESTORE stock RPM from qubes-core-dom0-4.4.1-1.u7v84dc557e.fc41.noarch
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-core-dom0-4.3.53-1.fc41         ########################################
Cleaning up / removing...
qubes-core-dom0-4.4.1-1.u7v84dc557e.fc########################################

=== atk features stored during 84dc557e regression check ===
supported-rpc.qubes.TestOne    1
supported-rpc.qubes.TestThree  1
supported-rpc.qubes.TestTwo    1
=== cleaning up e2e-u7v-atk ===
=== post-cleanup host verification ===
qubes-core-dom0-4.3.53-1.fc41.noarch
.M.......    /var/run/qubes
active
qubes.xml_bytes=67436
```

</details>

<details><summary>Supporting bare-metal Qubes OS 4.3.2 cross-qube latency (before & after) and template feature counts</summary>

```text
host=dom0 boot_id=67a87fa9-1d40-4abe-a6a0-7488be1aa60a date=2026-12-12T16:47:00Z
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch
qubes-desktop-linux-common-4.3.1-1.fc41.noarch
--- 1. Real template feature counts on nested-lab dom0 ---
fedora-44-xfce: total_features=92 postinstall_requested=74 supported_rpc=45
debian-13-xfce: total_features=88 postinstall_requested=70 supported_rpc=42
whonix-gateway-18: total_features=96 postinstall_requested=79 supported_rpc=45
whonix-workstation-18: total_features=98 postinstall_requested=83 supported_rpc=47

== host bare-metal host 2 boot_id ef0697c8-6fe4-404b-a5cb-a2e10a927de9 date 2026-12-12T15:48:29Z
qubes-core-dom0-4.3.53-1.fc41.noarch
== victim e2e-u7-b times 'qrexec-client-vm dom0 qubes.GetRandomizedTime' 5x per second; attacker e2e-u7-a sends 20000 new entries
== 15:48:34 attacker starts
entries=20000 qubesdb_write_s=4.75 features_request_rc=0 features_request_s=24.60
== 15:49:04 attacker done
== victim calls: 65 samples; median 22 ms; slowest:
15:49:08 call_ms=76 rc=0
15:49:04 call_ms=119 rc=0
15:48:39 call_ms=24150 rc=0
== supported-rpc.* on e2e-u7-a now: 60000; qubes.xml bytes 3495877

== 2026-12-12T16:16:31Z host bare-metal host 2 boot_id ef0697c8-6fe4-404b-a5cb-a2e10a927de9
qubes-core-dom0-4.3.53-1.fc41.noarch
== 2026-12-12T16:16:31Z suspended dm devices before: 0
missing     /usr/lib/python3.13/site-packages/qubes/vm/__pycache__/qubesvm.cpython-313.opt-1.pyc
..5....T.    /usr/lib/python3.13/site-packages/qubes/vm/__pycache__/qubesvm.cpython-313.pyc
missing     /usr/lib/python3.13/site-packages/qubes/vm/mix/__pycache__/net.cpython-313.opt-1.pyc
..5....T.    /usr/lib/python3.13/site-packages/qubes/vm/mix/__pycache__/net.cpython-313.pyc
.M.......    /var/run/qubes
== 2026-12-12T16:16:31Z ##### finding-02 BEFORE (stock files, same lock window)
== 16:16:31 host bare-metal host 2 boot_id ef0697c8-6fe4-404b-a5cb-a2e10a927de9
qubes-core-dom0-4.3.53-1.fc41.noarch
== 16:16:32 template e2e-u7-dvm: default_dispvm=e2e-u7-dvm2 service.u7-old=1 service.u7-new=
== 16:16:42 waiting preloaded disposable: 'disp4450' state=Paused default_dispvm=e2e-u7-dvm2
== 16:16:42 admin now changes the template: default_dispvm -> none, removes service.u7-old, adds service.u7-new
== 16:16:43 template e2e-u7-dvm: default_dispvm='' service.u7-old='' service.u7-new=1
== 16:16:43 sleep 40 (qubesd refreshes outdated preloads 30 s after a template property change)
== 16:17:23 preload list now: 'disp4450'
== 16:17:23 request a disposable of e2e-u7-dvm (as a user would: qvm-run --dispvm)
disposable hostname: disp4450
qubesdb /qubes-service/: u7-old 
== 16:17:30 running disposable disp4450: was_the_waiting_preload=yes default_dispvm=e2e-u7-dvm2 features: service.u7-old 1;
== 16:17:37 a disposable created after the change, for comparison (preloading off)
disposable hostname: disp5694
qubesdb /qubes-service/: u7-new 
== 16:18:00 done
== 2026-12-12T16:18:01Z patched files in place, qubesd active
3de1dbb1a544cccbe090ee2938255d033531c799566295cf0e07d8bbf639f7fd  /usr/lib/python3.13/site-packages/qubes/api/misc.py
5683f116bb747c8ec30382c04eba17635fe096e42c39f6808b49ca062b7d5f57  /usr/lib/python3.13/site-packages/qubes/vm/dispvm.py
5fdcde70204b4a1da5251dc33002b6008260823f58a831ff0e5f33b6e86cb756  /usr/lib/python3.13/site-packages/qubes/vm/mix/dvmtemplate.py
== 2026-12-12T16:18:01Z ##### finding-01 AFTER: same request from e2e-u7-a (its QubesDB still holds 60000 entries)
== host bare-metal host 2 boot_id ef0697c8-6fe4-404b-a5cb-a2e10a927de9 date 2026-12-12T16:18:01Z
qubes-core-dom0-4.3.53-1.fc41.noarch
== victim e2e-u7-b times 'qrexec-client-vm dom0 qubes.GetRandomizedTime' 5x per second; attacker e2e-u7-a sends 20000 new entries
== 16:18:06 attacker starts
entries=20000 qubesdb_write_s=8.15 features_request_rc=1 features_request_s=0.34
== 16:18:15 attacker done
== victim calls: 75 samples; median 26 ms; slowest:
16:18:04 call_ms=59 rc=0
16:18:04 call_ms=61 rc=0
16:18:05 call_ms=61 rc=0
== supported-rpc.* on e2e-u7-a now: 60000; qubes.xml bytes 3499099
== 2026-12-12T16:18:37Z ##### finding-01 regression: a small request (3 entries) from e2e-u7-b
features_request_rc=0
== 2026-12-12T16:18:38Z supported-rpc.* on e2e-u7-b: supported-rpc.u7ok.3 1;supported-rpc.u7ok.1 1;supported-rpc.u7ok.2 1;
== 2026-12-12T16:18:38Z ##### finding-02 AFTER
== 16:18:38 host bare-metal host 2 boot_id ef0697c8-6fe4-404b-a5cb-a2e10a927de9
qubes-core-dom0-4.3.53-1.fc41.noarch
== 16:18:39 template e2e-u7-dvm: default_dispvm=e2e-u7-dvm2 service.u7-old=1 service.u7-new=
== 16:18:48 waiting preloaded disposable: 'disp5098' state=Paused default_dispvm=e2e-u7-dvm2
== 16:18:48 admin now changes the template: default_dispvm -> none, removes service.u7-old, adds service.u7-new
== 16:18:49 template e2e-u7-dvm: default_dispvm='' service.u7-old='' service.u7-new=1
== 16:18:49 sleep 40 (qubesd refreshes outdated preloads 30 s after a template property change)
== 16:19:29 preload list now: 'disp7487'
== 16:19:29 request a disposable of e2e-u7-dvm (as a user would: qvm-run --dispvm)
disposable hostname: disp7487
```

</details>

<details><summary>Unit tests (failing before, 23 passed after) and pylint / black / mypy</summary>

```text
Python 3.14.10
pylint 4.2.0
--- black --check -l 80 ---
--- pylint ---


Report
======
65 statements analysed.

Statistics by type
------------------

+---------+-------+-----------+-----------+------------+---------+
|type     |number |old number |difference |%documented |%badname |
+=========+=======+===========+===========+============+=========+
|module   |1      |NC         |NC         |100.00      |0.00     |
+---------+-------+-----------+-----------+------------+---------+
|class    |1      |NC         |NC         |0.00        |0.00     |
+---------+-------+-----------+-----------+------------+---------+
|method   |4      |NC         |NC         |75.00       |0.00     |
+---------+-------+-----------+-----------+------------+---------+
|function |0      |NC         |NC         |0           |0        |
+---------+-------+-----------+-----------+------------+---------+



External dependencies
---------------------
::

    qubes 
      \-vm 
        \-dispvm (qubes.api.misc)
        \-qubesvm (qubes.api.misc)



193 lines have been analyzed

Raw metrics
-----------

+----------+-------+------+---------+-----------+
|type      |number |%     |previous |difference |
+==========+=======+======+=========+===========+
|code      |111    |57.51 |NC       |NC         |
+----------+-------+------+---------+-----------+
|docstring |37     |19.17 |NC       |NC         |
+----------+-------+------+---------+-----------+
|comment   |28     |14.51 |NC       |NC         |
+----------+-------+------+---------+-----------+
|empty     |17     |8.81  |NC       |NC         |
+----------+-------+------+---------+-----------+



Duplication
-----------

+-------------------------+------+---------+-----------+
|                         |now   |previous |difference |
+=========================+======+=========+===========+
|nb duplicated lines      |0     |NC       |NC         |
+-------------------------+------+---------+-----------+
|percent duplicated lines |0.000 |NC       |NC         |
+-------------------------+------+---------+-----------+



Messages by category
--------------------

+-----------+-------+---------+-----------+
|type       |number |previous |difference |
+===========+=======+=========+===========+
|convention |0      |NC       |NC         |
+-----------+-------+---------+-----------+
|refactor   |0      |NC       |NC         |
+-----------+-------+---------+-----------+
|warning    |0      |NC       |NC         |
+-----------+-------+---------+-----------+
|error      |0      |NC       |NC         |
+-----------+-------+---------+-----------+



Messages
--------

+-----------+------------+
|message id |occurrences |
+===========+============+




------------------------------------
Your code has been rated at 10.00/10

--- mypy ---
qubes/api/admin.py:1846: note: By default the bodies of untyped functions are not checked, consider using --check-untyped-defs  [annotation-unchecked]
Success: no issues found in 1 source file
--- pytest AFTER (84dc557e) ---
============================= test session starts ==============================
platform linux -- Python 3.14.10, pytest-9.2.0, pluggy-1.7.0 -- /usr/bin/python3
rootdir: /tmp/s
configfile: setup.cfg
plugins: platformdirs-4.14.10
collecting ... collected 23 items

qubes/tests/api_misc.py::TC_00_API_Misc::test_000_features_request PASSED [  4%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_001_features_request_empty PASSED [  8%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_002_features_request_invalid1 PASSED [ 13%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_003_features_request_invalid2 PASSED [ 17%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_004_features_request_too_many PASSED [ 21%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_005_features_request_max PASSED [ 26%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_010_notify_tools PASSED    [ 30%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_013_notify_tools_no_version PASSED [ 34%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_015_notify_tools_invalid_value_qrexec PASSED [ 39%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_016_notify_tools_invalid_value_gui PASSED [ 43%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_017_notify_tools_non_ascii PASSED [ 47%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_020_notify_updates_standalone PASSED [ 52%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_021_notify_updates_standalone2 PASSED [ 56%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_022_notify_updates_invalid PASSED [ 60%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_023_notify_updates_invalid2 PASSED [ 65%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_024_notify_updates_template_based_no_updates PASSED [ 69%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_025_notify_updates_template_based PASSED [ 73%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_026_notify_updates_template_based_outdated PASSED [ 78%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_027_notify_updates_deferred_template_based_template_running PASSED [ 82%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_027_notify_updates_template_based_template_running PASSED [ 86%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_028_notify_updates_deferred_template_based_dispvm PASSED [ 91%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_028_notify_updates_template_based_dispvm PASSED [ 95%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_030_notify_updates_standalone PASSED [100%]

============================== 23 passed in 1.45s ==============================
--- pytest BEFORE (unpatched misc.py, literal 1024/1025 behavioral check) ---
============================= test session starts ==============================
platform linux -- Python 3.14.10, pytest-9.2.0, pluggy-1.7.0 -- /usr/bin/python3
rootdir: /tmp/s
configfile: setup.cfg
plugins: platformdirs-4.14.10
collecting ... collected 23 items

qubes/tests/api_misc.py::TC_00_API_Misc::test_000_features_request PASSED [  4%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_001_features_request_empty PASSED [  8%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_002_features_request_invalid1 PASSED [ 13%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_003_features_request_invalid2 PASSED [ 17%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_004_features_request_too_many FAILED [ 21%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_005_features_request_max PASSED [ 26%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_010_notify_tools PASSED    [ 30%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_013_notify_tools_no_version PASSED [ 34%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_015_notify_tools_invalid_value_qrexec PASSED [ 39%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_016_notify_tools_invalid_value_gui PASSED [ 43%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_017_notify_tools_non_ascii PASSED [ 47%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_020_notify_updates_standalone PASSED [ 52%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_021_notify_updates_standalone2 PASSED [ 56%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_022_notify_updates_invalid PASSED [ 60%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_023_notify_updates_invalid2 PASSED [ 65%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_024_notify_updates_template_based_no_updates PASSED [ 69%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_025_notify_updates_template_based PASSED [ 73%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_026_notify_updates_template_based_outdated PASSED [ 78%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_027_notify_updates_deferred_template_based_template_running PASSED [ 82%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_027_notify_updates_template_based_template_running PASSED [ 86%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_028_notify_updates_deferred_template_based_dispvm PASSED [ 91%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_028_notify_updates_template_based_dispvm PASSED [ 95%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_030_notify_updates_standalone PASSED [100%]

=================================== FAILURES ===================================
______________ TC_00_API_Misc.test_004_features_request_too_many _______________

    def test_004_features_request_too_many(self):
        qdb_entries = {
            f"/features-request/supported-rpc.test.{i}": b"1"
            for i in range(1024 + 1)
        }
        self.configure_qdb(qdb_entries)
>       with self.assertRaisesRegex(
            qubes.exc.ProtocolError, "Too many requested features"
        ):
E       AssertionError: ProtocolError not raised

qubes/tests/api_misc.py:156: AssertionError
=========================== short test summary info ============================
FAILED qubes/tests/api_misc.py::TC_00_API_Misc::test_004_features_request_too_many
========================= 1 failed, 22 passed in 1.55s =========================
```

</details>

Written with AI assistance.
