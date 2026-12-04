# Final Verification of v3.1 Patches (`repair-4-patches`) — **10/10 PASS**

- **Reviewer Model Provenance:** `gemini/gemini-4-carbon`
- **Date:** 2026-12-04
- **Workspace:** `/srv/qubes-lab/runs/frontiers-20261203/verify-final-gemini-4p/r4/`
- **Evidence Tier:** Source-bound Python/API unit tests and 10,000-case randomized GuiVM isolation fuzzing (`5,000` `main` + `5,000` `release4.3`), combined with `r3` C (`-Wall -Wextra -Werror -fsanitize=address,undefined`) + real `pulseaudio` 16.1 verification on the AWS build host. **Not a live Qubes OS 4.3.2 dom0 test.** `/srv/qubes-lab/repos/` and `/srv/qubes-lab/tracker/` were untouched.

---

## Overall Verdict: **PASS (`10/10` patch files across `main` and `release4.3`)**

| Patch File | SHA-256 | Status vs `r3` | `git am --whitespace=error` | Verification Verdict |
|---|---|---|---|---|
| `11317c-qubes-core-admin-duplicate-ip-firewall-main.patch` | `da9974490187...9e32` | Updated (v3.1) | **PASS** (`afb194637fe5 -> 6ea44abbc56b`) | **PASS** |
| `11317c-qubes-core-admin-duplicate-ip-firewall-r43.patch` | `5441c02bff67...9f09` | Updated (v3.1) | **PASS** (`16d5a7333423 -> b5bc51751c42`) | **PASS** |
| `11317d-qubes-core-admin-client-clone-skip-ip-main.patch` | `a790b3df0ce6...d6cf` | **Unchanged (`== r3`)** | **PASS** (verified in `r3`) | **PASS** |
| `11317d-qubes-core-admin-client-clone-skip-ip-r43.patch` | `1a5e6d978af1...a398` | **Unchanged (`== r3`)** | **PASS** (verified in `r3`) | **PASS** |
| `h02-qubes-core-qrexec-policy-main.patch` | `64e8be57535d...eaf2` | Updated (v3.1) | **PASS** (`662cbf08f743 -> 6929dbd6e347`) | **PASS** |
| `h02-qubes-core-qrexec-policy-r43.patch` | `d7aecd774de0...d2f5` | Updated (v3.1) | **PASS** (`205db68abd6d -> 679cc5a93b95`) | **PASS** |
| `h03-qubes-gui-daemon-frame-extents-mapnotify-mic-main.patch` | `18750b72f495...28ae` | **Unchanged (`== r3`)** | **PASS** (verified in `r3`) | **PASS** |
| `h03-qubes-gui-daemon-frame-extents-mapnotify-mic-r43.patch` | `0d388840675b...be8d` | **Unchanged (`== r3`)** | **PASS** (verified in `r3`) | **PASS** |
| `11330c-qubes-gui-daemon-pacat-vchan-main.patch` | `1845093646ef...0637` | **Unchanged (`== r3`)** | **PASS** (verified in `r3`) | **PASS** |
| `11330c-qubes-gui-daemon-pacat-vchan-r43.patch` | `5c4acbe6b1db...ee27` | **Unchanged (`== r3`)** | **PASS** (verified in `r3`) | **PASS** |

---

## v3.1 Verification Details (`r4/test_r4_verify.py`, `r4/logs/r4-verify.log`)

1. **Unchanged Artifacts (`11317d`, `h03`, `11330c` on `main` & `r43`):**
   - Confirmed exact byte-for-byte SHA-256 match between `/srv/qubes-lab/runs/frontiers-20261203/repair-4-patches/` and `history/v3/` for all 6 files.

2. **`11317c-qubes-core-admin-duplicate-ip-firewall-{main,r43}.patch` — PASS:**
   - **Pairwise `default_netvm` checks (`BUG1a`, `BUG1b`, IPv6 while disabled, and `DispVM` `10.138.x.y` vs `StandaloneVM`):** `_setter_default_netvm` tracks `moving_ip4` and `moving_ip6` via `qubes.vm.mix.net.addresses_on(vm, value)` alongside `check_netvm_ip_conflict(vm, value)`. All colliding `default_netvm` transitions raise `QubesValueError` with zero side effects (`app.default_netvm` and VM `netvm` remain unchanged).
   - **`TemplateVM` skip & clean transitions:** `TemplateVM`s (`netvm=None`) remain excluded so squatting a `TemplateVM`'s theoretical `qid` address never blocks `app.default_netvm` updates.
   - **In-repo `qubes/tests/vm/mix/net.py`:** `24 passed` on both `main` and `r43` (`0` failures, including `11/11` `TC_10_DuplicateIPAndFirewallGuard`).

3. **`h02-qubes-core-qrexec-policy-{main,r43}.patch` — PASS:**
   - **`qvc.Webcam` `@default` with empty `guivm`-owned targets:** Escalates to `dom0` when `sys-gui.guivm == "dom0"`, offering only `dom0` and headless qubes (`['dom0', 'sys-usb-headless']`) while strictly excluding non-headless `dom0`-displayed qubes (`dom0-vault`).
   - **`sys-gui-gpu` & `dom0-vault`-only `@default` calls:** Strictly denied with zero prompts when `guivm` is not shown by `dom0` (`sys-gui-gpu`, `test_040`) or when only `dom0`-displayed qubes (`dom0-vault`) exist in `targets_for_ask`.
   - **`test_014` preserved:** `@default` calls where `guivm` owns at least one target (`qubes.Filecopy` without target) stay on `guivm` offering only `guivm`-owned targets.
   - **Randomized GuiVM isolation fuzzer (`5,000` `main` + `5,000` `r43` = `10,000` cases) + in-repo `pytest`:** `0` isolation bypasses, `0` icon leaks, `0` illegal `dom0` escalations; `142 passed, 42 subtests passed` on both `main` and `r43`.
