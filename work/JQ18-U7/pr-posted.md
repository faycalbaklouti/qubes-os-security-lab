Any qube can call `qubes.FeaturesRequest` (the default policy allows `@anyvm`). If it first writes tens of thousands of keys under `/features-request/` in its own QubesDB, one call blocks qubesd for about 24 seconds and saves every `supported-rpc.*` key into `qubes.xml`. This change refuses requests with more than 1024 keys, before any value is read.

`qubes_features_request()` reads each key with a separate synchronous QubesDB call inside the qubesd event loop, and `supported_rpc()` stores every `supported-rpc.*=1` key as a feature of the caller, including AppVMs and disposables. Real templates send 70 to 83 keys (debian-13-xfce 70, fedora-44-xfce 74, whonix-gateway-18 79, whonix-workstation-18 83), so 1024 leaves a lot of room. Qubes Windows Tools use `qubes.NotifyTools` and aren't affected.

Tested on Qubes OS 4.3.2 (nested lab, Xen 4.19.6, KSM off in dom0) by installing `qubes-core-dom0` RPMs built from `main` (d6f47cb4) and from this commit. An unprivileged user in an AppVM wrote 20,000 keys and called the service while dom0 timed `admin.vm.List` in a loop:

```
=== ROUND: BEFORE-MAIN-BASE-d6f47cb4 (entries=20000, rpm=qubes-core-dom0-4.4.1-1.u7vbase.fc41.noarch) ===
entries=20000 qdb_write_s=33.88 features_request_rc=0 features_request_s=24.31
dom0_admin_samples=92 median_ms=180 max_ms=24251 max_at=17:35:57 max_rc=0
after:  qubes.xml_bytes=1377848 atk_supported_rpc=20000

=== ROUND: AFTER-MAIN-FIX-84dc557e (entries=20000, rpm=qubes-core-dom0-4.4.1-1.u7v84dc557e.fc41.noarch) ===
entries=20000 qdb_write_s=77.41 features_request_rc=2 features_request_s=0.34
dom0_admin_samples=40 median_ms=229 max_ms=434 max_at=17:38:03 max_rc=0
after:  qubes.xml_bytes=68958 atk_supported_rpc=0
```

With the fix, 1025 keys are refused and 1024 keys are accepted and stored. `qvm-features-request --commit` with 85 entries still works and stores its 3 `supported-rpc.*` features.

A second probe ran `qvm-run` against sys-net from another qube. In the `main` round it timed out after 120 s, and its wrapper was still hung during the fixed round, so it was killed and gave no samples there; only the dom0 probe covers the fixed round. A first round on stock 4.3.53 in the same lab took 13.42 s for the request, but its probes didn't record a stall (slowest `admin.vm.List` 400 ms). On a bare-metal 4.3.2 machine (stock 4.3.53, KSM off) the stall did show: a request with 60,000 keys took 24.60 s, and another qube's `qubes.GetRandomizedTime` calls had a median of 22 ms and a slowest call of 24,150 ms. With the 4.3 form of the check below, the same request was refused in 0.34 s and the slowest call was 61 ms.

Unit tests: `test_004_features_request_too_many` fails on `main`; all 23 tests in `qubes/tests/api_misc.py` pass with this commit. black, pylint 4.2.0 (10.00/10) and mypy are clean.

`release4.3` has the same problem, but the commit doesn't cherry-pick cleanly: the handler there is different and `enforce()` takes no `reason`. The 4.3 form is `self.enforce(len(keys) <= MAX_FEATURES_REQUEST)`, which raises `PermissionDenied`; that is the version the bare-metal run used. Not tested: Qubes 4.2, and a real template package upgrade running its post-install scripts against the patched dom0 (the 85-entry `qvm-features-request` run stands in for it).

#1022 fixes a separate problem with the same requests (event clients receiving them on `admin.Events`). The two changes don't overlap.

Full logs: [proof folder](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/ad8449b9b08116d13cde1e12920967a89034e66d/proofs/QubesOS__qubes-core-admin__features-request-limit/README.md)

