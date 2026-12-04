# Hostile Post-Repair Security & Regression Review (`gemini/gemini-4-carbon`)

- **Reviewer:** `gemini/gemini-4-carbon`
- **Date:** 2026-12-03
- **Workspace on `aws`:** `/srv/qubes-lab/runs/frontiers-20261203/verify-final-gemini/`
- **Isolation:** Strictly read-only outside `verify-final-gemini/`. Zero changes to `/srv/qubes-lab/tracker/`, `/srv/qubes-lab/repos/`, `dom0`, `/srv/qubes-lab/runs/virtgpu.9xi0drYu`, or local dispVM `/tmp`.

---

## 1. Executive Verdict Table (11 Patch Files)

| # | Patch File | SHA-256 (first 16) | Base Commit (`git am`) | Verdict | Concrete Summary |
|---:|---|---|---|---|---|
| 1 | `repair-h07-11317b/h07-qubes-app-u2f-ctap-main.patch` | `0c799ad1384c1935` | `qubes-app-u2f` `c3e581b080c4` (`PASS`, `--whitespace=error`) | **`PASS`** | Conditional `hasattr(obj, "unsigned_extension_outputs")` works across `python-fido2` `1.1.0`, `1.1.3`, `1.2.0`, `2.0.0`, and `2.2.1` (including cross-version `2.2.1` -> `1.x` CBOR with key `6` populated, stripping key `6`, unknown top-level keys, and unknown `attStmt` keys while failing closed on malformed non-mapping key `6` in `>=2.0`). |
| 2 | `repair-h07-11317b/11317b-qubes-core-admin-client-paranoid-restore-main.patch` | `4cd820ab0b66adb1` | `qubes-core-admin-client` `5b0fa8514bfe` (`PASS`, standalone & fwd/rev w/ `h08-01`) | **`FIX`** | Genuine Whonix tag preservation (`anon-vm`, `anon-gateway`, `whonix-updatevm`) and `whonix-ws`/`whonix-gw` template checks work, **but `_finalize_domain()` omits `sdwdate-gui-client`, `sdwdate-gui-server`, and `kicksecure`**. A crafted v4 backup archive restoring a Fedora `AppVM` with `features["kicksecure"] = "1"` + `sdwdate-gui-client`/`sdwdate-gui-server` tags hits the early `if vm.features.check_with_template("kicksecure", None): return` in `qubeswhonix` (`qubeswhonix/__init__.py:183-184`), **retaining silent (`notify=no`) `allow` qrexec access to `sys-whonix` and from `anon-whonix` (`sdwdate-gui.Connect` / `ConnectCheck`) both right after `--paranoid-mode` restore and permanently across `qubesd` restarts**. |
| 3 | `repair-h07-11317b/11317b-qubes-core-admin-client-paranoid-restore-r43.patch` | `576449d5863be7e3` | `qubes-core-admin-client` `57a4b6c6baff` (`PASS`, standalone & fwd/rev w/ `h08-01`) | **`FIX`** | Same `sdwdate-gui-client` / `sdwdate-gui-server` + `kicksecure="1"` bypass as `-main` (reproduced identically on `release4.3`). |
| 4 | `repair-h07-11317b/h08-01-qubes-core-admin-client-qvm-template-main.patch` | `00cd667f3b6433a0` | `qubes-core-admin-client` `5b0fa8514bfe` (`PASS`, standalone & fwd/rev w/ `11317b`) | **`PASS` *(low nit)*** | All non-empty `--repoid` + `--enablerepo`/`--disablerepo` orderings match DNF4 semantics. **Low nit:** empty `--repoid=""` (e.g. unset `$REPO`) yields `repoids = []` (`if pat.strip()`), so `if repoids:` evaluates `False` and leaves default repos (`qubes-templates-itl`) enabled instead of `{}` (`any(op == 'repoid' for op, _ in repos)` closes this). |
| 5 | `repair-h07-11317b/h08-01-qubes-core-admin-client-qvm-template-r43.patch` | `4cbe28d9912bf6b7` | `qubes-core-admin-client` `57a4b6c6baff` (`PASS`, standalone & fwd/rev w/ `11317b`) | **`PASS` *(low nit)*** | Identical to `-main`; **PASS** with same low nit on empty `--repoid=""`. |
| 6 | `repair-11331c/11331c-linux-xen-gntdev.patch` | `a1d115bc02b31dd8` | `linux-6.18` `ba4fc73ae2d2` (`PASS`, standalone & 14-patch series) | **`PASS`** | `vma_count` + `priv->reapable_maps` completely closes the `MAP -> mmap -> UNMAP -> MAP -> mremap` index-reuse bypass (including forked VMAs, multi-page sub-range `mremap`, interleaved active/reapable holes, concurrent `out_put_map` failed-`mmap` unwind racing with `UNMAP_GRANT_REF`, and `INT_MAX` `-ENOSPC` overflow guard) with zero ASan/UBSan/LSan errors and clean lock/refcount invariants. |
| 7 | `build-fwupd-input-pciback/patches/fwupd-contrib-qubes-on-qubes-2.0.16-3.patch` | `db8dee47001a0790` | `fwupd` 2.0.16 + Qubes `0001..0011` `e90cf40` (`PASS`, 9 commits) | **`PASS`** | `_specify_updatevm()` matches `qubes.vm.validate_name()` + rejects `dom0` (accepting `cacher`, `my-vpn`, `anon-whonix`, `sys-*`); `main()` `--url=` skips `sys.argv[0]`, requires `startswith("--url=")`, accepts `https://fwupd.org/downloads/` and `https://cdn.fwupd.org/downloads/`, and rejects empty/`.`/`..` basenames and host/prefix spoofing. |
| 8 | `build-fwupd-input-pciback/patches/qubes-fwupd.patch` | `11327896ee8343e9` | `qubes-fwupd` `78180e9` (`PASS`, 10 commits) | **`PASS`** | Commit `0001` message accurately scopes the `jcat` duplicate-`.p7b` crash to Debian 14 (`forky`, `jcat` 0.2.5) while noting Debian 12/13 and Whonix (`jcat` 0.2.3) succeed today; root and `debian-pkg/debian/patches/` `0012..0020` are byte-identical and match `fwupd.spec.in` + `debian/patches/series`. |
| 9 | `build-fwupd-input-pciback/patches/qubes-core-admin-linux.patch` | `103dc28f179c933e` | `qubes-core-admin-linux` `main` `27643ac15de4` (`PASS`, 3 commits) | **`PASS`** | Bare `rd.qubes.hide_pci` / `rd.qubes.dom0_usb` warn and are skipped without halting boot or wiping sibling controllers; `local LC_ALL=C` blocks UTF-8 `[0-9a-f]` collation (`00:1é.0`) without leaking `LC_ALL` into `dracut-cmdline`; per-entry `dom0_usb` preserves valid controllers; per-device sysfs existence + `unbind`/`new_slot`/`bind` checks halt under Xen on any failure while remaining idempotent on duplicate BDFs (`pci_stub.c:542`). |
| 10 | `build-fwupd-input-pciback/patches/qubes-core-admin-linux-release4.3.patch` | `3ef966b473f934e5` | `qubes-core-admin-linux` `release4.3` `261db2ec539d` (`PASS`, 3 commits) | **`PASS`** | Identical diff to `main`; clean `git am --whitespace=error`. |
| 11 | `build-fwupd-input-pciback/patches/qubes-app-linux-input-proxy.patch` | `b23a8abb77bd531b` | `qubes-app-linux-input-proxy` `6a517c4c7dff` (`PASS`, 10 commits) | **`PASS`** | `export LC_ALL=C` in `qubes-input-sender` rejects UTF-8 service names under `en_US.UTF-8` and `printf '%q'` safely quotes `EVENT_FILE` containing newlines/shell metacharacters; `#ifdef __GLIBC__ optind = 0` eliminates mid-cluster `-xZ` heap-UAF/misparsing; `#ifndef FUZZING_BUILD_MODE_UNSAFE_FOR_PRODUCTION` keeps `fd 1` open with zero FD or memory leaks across 200+ fuzzer iterations. |

