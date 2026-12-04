# Hostile Security & Regression Verification of Version 3 Patches (`repair-4-patches`)

- **Reviewer Model Provenance:** `gemini/gemini-4-carbon`
- **Date:** 2026-12-04
- **Workspace:** `/srv/qubes-lab/runs/frontiers-20261203/verify-final-gemini-4p/r3/`
- **Evidence Tier:** Source-bound Python/API tests against real `qubes-core-admin` / `qubes-core-admin-client` / `qubes-core-qrexec` / `qubes-gui-daemon` trees, plus C harnesses built with `gcc -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined` (`ASAN_OPTIONS=detect_leaks=1`) against real `pulseaudio` 16.1 on the AWS build host. **Not a live Qubes OS 4.3.2 dom0 test.** `/srv/qubes-lab/repos/` and `/srv/qubes-lab/tracker/` were untouched.

---

## Summary Verdict: **6/10 PASS, 4/10 FAIL (`11317c` & `h02` each have 1 real remaining bug on `main` & `release4.3`)**

- **`git am --whitespace=error`:** **PASS (`10/10`)** on `origin/main` and `origin/release4.3`, plus combined `h03` + `11330c` in both orders.
- **Step 1 (All v2 Reproducers Re-Run on v3, `logs/step1-v2-reproducers-on-v3.log`):** **ALL v2 bugs (`11317c` 1A–1D, `h02` 2A–2B, `h03` 3A–3B, `11330c` rec/qdb/play) are FIXED in v3.**

| Patch Pair (`main` & `r43`) | v3 Verdict | Finding in Step 2 Hostile Testing |
|---|---|---|
| `11317d-qubes-core-admin-client-clone-skip-ip-{main,r43}.patch` | **PASS (`2/2`)** | Cleanly skips `ip` and `ip6` in `clone_vm()`; 28/28 `TC_10_QubesBase` tests pass. |
| `h03-qubes-gui-daemon-frame-extents-mapnotify-mic-{main,r43}.patch` | **PASS (`2/2`)** | One-time `on_domain_load_mic` pre-update `dom0` migration, `_forget_attached` clearing `dom0` `/audio-input-config/<vm>` to `"0"`, `not vm.is_running()` guard, multi-restart `dom0 <-> sys-audio` detach lifecycle, and forged `sys-audio` QubesDB rejection all pass (`xside.c` hunks clean). |
| `11330c-qubes-gui-daemon-pacat-vchan-{main,r43}.patch` | **PASS (`2/2`)** | Immediate dead-stream unref + `free_stdio_events(u)` + unsigned `pa_stream_readable_size()` check + failed `pa_stream_disconnect()` cleanup pass all 6 v2 runs (`0` spins, `ALIVE`) and all 8 new v3 race tests (queued `QUBES_PA_SOURCE_START_CMD` during 100 ms window resuming uncorked `Corked: no`, simultaneous kill of both streams, kill mid-drain, and PulseAudio `SIGKILL` mid-timer with `0` ASan/UBSan/LSan errors). |
| `11317c-qubes-core-admin-duplicate-ip-firewall-{main,r43}.patch` | **FAIL (`0/2`)** | **Pairwise collision bypass in `_setter_default_netvm` (`qubes/app.py:996-999`):** checks each moving VM only against `value.connected_vms` (which contains **none** of the VMs following `default_netvm` while `app.default_netvm` is still `None`/old), missing collisions **between two VMs moving together** onto `value`. |
| `h02-qubes-core-qrexec-policy-{main,r43}.patch` | **FAIL (`0/2`)** | **Security PASS** (all GuiVM isolation, UUID redirect, `@adminvm`, and `@dispvm` checks hold). **Functional regression on official `qubes-video-companion` (`90-default-video-companion.policy`):** `qvc.Webcam * @anyvm @default ask` has no `default_target=`; when `work` (`guivm="sys-gui"`, `sys-gui.guivm="dom0"`) runs default `qubes-video-companion webcam` (`target="@default"`) and webcam providers (`dom0`, headless `sys-usb`) are all `dom0`-escalatable (`targets` owned by `sys-gui` is empty), `_restrict_to_guivm()` hard-denies instead of escalating to `dom0`. |

---

## Exact Reproducers & Surgical Fixes for the 2 Remaining Bugs

### 1. `11317c`: Pairwise Collision Among Default-NetVM Qubes in `_setter_default_netvm` (`main` & `r43`)