<details><summary>Nested lab: full run (stock, main, fix, boundary, regression, restore)</summary>

```text
=== EXP-U7-01 Built-RPM End-to-End Verification ===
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
=== cleaning up test-vm ===
=== post-cleanup host verification ===
qubes-core-dom0-4.3.53-1.fc41.noarch
.M.......    /var/run/qubes
active
qubes.xml_bytes=67436
```

</details>

<details><summary>Bare metal (stock 4.3.53, then the 4.3 form of the check) and unit tests</summary>

Lines from an unrelated test in the same session are left out (`[...]`). test-vm-a held 60,000 keys in its QubesDB in both runs.

```text
== host bare-metal boot_id ef0697c8-6fe4-404b-a5cb-a2e10a927de9 date 2026-12-12T15:48:29Z
qubes-core-dom0-4.3.53-1.fc41.noarch
== victim test-vm-b times 'qrexec-client-vm dom0 qubes.GetRandomizedTime' 5x per second; attacker test-vm-a sends 20000 new entries
== 15:48:34 attacker starts
entries=20000 qubesdb_write_s=4.75 features_request_rc=0 features_request_s=24.60
== 15:49:04 attacker done
== victim calls: 65 samples; median 22 ms; slowest:
15:49:08 call_ms=76 rc=0
15:49:04 call_ms=119 rc=0
15:48:39 call_ms=24150 rc=0
== supported-rpc.* on test-vm-a now: 60000; qubes.xml bytes 3495877
[...]
== 2026-12-12T16:18:01Z patched files in place, qubesd active
3de1dbb1a544cccbe090ee2938255d033531c799566295cf0e07d8bbf639f7fd  /usr/lib/python3.13/site-packages/qubes/api/misc.py
[...]
== 2026-12-12T16:18:01Z ##### finding-01 AFTER: same request from test-vm-a (its QubesDB still holds 60000 entries)
== host bare-metal boot_id ef0697c8-6fe4-404b-a5cb-a2e10a927de9 date 2026-12-12T16:18:01Z
qubes-core-dom0-4.3.53-1.fc41.noarch
== victim test-vm-b times 'qrexec-client-vm dom0 qubes.GetRandomizedTime' 5x per second; attacker test-vm-a sends 20000 new entries
== 16:18:06 attacker starts
entries=20000 qubesdb_write_s=8.15 features_request_rc=1 features_request_s=0.34
== 16:18:15 attacker done
== victim calls: 75 samples; median 26 ms; slowest:
16:18:04 call_ms=59 rc=0
16:18:04 call_ms=61 rc=0
16:18:05 call_ms=61 rc=0
== supported-rpc.* on test-vm-a now: 60000; qubes.xml bytes 3499099
== 2026-12-12T16:18:37Z ##### finding-01 regression: a small request (3 entries) from test-vm-b
features_request_rc=0
== 2026-12-12T16:18:38Z supported-rpc.* on test-vm-b: supported-rpc.u7ok.3 1;supported-rpc.u7ok.1 1;supported-rpc.u7ok.2 1;
```

```text
--- pytest BEFORE (unpatched misc.py) ---
qubes/tests/api_misc.py::TC_00_API_Misc::test_004_features_request_too_many FAILED [ 21%]
>       with self.assertRaisesRegex(
            qubes.exc.ProtocolError, "Too many requested features"
        ):
E       AssertionError: ProtocolError not raised
========================= 1 failed, 22 passed in 1.55s =========================
--- pytest AFTER (84dc557e) ---
qubes/tests/api_misc.py::TC_00_API_Misc::test_004_features_request_too_many PASSED [ 21%]
qubes/tests/api_misc.py::TC_00_API_Misc::test_005_features_request_max PASSED [ 26%]
============================== 23 passed in 1.45s ==============================
Your code has been rated at 10.00/10
Success: no issues found in 1 source file
```

</details>

Written with AI assistance.