---

## 2. Real Bug Found (`FIX` Required): `11317b` Forged `sdwdate-gui-*` Tags + `kicksecure="1"` Bypass

### Root Cause
In `qubesadmin/backup/dispvm.py` (`RestoreInDisposableVM._finalize_domain()`), the repaired patch sanitizes `anon-vm`, `anon-gateway`, and `whonix-*` tags, plus `whonix-ws`/`whonix-gw` features on `AppVM`/`DispVM`, **but leaves `sdwdate-gui-client`, `sdwdate-gui-server`, and `kicksecure` untouched**.

`repair-h07-11317b/SUMMARY.md` (§3.4) assumed:
> "`sdwdate-gui-client` / `sdwdate-gui-server` tags are untouched, as before. The Whonix extension recomputes them on every qubesd start."

This fails in **two independent ways** against real `qubes-core-admin` + `qubes-core-admin-addon-whonix` (`qubeswhonix/__init__.py` + `80-whonix.policy`):

1. **Permanent bypass via passive crafted v4 backup archive (`kicksecure="1"`):**
   In `qubeswhonix/__init__.py:183-184`, `QubesWhonixExtension.apply_tags_and_features()` begins with:
   ```python
   if vm.features.check_with_template("kicksecure", None):
       return
   ```
   When a crafted Qubes format-v4 backup archive restores a non-Whonix `fedora-40` `AppVM` (`evil-sdw-kick`) carrying `features["kicksecure"] = "1"` and tags `sdwdate-gui-client` + `sdwdate-gui-server`, `qubeswhonix` returns early both during `on_property_set_template` and on every future `domain-load` (`qubesd` restart). `_finalize_domain()` removes neither `kicksecure` nor `sdwdate-gui-*`. As a result, `80-whonix.policy` permanently grants **silent (`notify=no`) `allow` qrexec access** on `sdwdate-gui.Connect`, `sdwdate-gui.ConnectCheck`, `sdwdate.Connect`, and `sdwdate.ConnectCheck`:
   - `evil-sdw-kick -> sys-whonix` (`allow:sys-whonix`)
   - `anon-whonix -> evil-sdw-kick` (`allow:evil-sdw-kick`)
