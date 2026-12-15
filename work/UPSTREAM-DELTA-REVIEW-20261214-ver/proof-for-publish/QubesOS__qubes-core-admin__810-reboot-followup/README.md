# QubesOS/qubes-core-admin#810: live verification of guest-requested reboot defects on main

Upstream base tested: `QubesOS/qubes-core-admin` `main` at `e4f81ba169bc5cd467c26ab9cf7f2970497a07af`, paired with `libvirt` `10.5.0-3` rebuilt with `QubesOS/qubes-core-libvirt` `0020-libxl-Propagate-reboot-stopped-reason.patch` (`7f449469129c`, adding `VIR_DOMAIN_EVENT_STOPPED_REBOOT = 8`).

Environment: nested Qubes OS 4.3.2 lab (`dom0` Linux `6.18.64-1.qubes.fc41.x86_64`, Xen `4.19.6`, `qubes-core-dom0` built as RPM `4.4.1.e4f81ba1-1.fc41.noarch` vs `4.4.1.e4f81ba1.fix-1.fc41.noarch`, `libvirt-daemon-driver-libxl-10.5.0-3.reboot.fc41.x86_64`, `python3-libvirt-10.5.0-3.reboot.fc41.x86_64`; KSM was on at L0, no timing or memory-accounting benchmark is claimed). Qube names in the published logs are mapped consistently from temporary test names to role names (`work`, `disp-test1`, `disp-test2`, `disp-test3`) and scratch paths to `/root/repro`. Date: 2026-12-14.

## Defects verified

1. `qubes/vm/qubesvm.py:1952` calls `self._check_reboot_counter()`, but the method defined at line 1983 is `_check_and_increment_reboot_counter()`. Because `templates/libvirt/xen.xml:114` now sets `<on_reboot>preserve</on_reboot>` for every qube, any guest `reboot` (including default `allowed_reboots=0` and disposables) raises `AttributeError` before `self.libvirt_domain.destroy()`, `self._id = -1`, `domain-stopped`, and `domain-shutdown`. The shut-down domain remains in `xl list` (`---sr-`) while `qvm-ls` reports `Halted`, `qvm-prefs xid` stays stale, `qvm-kill` exits 0 without destroying the domain, `qvm-start` fails (`Logical Volume "vm-work-volatile" already exists`), and disposables are not cleaned up.
2. `qubes/qmemman/systemstate.py:99,102,138`: `qmemmand.py:236` passes `domid` as a string, so `info[0]["domid"] != domid` always returns `False` (`save_mem` never succeeds), `info["maxmem_kb"]` raises `TypeError` once line 99 is fixed, and `release_unclaimed_mem()` formats string `dom.domid` with `%d` (raising `TypeError` at DEBUG log level after 15 s).
3. `qubes/app.py:2087`: `on_property_set_default_allowed_reboots()` fires `property-reset:allowed_reboots` with `name="netvm"` instead of `name="allowed_reboots"`.
4. `qubes/tests/integ/misc.py:75`: `TC_06_AnyOS_Misc.reboot(must_start=True)` passes `event=event[0]` (evaluating to `'d'` from the prior loop) instead of `start_events[0]` (`'domain-pre-start'`).

Qubes OS 4.3 (`release4.3` at `d092db8bd9`) is not affected. This is a functional regression on `main`, not a security vulnerability under the Qubes threat model.

## Three-arm result

| Arm | Build | Guest `reboot` (`allowed_reboots=0`, `=1`, DispVM) | `qmemman` `save_mem` & 15 s expiry | Behavioural unit suite (`test_reboot_followup.py`) |
|---|---|---|---|---|
| Arm 1 (baseline) | `4.4.1.e4f81ba1-1` | All 3 raise `AttributeError`; domains stay in `xl list` (`---sr-`), `qvm-start` fails on volatile LV, DispVM not removed | `save_mem` returns `False` (`domain was removed before saving memory`) | 5/5 FAIL (`unit-3arms.log`) |
| Arm 2 (patched) | `4.4.1.e4f81ba1.fix-1` (`fix.patch`) | `allowed_reboots=0` destroys domain (`xid=-1`); `allowed_reboots=1` restarts once (`domid 9 -> 10`, `counter=1`) and halts on reboot #2 (`counter=0`); DispVM removed | `save_mem` returns `True`, `claim_mem` reclaims on restart, 15 s expiry logs `releasing reserved domain 12` cleanly | 5/5 PASS (`unit-3arms.log`) |
| Arm 3 (revert) | `4.4.1.e4f81ba1-1` | Reproduces `AttributeError`, preserved `---sr-` domain in `xl list`, stale `xid=17`, `qvm-kill` no-op | Reverts to baseline | 5/5 FAIL (`unit-3arms.log`) |

## Must-keep-working checks (Arm 2, patched)

- `qvm-shutdown --wait work`: passed (`state=Halted`, `xid=-1`).
- `qvm-start` after stop + guest `poweroff`: passed (`state=Halted`, `xid=-1`).
- `qvm-start` + `qvm-kill`: passed (`state=Halted`, `xid=-1`).
- Disposable `auto_cleanup=True` after normal `poweroff`: passed (`disp-test3` removed).
- Upstream `python3 -m unittest qubes.tests.qmemman`: passed (7/7 OK).

## Scope and limitations

- Tested by installing `qubes-core-dom0` (`main` `e4f81ba1`) and libvirt `10.5.0-3` with `0020-libxl-Propagate-reboot-stopped-reason.patch` in-place on a Qubes OS 4.3.2 dom0 (Fedora 41), rather than a full R4.4 ISO install with `libvirt` 12.8.0-2.
- Full upstream `qubes.tests.integ.misc` runner was not executed end-to-end; `TC_06_AnyOS_Misc.reboot(must_start=True)` was verified in-process in `test_reboot_followup.py`, and the underlying live reboot/restart lifecycle was verified directly in `arm2-patched.log`.

## Files

- `fix.patch` — 6-line fix across 4 files on `e4f81ba169bc`
- `test_reboot_followup.py` — 5 behavioural unit tests (3-arm fail -> pass -> fail)
- `arm1-baseline.log`, `arm2-patched.log`, `arm3-revert.log`, `unit-3arms.log` — verbatim logs (role-mapped)
