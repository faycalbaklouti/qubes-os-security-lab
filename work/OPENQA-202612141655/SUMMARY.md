# openQA build 202612141655-devel (pull-requests): are our PRs behind the new failures?

**Verdict: none of our three PRs (qubes-core-admin-linux#254, qubes-core-agent-linux#705, qubes-core-admin-client#540) is the likely cause of any new failure.** Two failures come from changes in other repositories: a usb-proxy change merged on 10 Dec, and a test bug in core-admin main that core-admin#1037 fixes. One more probably comes from someone else's PR (core-admin#1003). The rest repeat in builds without our PRs, or match known flaky or infrastructure patterns.

Evidence tier: everything here comes from **log reads** (openQA job files) and **code reads** (PR diffs, test sources on `main`). Nothing was re-run.

The bot's comparison build, 2026092502-devel (flavor `update`), is almost three months old. So "new" in the bot summary means "new against September", not "new against last week". The neighbouring pull-request builds below are the better baseline.

## Which PRs were in which build

Taken from each job's `PULL_REQUESTS` setting (job IDs in brackets):

| Build | #254 | #705 | #540 | Other PRs |
|---|---|---|---|---|
| 202612141655 (this run, e.g. 208793) | yes | yes @64d6fd7d3c | yes | core-admin#1003, #736, #783, #859@83b8bd2c, desktop-linux-manager#325, desktop-linux-menu#83 |
| 202612142141 (208843) | no | no | no | core-admin#1037 |
| 202612141708 (208840) | no | no | no | core-admin#921@a0004093 |
| 202612140214 (208731) | no | yes @64d6fd7d3c | no | core-admin#736, #783, #859@83b8bd2c, #919, desktop-linux-manager#325, desktop-linux-menu#83 |
| 202612122228 (208670) | no | yes @64d6fd7d3c | no | core-admin#736, #783, #859@9718b364, desktop-linux-manager#325, desktop-linux-menu#83 |
| 202612081057 (208145) | no | yes @64d6fd7d3c | no | usb-proxy#63, #64, core-admin-linux#248, core-admin#736, #783, #859@b4bb54dc, #980, #982, #986, more |

#705 has been in every pull-request build since 8 Dec at the same commit, including builds where all the tests below passed.

## Verdicts

| Failure (job) | Likely cause | Evidence | Confidence |
|---|---|---|---|
| **system_tests_usbproxy** `TC_20_USBProxy_core3_{debian-13,fedora-44}.test_030_detach`: `qubes.exc.DeviceNotAssigned: 'usb device 1-1 not attached to test-inst-frontend'` ([208793](https://openqa.qubes-os.org/tests/208793)) | Someone else's change: **qubes-app-linux-usb-proxy PR 58** ("Avoid use of startwith in a large loop"), merged to usb-proxy main on 2026-12-10 (merge 4591e95c05) | Traceback: `qubesusbproxy/tests.py:370 detach(ass)` raises in `qubes/devices.py:364`. PR 58 rewrites `on_device_list_attached` so that it yields `USBDevice(Port(vm, port_id, "usb"))`, where `vm` is the **frontend** the handler was called for. It also iterates `self.devices_cache.values()`, which throws away the backend key. The attached device is therefore reported with the frontend as its backend, and detaching the assignment for the real backend finds nothing. History: passed in 202612081057 (with #705, before the merge). Failed identically in 202612122228 and 202612140214, which had neither #254 nor #540, and in this run. #705 only changes nftables `forward` and the NetworkManager hook, and USB proxy uses qrexec, not forwarded IP. | High that it isn't ours; medium-high that PR 58 is the cause (code read, not re-run) |
| **system_tests_usbproxy** `test_075_attach_not_installed_back`: `Failed: Unexpected success` (208793) | Someone else's change: the usb-proxy main merges of 2026-12-10 (PR 58 and/or PR 63, "Write temporary qubes.USB rule to /run/qubes/policy.d"). This is a stale `@unittest.expectedFailure`, not a regression. | `tests.py:513` marks the test `@unittest.expectedFailure`. pytest reports an expected failure as `skipped` in junit, which is what every build up to 202612081057 shows. Since 202612122228 the test passes, so attach now raises `USBProxyNotInstalled` as the test wants, and the decorator turns that into "Unexpected success". Same pattern in 202612122228, 202612140214 and this run; none of our PRs touches usb-proxy. | High that it isn't ours; medium on which of the two merged PRs flipped it |
| **system_tests_network_updates** `TC_00_Dom0Upgrade_whonix-gateway-18.test_001_update_check`: `CalledProcessError` from `timeout=300; while ! tor-circuit-established-check; ...` and `test_005_update_flag_clear`: `Curl error (28) ... .onion:8080/repodata/repomd.xml [Connection timed out after 30003 milliseconds]` ([208796](https://openqa.qubes-os.org/tests/208796)) | Known flaky: the Tor network from the openQA worker | test_001 dies in `qubes/tests/__init__.py:1294 whonix_gw_setup_async`, called from `start_repo`. This happens before `qubes-dom0-update` runs, so before any code from #254. test_005 printed `Downloading updates`, so #254's new `qubes-export-repo-keys` step had already succeeded, and then the UpdateVM couldn't reach the onion repo. The same test_001 failed in 202612140214 (without #254 and #540). Over the last 14 builds, other whonix-gateway subtests fail at random (test_000_update in 202612050245; test_000_update_qubes_vm_update in two `kernel` builds; test_000_update_salt and test_006 in 202611290549). In this run all 9 tests pass for debian-13 and fedora-44, including test_010 install, test_020 wrong signature and test_030 unsigned, which run #254's key check. #705 was present in the passing builds 202612081057 and 202612122228. | High |
| **system_tests_misc** `TC_06_AnyOS_Misc.test_015_reboot_infinite` and `test_015_reboot_once`: `didn't receive event 'd' after 5s` ([208811](https://openqa.qubes-os.org/tests/208811)) | Test bug in core-admin main, fixed by someone else's PR, **core-admin#1037** | `qubes/tests/integ/misc.py:75` on main is `self._wait_for_event(event=event[0], timeout=5)`. `event` is the leftover loop variable from line 60 (`"domain-start"`), so `event[0]` is the one-character string `'d'`, which can never appear in `fired_events`. The job log shows every real event arriving (`domain-pre-spawn`, `domain-spawn`, `domain-start`, `domain-shutdown`). core-admin#1037 changes that line to `start_events[0]`, and its build 202612142141 passes. The same two tests failed identically in 202612141708, whose only PR was core-admin#921. | High |
| **system_tests_basic_vm_qrexec_gui_xfs** `TC_00_Basic.test_207_domain_start_prohibition`: `qubes/tests/__init__.py:581: in cleanup_gc / assert not leaked` ([208823](https://openqa.qubes-os.org/tests/208823)) | Probably someone else's PR, **core-admin#1003** (native pytest support in the test harness); possibly an intermittent leak | On main, `assert not leaked` is at `__init__.py:577`. In the job it is at line 581, and #1003's first two hunks (`@@ -46,6 +46,7`, `@@ -66,10 +67,13`) add exactly 4 lines above it, so the installed harness is #1003's. #1003 also adds code about leaked VM references ("pytest keeps records (and the VMs in their args) past cleanup_gc()"). test_207 expects a start failure, and an exception or test record that holds the VM would leak it. #1003 is new in this build. test_207 passed in all 14 earlier xfs runs, including 202612140214, which had #705. In this same build it passed on the default, btrfs, ext4 and zfs variants, so the leak is intermittent. Our PRs don't run in the qubesd test process: #254 changes dom0 shell scripts and `qubes-receive-updates`, #540 changes `qvm-template` in the admin client, and #705 changes VM-side nftables. | High that it isn't ours; medium on #1003 |
| **system_tests_qwt_win10** `windows_clipboard_and_filecopy`: `no candidate needle with tag(s) 'windows-Edge-address-bar' matched` ([208825](https://openqa.qubes-os.org/tests/208825)) | Known flaky | The same module failed in the `update` builds 2026120804 (208119) and 2026120104 (207068), and in 202611261414 (206473); none of those had our PRs. It passed in 202612122228 and 202612081057, which had #705. The failure is a screen-match on Edge's address bar, not a network or update path. system_tests_qwt_win10_seamless passed in this run. | Medium-high |
| **system_tests_qwt_win11** `windows_install`: `wait_serial: (?^:install-complete-\d+-): fail`, `# Test died: Install timed out at qubesos/tests/windows_install.pm line 93` ([208827](https://openqa.qubes-os.org/tests/208827)) | Infrastructure or flaky installer; unknown in detail, but not ours | `windows_install-qvm-create-windows-qube.log` ends in a loop of `qvm-features windows-test os` / `'[' '' == Windows ']'`: QWT never reported the OS inside the guest. The same module failed in 202612140214 (208765, without #254 and #540) with a different symptom (`Logical Volume "vm-windows-test-volatile" already exists`, retry loop). It passed in 202612122228 with #705. `qvm-create-windows-qube` installs from local ISOs and doesn't use `qvm-template` (#540) or `qubes-dom0-update` (#254). | Medium |

Outside the list: system_tests_whonix failed on `64bit` here ([208781](https://openqa.qubes-os.org/tests/208781), module `whonixcheck`) but passed on `hw1` (208820). It also failed in 202612140214, 202612122228, 202612050245 and 202612020944, so the bot rightly didn't count it as new.

## Positive signals for our PRs in this run

- #540 (qvm-template without the gzip round trip): `TC_10_QvmTemplate_{debian-13,fedora-44,whonix-gateway-18}.test_010_template_install` passed in 208796. That test runs `extract_rpm` with `rpm2archive -n` and `tar x`.
- #254 (dom0-update key check): all `TC_00_Dom0Upgrade` tests passed for debian-13 and fedora-44 (9/9 each), including the wrong-signature and unsigned-package tests. system_tests_update also passed on 64bit, hw1, hw7 and hw13.
- #705 (forward policy drop): system_tests_network and system_tests_network_ipv6 passed (208785, 208795), as did every Linux test that needs forwarded traffic through sys-firewall and sys-net.

## Fixes or test changes

None of the failures traces to our PRs, so nothing changes on our side. For the record, these belong to other people: in usb-proxy, `on_device_list_attached` should build the device with the backend qube taken from the `devices_cache` key rather than the frontend `vm`, and `test_075` should drop `@unittest.expectedFailure` now that it passes. In core-admin, #1037 already fixes the misc.py loop-variable bug.

## Models

Every step (job and log collection, reading the PR diffs and test sources, history comparison, verdicts and this text) was done by Claude Opus 5.5 (`anthropic/claude-opus-5-5`) in one session, with no subagents. No other model reviewed these verdicts.

## Sources

- Run: https://openqa.qubes-os.org/tests/overview?distri=qubesos&version=devel&build=202612141655-devel&flavor=pull-requests
- Job files: `https://openqa.qubes-os.org/tests/<id>/file/<name>`, for example `system_tests-nose2-junit-qubes.tests.integ.dom0_update.xml`, `autoinst-log.txt` and `windows_install-qvm-create-windows-qube.log`
- Diffs: `https://patch-diff.githubusercontent.com/raw/QubesOS/<repo>/pull/<n>.diff` for core-admin-linux#254, core-agent-linux#705, core-admin-client#540, core-admin#1003, #1037, #859 and usb-proxy PR 58
- usb-proxy main history: one anonymous GitHub API call (`/repos/QubesOS/qubes-app-linux-usb-proxy/commits`)