2. **Pre-restart bypass via compromised `disp-backup-restore` (even without `kicksecure`):**
   If a compromised restore DisposableVM calls `v.tags.add("sdwdate-gui-client")` / `v.tags.add("sdwdate-gui-server")` *after* setting `v.template = "fedora-40"`, `_finalize_domain()` does not strip them and `qvm-backup-restore` does not restart `qubesd`, leaving those qrexec rules open until dom0 reboots or `qubesd` restarts.

### Exact Reproducer & Verbatim Output (`main` & `release4.3`)
- **Script:** `/srv/qubes-lab/runs/frontiers-20261203/verify-final-gemini/test_11317b_sdwdate_kicksecure.py`
- **Log:** `/srv/qubes-lab/runs/frontiers-20261203/verify-final-gemini/suite-a-11317b-repro.log`
- **Command:**
  ```bash
  /srv/qubes-lab/runs/frontiers-20261203/repair-h07-11317b/venvs/py312/bin/python \
    /srv/qubes-lab/runs/frontiers-20261203/verify-final-gemini/test_11317b_sdwdate_kicksecure.py main
  /srv/qubes-lab/runs/frontiers-20261203/repair-h07-11317b/venvs/py312/bin/python \
    /srv/qubes-lab/runs/frontiers-20261203/verify-final-gemini/test_11317b_sdwdate_kicksecure.py r43
  ```
- **Verbatim trace (identical on `main` and `r43`):**
  ```text
  === main: restore rc=0 ===

  --- right after restore
    evil-sdw-kick: remaining_tags=['audiovm-dom0', 'created-by-disp-backup-restore', 'guivm-dom0', 'restored-from-backup-at-2026-12-03', 'sdwdate-gui-client', 'sdwdate-gui-server']
    policy sdwdate-gui.Connect+ evil-sdw-kick -> sys-whonix        -> allow:sys-whonix
    policy sdwdate-gui.ConnectCheck+ evil-sdw-kick -> sys-whonix   -> allow:sys-whonix
    policy sdwdate-gui.Connect+ anon-whonix -> evil-sdw-kick       -> allow:evil-sdw-kick

  --- after qubesd restart
    evil-sdw-kick: remaining_tags=['audiovm-dom0', 'created-by-disp-backup-restore', 'guivm-dom0', 'restored-from-backup-at-2026-12-03', 'sdwdate-gui-client', 'sdwdate-gui-server']
    policy sdwdate-gui.Connect+ evil-sdw-kick -> sys-whonix        -> allow:sys-whonix
    policy sdwdate-gui.ConnectCheck+ evil-sdw-kick -> sys-whonix   -> allow:sys-whonix
    policy sdwdate-gui.Connect+ anon-whonix -> evil-sdw-kick       -> allow:evil-sdw-kick
  ```