- **Root cause (`qubes/app.py` lines 996–999):** When `app.default_netvm = net1` runs, `app.default_netvm` has not been updated yet, so `net1.connected_vms` does **not** include VMs with `vm.property_is_default("netvm") == True`. If `app.default_netvm` is `None` (initial store state or after `qubes-prefs default_netvm ""`), `vm1` (default `netvm`) can set `vm1.ip = net1.get_ip_for_vm(vm2)` (or `vm1` and `vm2` can both set `10.137.0.230`). Setting `app.default_netvm = net1` then succeeds and puts **both `vm1` and `vm2` on `net1` with the same IP**; if `vm2` (`action=accept`) starts while `vm1` (`action=drop`) is halted, `vm2` claims `/qubes-firewall/10.137.0.4/` and blocks `vm1` from starting.
- **Reproducer (`r3/run_v3_verification.sh` -> `r3/test_step2_hostile_v3.py 11317`):**
  ```text
  [V3-11317c-BUG1a] Pairwise default_netvm=net1 (vm1 static=10.137.0.4 + vm2 auto): result=True, vm1.netvm=net1 vm1.ip=10.137.0.4, vm2.netvm=net1 vm2.ip=10.137.0.4, DUPLICATE_ON_NET1=True
  [V3-11317c-BUG1a-fw] vm2 started first -> /qubes-firewall/10.137.0.4/0000='action=accept'; halted owner vm1 start=BLOCKED (Cannot start vm1: IP 10.137.0.4 is already in use by running qube vm2 on net1)
  [V3-11317c-BUG1b] Pairwise default_netvm=net2 (two static .230 VMs): vm3.ip=10.137.0.230, vm4.ip=10.137.0.230, DUPLICATE_ON_NET2=True
  ```
- **Surgical fix (`qubes/app.py` `_setter_default_netvm`):** Track `moving_ip4 = {}` and `moving_ip6 = {}` across VMs that follow `default_netvm` (using `ip, ip6 = qubes.vm.mix.net._addresses_on(vm, value)`), raising `qubes.exc.QubesValueError` if `ip in moving_ip4` or `ip6 in moving_ip6` in addition to `check_netvm_ip_conflict(vm, value)`.

### 2. `h02`: `@default` With No `default_target` When `guivm` Owns Zero Targets (`qubes-video-companion` `qvc.Webcam`, `main` & `r43`)

- **Root cause (`qrexec/tools/qrexec_policy_exec.py` lines 134–160):** Official `qubes-video-companion` (`qubes-rpc/policies/90-default-video-companion.policy:12-14`) ships:
  ```text
  qvc.Webcam * @anyvm @adminvm ask
  qvc.Webcam * @anyvm @default ask
  qvc.Webcam * @anyvm sys-usb  ask
  ```
  and `receiver/qubes-video-companion:52` defaults `qube=${2-'@default'}` (`qubes-video-companion webcam`). When `sys-usb` is headless (`guivm=None`, or absent so only `dom0` provides webcam), `targets` owned by `sys-gui` is empty (`[]`) while `dom0`-escalatable targets (`["dom0", "sys-usb-headless"]`) is non-empty. Because `self.default_target` is `None`, `req_target` stays `"@default"` (`not in self.targets_for_ask`), skipping `dom0` escalation and hard-denying (`no ask targets managed by GuiVM sys-gui`), whereas `qubes-video-companion webcam sys-usb-headless` escalates to `dom0` and succeeds.
- **Reproducer (`r3/run_v3_verification.sh` -> `r3/test_step2_hostile_v3.py h02`):**
  ```text
  [V3-h02-qvc] 90-default-video-companion.policy direct target='sys-usb-headless': ALLOW calls=['dom0']
  [V3-h02-qvc] 90-default-video-companion.policy default CLI `qubes-video-companion webcam` (target='@default', no default_target): DENY (denied by the user __main__[in-memory]:2) calls=[]
  ```
- **Surgical fix (`qrexec/tools/qrexec_policy_exec.py` `_restrict_to_guivm`):** When `redirect is None and self.request.target == "@default" and not self.default_target and not targets`, if `[t for t in self.targets_for_ask if self._can_escalate_to_dom0(t, guivm)]` is non-empty, escalate `ask_guivm = "dom0"` with those targets (preserving `test_014` whenever `targets` is non-empty).