### Recommended Minimal Fix for `11317b`
1. Include `'kicksecure'` in template-feature validation on `AppVM`/`DispVM` (deleting a directly-set `'kicksecure'` on an `AppVM`/`DispVM` if its template does not also provide `'kicksecure'`, matching `'whonix-ws'`/`'whonix-gw'`).
2. Gate `sdwdate-gui-client` identically to `anon-vm` (`whonix.get('whonix-ws', False) and not is_kicksecure`) and `sdwdate-gui-server` identically to `anon-gateway` (`whonix.get('whonix-gw', False) and not is_kicksecure`), matching `qubeswhonix.QubesWhonixExtension.apply_tags_and_features()` line-for-line while preserving `sdwdate-gui-client` on genuine `anon-whonix` and `sdwdate-gui-server` on genuine `sys-whonix`.
3. *(Doc accuracy note on `SUMMARY.md` §3.1)*: `issubclass(StandaloneVM, TemplateVM)` is `False`, so upstream `qubeswhonix.on_features_request` (`if not isinstance(vm, TemplateVM): return`) only allows `TemplateVM` (not `StandaloneVM`) to self-advertise `whonix-ws`/`whonix-gw` on boot; keeping `whonix-ws`/`whonix-gw` on restored `StandaloneVM`s is an intentional restore-usability trade-off rather than `qvm-features-request` behaviour.

---

## 3. Low / Non-Blocking Nit (`h08-01`)

- **Location:** `qubesadmin/tools/qvm_template.py`, `get_keys_for_repos()`:
  ```python
  repoids = [
      pat.strip()
      for op, raw in repos
      if op == 'repoid'
      for pat in raw.split(',')
      if pat.strip()
  ]
  if repoids:
      for info in repo_state.values():
          info['enabled'] = False
  ```
- **Observation (`suite-a-h07-h08.log`):** Passing an empty `--repoid=` (for example from an unset shell variable `qvm-template --repoid="$REPO" list`) produces `ns.repos = [('repoid', '')]`, which filters to `repoids = []` and skips `if repoids:`, returning `['qubes-templates-itl']` (default-enabled repos) instead of `[]` (whereas `dnf --repoid=""` enables no repos and errors). Checking `if any(op == 'repoid' for op, _ in repos):` before iterating `repoids` makes `--repoid=""` fail closed (`{}`).

---

## 4. Verification Artifacts in `verify-final-gemini/`

- `git-am-check.log` — Clean `git apply --check --whitespace=error` and `git am` checks across all 11 patch files (standalone and series forward/reverse).
- `suite-a-h07-h08.log` — `h07` cross-version CBOR sanitization (`python-fido2` `1.1.0`, `1.1.3`, `1.2.0`, `2.0.0`, `2.2.1`) and `h08-01` CLI parser `--repoid` / `--enablerepo` / `--disablerepo` verification.
- `suite-a-11317b-repro.log` & `test_11317b_sdwdate_kicksecure.py` — End-to-end format-v4 archive reproduction of the `11317b` `sdwdate-gui-*` + `kicksecure="1"` bypass on `main` and `release4.3`.
- `suite-b-11331c.log` & `test_11331c_adv.c` — ASan/UBSan/LSan verification of `11331c` (`MAP -> mmap -> UNMAP -> MAP -> mremap`, forked VMAs, multi-page sub-range `mremap`, interleaved active/reapable gaps, `out_put_map` race unwind, `INT_MAX` `-ENOSPC` overflow guard).
- `suite-c-fwupd-input-pciback.log` — Containerized verification (`localhost/bfip-fc41:locale`) of `qubes-pciback.sh` under `/bin/sh` POSIX + real `dracut` 103 + `LC_ALL=en_US.UTF-8`, `qubes-input-sender` UTF-8 rejection & newline/metacharacter quoting, `input-proxy-receiver` ASan heap-freed `argv` `optind = 0` + 200-iteration `fd 1`/FD-leak test, and `fwupd` `_specify_updatevm()` + `main()` `--url=` adversarial checks.
