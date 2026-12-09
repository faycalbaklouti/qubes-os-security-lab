# Independent Opposite-Family QA & Patch Review — `lane-v2-rebase-stack-lint` (9 December 2026)

- **Reviewer:** `gemini/gemini-4-carbon`
- **Target under review (treated strictly read-only):** `/srv/qubes-lab/runs/expansion-20261209/lane-v2-rebase-stack-lint/` (`SUMMARY.md`, `rebase-and-lint-matrix.md`, and all 20 replacement `.patch` files in `out/`)
- **Isolated verification workspace:** `/srv/qubes-lab/runs/expansion-20261209/verify-carbon-v2/`
- **Evidence tier:** Fresh-clone `git am --whitespace=error` replays (standalone, full-stack, and commuted orders), full tree/commit diffs against `/srv/qubes-lab/tracker/patches/verified/`, `pylint 4.1.5` / `black 26.10.1` / `mypy 2.4.1`, `dash -n` / `bash -n`, Fedora 41 (`Python 3.13.9`, `pytest 8.3.4`, `unittest`) unit-test execution, **real Fedora 41 `rpmbuild -bb` (`RPM 4.20.1` + `brp-python-bytecompile` + `check-files`)** on `qubes-mgmt-salt-dom0-update`, `qubes-core-agent-linux` (`core-agent.spec.in` `%files`), and `qubes-core-admin` (`core-dom0.spec.in` `%files`), `git patch-id --stable` verification, and programmatic + manual spot-checks of the 324-file / 350-row Dec-09 matrix. No live Qubes OS dom0/VM test was run here, and no new security impact is claimed.

---

## Executive Summary

- **17 of 20 `.patch` files in `out/`: `PASS`**
- **3 of 20 `.patch` files in `out/`: `NEEDS-CHANGE`** (exact, tested minimal diffs below)
- **Matrix & summary (`rebase-and-lint-matrix.md`, `SUMMARY.md`): `NEEDS-CHANGE`** on two over-broad standalone claims exposed during independent testing:
  1. **`out/core-python/11319-qubes-core-admin-firewall-expire-reload-r43.patch` (`NEEDS-CHANGE`) + `SUMMARY.md` §2 / `rebase-and-lint-matrix.md` Row 12:** Porting `self.cancel_expire_timer()` / `self._firewall.cancel_expire_timer()` from `11319-main` made `11319-r43` semantically dependent on `11318-r43`. When stacked after `11318-r43`, it is 100% clean (`pylint` 0 new messages, `black -l80` exit 0, `mypy` 0 new errors, `qubes/tests/firewall.py` `60 passed, 2 xfailed`). However, because its 3-line diff context in `qubes/firewall.py` does not touch `11318-r43`'s hunks, standalone `git am --whitespace=error` on bare `release4.3` (`16d5a73334`) **succeeds silently with exit 0** (leading `50-replay.sh`, `SUMMARY.md` §2, and `rebase-and-lint-matrix.md` Row 12 to report that `11319-r43` works `"alone on the branch head"`), while **breaking every `Firewall(vm)` instantiation at runtime with `AttributeError: 'Firewall' object has no attribute 'cancel_expire_timer'`** (`qubes/tests/firewall.py`: `11 failed, 5 errors` vs `60 passed` on the old standalone `11319-r43`, plus 4 standalone `pylint` errors: `E1101` × 2, `W0201` × 2). Extending hunk 3 of `qubes/firewall.py` by 6 context lines anchors `git am` to `11318-r43` without altering a single byte of the stacked tree (`f1d31c5f0c6d`) or requiring any change to `s5b-r43`, `p6-r43`, or `pass2-r43`.
  2. **`out/post-saturation/pass2-unified/qubes-core-agent-linux-main.patch` & `-r43.patch` (`NEEDS-CHANGE`):** The published `pass2-unified/qubes-core-agent-linux-{main,r43}.patch` files applied standalone on bare `origin/main` (`573c5c0571`) / `origin/release4.3` (`e1cf5585c0`) AND commuted in either order with `p6-qubesd-net-whonix/qubes-core-agent-linux-{main,r43}.patch` (as documented in `pass2-unified/README.md` and claimed in `rebase-and-lint-matrix.md` Rows 142 & 143: `"alone on the branch head"`). Because `stackfix.py` inserted `pass2` commit `06/12`'s `test_rpc_scripts.py*` immediately below `p6`'s `test_qubes_iptables.py*` in `rpm_spec/core-agent.spec.in`, both `out/` `pass2` files **fail standalone `git am --whitespace=error`** (`error: patch failed: rpm_spec/core-agent.spec.in:1108` / `:1082`) and **fail to commute before `p6`**. Anchoring the 4 `%files` additions after `test_firewall.py*` (lines `1101`–`1104` on `main`, `1075`–`1078` on `release4.3`) leaves `out/post-saturation/p6-qubesd-net-whonix/qubes-core-agent-linux-{main,r43}.patch` untouched (`PASS`), restores standalone `git am --whitespace=error` and exact `p6 <-> pass2` tree commutativity, and passes real Fedora 41 `rpmbuild -bb`.

---

## Per-File Verdict Table (All 20 `out/` Patch Files + Matrix/Summary)

| # | File (relative to `lane-v2-rebase-stack-lint/`) | SHA-256 (`out/`) | Verdict | Key Verification Notes |
|---:|---|---|---|---|
| 1 | `out/saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-usb-proxy-main.patch` | `6803195947db...` | **PASS** | Clean 2-commit rebase on `v4.3.8` (`ae8b6034f7`); drops upstreamed `_serial` hunk (`b59e15d`), preserves PR `#64` `safe_chars` (`b2d6bfa`), renames `test_100` -> `test_110`; `21/21` `TC_30`+`TC_40` pass (`4` `TC_40` fail pre-fix on base), `mypy`/`dash -n`/`bash -n` clean, 0 new `pylint` messages on `core3ext.py`, 0 new `black -l80` diff lines on `qubesusbproxy/`. |
| 2 | `out/saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-usb-proxy-r43.patch` | `6803195947db...` | **PASS** | `origin/release4.3 == origin/main == ae8b6034f7`; byte-identical to #1; shell/RPC output matches old `r43` stack + upstream `e15ab90`. |
| 3 | `out/post-saturation/p5-ipc-userspace/qubes-app-linux-usb-proxy-main.patch` | `6803195947db...` | **PASS** | Byte-identical to #1, preserving the `post-saturation/README.md` deduplication convention (`apply once, not twice`). |
| 4 | `out/post-saturation/p5-ipc-userspace/qubes-app-linux-usb-proxy-r43.patch` | `6803195947db...` | **PASS** | Byte-identical to #1/#2 now that `release4.3 == main`; update `p5-ipc-userspace/README.md` when publishing so users apply once rather than stacking on `s6-r43`. |
| 5 | `out/core-python/11317a-qubes-core-admin-tag-created-vm-with-r43.patch` | `8029278ea539...` | **PASS** | Registers `qubes.tests.ext_admin` in `qubes/tests/__init__.py` (`0 -> 5` tests discovered by `qubes.tests.load_tests`) and adds `%{python3_sitelib}/qubes/tests/ext_admin.py` to `rpm_spec/core-dom0.spec.in`; standalone & stack `git am --whitespace=error`, `pylint`/`black -l80`/`mypy`, `5/5` pytest, and real Fedora 41 `rpmbuild -bb` `.pyc` packaging all pass. |
| 6 | `out/core-python/11317c-qubes-core-admin-duplicate-ip-firewall-r43.patch` | `fc9c9fa3f564...` | **PASS** | Zero semantic change: only shortens 2 test method names to fit `release4.3` `.pylintrc` 50-char limit and wraps 1 comment; standalone & stack `git am --whitespace=error`, `pylint` 0 new, `black -l80` exit 0, `27 passed` in `vm/mix/net.py`. |
| 7 | `out/core-python/11318-qubes-core-admin-dispvm-firewall-r43.patch` | `b146805309c1...` | **PASS** | Initializes `self._expire_timer = None` in `Firewall.__init__`, adds public `Firewall.cancel_expire_timer()`, preserves `has_firewall()` on `release4.3`, re-wraps `with` blocks (`black -l80`), and uses `+5s` + computed sleep; standalone & stack `git am --whitespace=error`, `pylint` 0 new, `black -l80` exit 0, `26 passed` in `vm/dispvm.py`. |
| 8 | `out/core-python/11319-qubes-core-admin-firewall-expire-reload-r43.patch` | `6bac35739a16...` | **NEEDS-CHANGE** | Stacked on `11318-r43`: 100% sound (`pylint` 0 new, `black -l80` exit 0, `60 passed` in `firewall.py`, `has_firewall()` preserved). Standalone on `16d5a73334`: `git am --whitespace=error` succeeds silently without conflict, crashing every `Firewall(vm)` with `AttributeError: 'Firewall' object has no attribute 'cancel_expire_timer'` (`11 failed, 5 errors`). Anchor hunk 3 of `qubes/firewall.py` to `11318-r43` (minimal diff in §2.1). |
| 9 | `out/saturation/s5-admin-salt-ansible-aem/qubes-core-admin-s5b-r43.patch` | `0fdd0aa06c53...` | **PASS** | Zero semantic change: wraps `_uuid_regex = re.compile(...)` in commit 3/7 across 3 lines with identical regex bytes; standalone & stack `git am --whitespace=error`, `pylint` 0 new, `black -l80` exit 0. |
| 10 | `out/post-saturation/p6-qubesd-net-whonix/qubes-core-admin-r43.patch` | `faf888a3ea34...` | **PASS** | Context-only refresh for `11319-r43`'s 1-line list comprehensions in `qubes/firewall.py`; `+`/`-` lines unchanged; commutes cleanly with `pass2-r43` to identical tree `f1d31c5f0c6d`. |
| 11 | `out/post-saturation/pass2-unified/qubes-core-admin-r43.patch` | `6c489873ae43...` | **PASS** | Adds `%{python3_sitelib}/qubes/tests/test_security_hardening.py` to `rpm_spec/core-dom0.spec.in`; stack + commuted `git am --whitespace=error` (`f1d31c5f0c6d`), `pylint`/`black -l80`/`mypy` clean, `7/7` pytest pass, real Fedora 41 `rpmbuild -bb` packages `.py` + both `.cpython-313*.pyc` files cleanly. |
| 12 | `out/post-saturation/pass2-unified/qubes-core-admin-main.patch` | `1bf9f610215e...` | **PASS** | Adds `%{python3_sitelib}/qubes/tests/test_security_hardening.py` to `rpm_spec/core-dom0.spec.in` on `main` (`cbc49fc803`); stack + commuted `git am --whitespace=error` (`a2bc660ff749`), `pylint`/`black -l80`/`mypy` clean, `7/7` pytest pass, real Fedora 41 `rpmbuild -bb` PASS. |
| 13 | `out/post-saturation/p6-qubesd-net-whonix/qubes-core-agent-linux-main.patch` | `a376318fcda5...` | **PASS** | Adds `%{python3_sitelib}/qubesagent/test_qubes_iptables.py*` to `rpm_spec/core-agent.spec.in`; standalone & stack `git am --whitespace=error` on `573c5c0571` PASS; real Fedora 41 `rpmbuild -bb` packages `.py` + `.cpython-313*.pyc` via `%{python3_sitelib}/qubesagent/__pycache__`. |
| 14 | `out/post-saturation/p6-qubesd-net-whonix/qubes-core-agent-linux-r43.patch` | `f512878de0aa...` | **PASS** | Same `%files` addition on `release4.3` (`e1cf5585c0`); standalone & stack `git am --whitespace=error` and real Fedora 41 `rpmbuild -bb` PASS. |
| 15 | `out/post-saturation/pass2-unified/qubes-core-agent-linux-main.patch` | `58638bd34d9c...` | **NEEDS-CHANGE** | Commit `06/12`'s `rpm_spec/core-agent.spec.in` hunk includes `p6`'s `test_qubes_iptables.py*` in its context, breaking standalone `git am --whitespace=error` on `573c5c0571` (contradicting matrix Row 142) and breaking `pass2 -> p6` commutativity (`pass2-unified/README.md`). Anchor the 4 `%files` lines after `test_firewall.py*` (minimal diff in §3.1). |
| 16 | `out/post-saturation/pass2-unified/qubes-core-agent-linux-r43.patch` | `c4641d5b6969...` | **NEEDS-CHANGE** | Same `%files` hunk coupling to `p6` on `e1cf5585c0` (contradicting matrix Row 143 and breaking `pass2 -> p6` commutativity). Anchor the 4 `%files` lines after `test_firewall.py*` (minimal diff in §3.2). |
| 17 | `out/post-saturation/pass2-unified/qubes-mgmt-salt-dom0-update.patch` | `ec7f49dbcc76...` | **PASS** | Moves `tests/test_dom0_update.py` -> `ci/test_dom0_update.py` so `qubes-mgmt-salt`'s `Makefile.install` (`cp -r tests $(DESTDIR).../update`) no longer installs an unpackaged pytest file into `/srv/formulas/test/update-formula/update/`; standalone `git am --whitespace=error` on `main` (`320420b88e`) & `release4.3` (`0d17a8385d`), `7/7` pytest pass, real Fedora 41 `rpmbuild -bb` exit `1 -> 0` on both `4.3.6` and `4.3.5`. |
| 18 | `out/saturation/s6-ipc-unpacker-usb-auth/qubes-core-qubesdb-main.patch` | `e695a6acb9ed...` | **PASS** | Commit 2/2 message replaces non-existent `sanitize_hdr()` with `verify_hdr()` (`daemon/db-cmds.c:96`); `git patch-id --stable` (`ee7f88ee...`, `8e8ce032...`) and tree (`4816265eeed7`, + `pass2` `965390ac32aa`) identical to published file. |
| 19 | `out/saturation/s6-ipc-unpacker-usb-auth/qubes-core-qubesdb-r43-v434.patch` | `e695a6acb9ed...` | **PASS** | Byte-identical (`e695a6ac...`) and `git patch-id`/tree-identical to #18 on `ec6e82998c`. |
| 20 | `out/saturation/s6-ipc-unpacker-usb-auth/qubes-core-qubesdb-r43.patch` | `b04ff4dd54e9...` | **PASS** | Same commit-message fix on `v4.3.3` (`aeb3c8d848` + `11322`); `git patch-id --stable` (`231c4dc3d7d5...`) and tree (`52ed0a8b6575`, + `pass2` `08290d8c4be0`) identical to published file. |
| — | `SUMMARY.md` & `rebase-and-lint-matrix.md` | — | **NEEDS-CHANGE** | All 324 files / 350 rows accounted for and 3 `--whitespace=nowarn` inner-patch rows verified (`105 + 6 + 7 = 118` inner-patch lines, 0 outer whitespace lines), but `SUMMARY.md` §2 and `rebase-and-lint-matrix.md` Row 12 inaccurately state `11319-r43` applies standalone on bare `release4.3` (minimal diff in §5.1). |

---

## Detailed Technical Findings & Verified Minimal Diffs

### 1. `qubes-app-linux-usb-proxy` `v4.3.8` (`ae8b6034f7`) Rebase (`PASS` — 4/4 files)

- **Upstream PR `#64` interaction (`b2d6bfa` & `b59e15d`):**
  - `origin/main` and `origin/release4.3` both point to `ae8b6034f7c850afe231f787bdd4e210d3a30e41` (`v4.3.8`).
  - Upstream `b2d6bfa` added `self._device_id_safe_chars` sanitization to `untrusted_vendor_id`, `untrusted_product_id`, and `untrusted_serial`, plus `TC_30_USBProxy_core3` tests `test_100`–`test_102`. Upstream `b59e15d` fixed F5 (`self._serial = result["serial"] = ...` instead of overwriting `self._name`).
  - Diffing `(e15ab90f9a + published main patch)` against `(ae8b6034f7 + out/ patch)` confirms **zero unintended code delta**: the only differences across the entire working tree (`ca855d278450`) are upstream's `4.3.8` `version`/`debian/changelog`, upstream `b2d6bfa`'s `safe_chars` + `test_100`–`102`, and renaming our caching regression test to `test_110_device_name_and_serial_cached`.
  - Diffing `(207cf66afa + published s6-r43 + p5-r43)` against `(ae8b6034f7 + out/ patch)` confirms `src/usb-export`, `src/usb-import`, and `src/usb-reset` are byte-for-byte identical, and `qubes-rpc/qubes.USBDetach` differs solely by upstream commit `e15ab90` (`q-dev: fix sys-usb kernel panic on usb detach`), which upstream `release4.3` now ships.
- **Replay, tests, and linters:**
  - `git am --whitespace=error` succeeds cleanly on fresh `ae8b6034f7` clones. All 4 files in `out/` (`s6` & `p5`, `main` & `r43`) share SHA-256 `6803195947dbeec04b7274d2c51f93570c0390ff690147cdd4330778d3f3795a`.
  - Fedora 41 (`Python 3.13.9`) `pytest` and `unittest` (`list_unit_tests()`): `15/15` pass at base `ae8b6034f7`; running the new test file against unpatched `ae8b6034f7` fails all `4` `TC_40_USBProxy_scripts` dash/sysfs tests while `test_110_device_name_and_serial_cached` passes (confirming upstream `b59e15d`); `21/21` pass after commit 1/2 and after commit 2/2.
  - `mypy --ignore-missing-imports qubesusbproxy`: `0` issues at base, commit 1/2, and commit 2/2. `pylint`: `0` new messages on `qubesusbproxy/core3ext.py`. `black -l80`: `0` new diff lines on `qubesusbproxy/`. `dash -n` (`qubes.USB`, `qubes.USBAttach`, `qubes.USBDetach`, `usb-detach-all`, `usb-import`), `bash -n` (all shell scripts including `usb-export`), and `py_compile` (`usb-reset`) all pass.
  - **Tracker README note:** When copying `out/` into `tracker/patches/verified/`, update `post-saturation/p5-ipc-userspace/README.md` so the `qubes-app-linux-usb-proxy-r43.patch` row mirrors `-main.patch` (`byte-identical to s6 — apply one or the other, not both`).

---

### 2. `qubes-core-admin` `release4.3` (`16d5a73334`) & `main` (`cbc49fc803`) Stack (7/8 `PASS`, 1/8 `NEEDS-CHANGE`)

- **Full-tree semantic audit (`r43-old` vs `r43-new` and `main-old` vs `main-new`):**
  - `has_firewall()` is preserved in `qubes/vm/mix/net.py:1037` and called consistently in `qubes/vm/dispvm.py:537`, `qubes/tests/vm/dispvm.py`, and `qubes/tests/firewall.py`.
  - `11317a-r43` registers `"qubes.tests.ext_admin"` in `qubes/tests/__init__.py:load_tests()`; verified in Fedora 41 container that `qubes.tests.load_tests(unittest.defaultTestLoader, ...)` discovers `5` `ext_admin` tests on `release4.3` (`6` on `main`) and all pass.
  - `11317c-r43` only shortens 2 test names to `<= 50` chars after `test_NNN_` and wraps 1 comment.
  - `11318-r43` initializes `self._expire_timer = None` in `Firewall.__init__`, adds `Firewall.cancel_expire_timer()`, wraps `with` statements to 80 columns, adds `# pylint: disable=protected-access` in `files_to_backup`, and uses `+5` s + computed `max(0.0, expire_ts - now) + 0.3` sleep.
  - `s5b-r43` commit 3/7 wraps `_uuid_regex = re.compile(rb"\Auuid:[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}\Z")` across 3 lines with zero regex modification.
  - `p6-r43` only updates 2 context blocks in `qubes/firewall.py` around `11319-r43`'s single-line list comprehensions, and commutes in either order with `pass2-r43` to the exact same final tree `f1d31c5f0c6d` (just as `p6-main` and `pass2-main` commute to `a2bc660ff749`).
  - **Per-commit linters & tests:** Across all 17 `release4.3` states (`00`–`16`) and `main` final state, `pylint --rcfile=.pylintrc qubes` adds `0` messages, `black -l80 --check --extend-exclude artifacts/ qubes` exits `0`, and `mypy --ignore-missing-imports --exclude tests/ qubes` matches upstream's baseline (`3` pre-existing errors). Standalone `11317a-r43`, `11317c-r43`, `11318-r43`, `s5b-r43`, and pair `11318-r43 + 11319-r43` also pass all three linters cleanly.
  - **Real Fedora 41 `rpmbuild -bb` (`core-dom0.spec.in`):** Because `core-dom0.spec.in` includes `%dir %{python3_sitelib}/qubes/tests/__pycache__` and `%{python3_sitelib}/qubes/tests/__pycache__/*`, adding `%{python3_sitelib}/qubes/tests/ext_admin.py` (`11317a-r43`) and `%{python3_sitelib}/qubes/tests/test_security_hardening.py` (`pass2` `main` & `r43`) packages both the `.py` files and Python 3.13's `.cpython-313.pyc` + `.cpython-313.opt-1.pyc` files with `0` unpackaged files in real `rpmbuild -bb`.
- **Defect in `out/core-python/11319-qubes-core-admin-firewall-expire-reload-r43.patch` (`NEEDS-CHANGE`):**
  - Calling `self.cancel_expire_timer()` in `Firewall._schedule_expire()` and `self._firewall.cancel_expire_timer()` in `NetVMMixin._cancel_firewall_timer()` requires `11318-r43`.
  - Unlike `11319-main.patch` (which fails `git am` on bare `main` and is marked `APPLIES-ON-STACK`), `out/core-python/11319-qubes-core-admin-firewall-expire-reload-r43.patch` applies cleanly with `git am --whitespace=error` on bare `16d5a73334` without `11318-r43`, causing `11 failed, 5 errors` (`AttributeError: 'Firewall' object has no attribute 'cancel_expire_timer'`) in `qubes/tests/firewall.py` (where the published standalone `11319-r43` passed `60/60`) and `4` standalone `pylint` errors (`E1101` × 2, `W0201` × 2).

#### 2.1 Exact Minimal Diff for `out/core-python/11319-qubes-core-admin-firewall-expire-reload-r43.patch`

Extending hunk 3 of `qubes/firewall.py` by 6 trailing context lines anchors `11319-r43` to `11318-r43`'s `self.cancel_expire_timer()` block so standalone `git am --whitespace=error` on bare `16d5a73334` refuses cleanly (`error: patch failed: qubes/firewall.py:629`), while `11318-r43 + 11319-r43` and the full 7-patch `release4.3` stack apply with `git am --whitespace=error` to the **exact same tree `f1d31c5f0c6d`** (zero changes needed in `s5b-r43`, `p6-r43`, or `pass2-r43`):

```diff
--- a/out/core-python/11319-qubes-core-admin-firewall-expire-reload-r43.patch
+++ b/out/core-python/11319-qubes-core-admin-firewall-expire-reload-r43.patch
@@ -19,6 +19,8 @@
 and schedule timers for future expirations, without touching or creating
 firewall.xml on qubes without expire= rules.
 
+Note: stacks on 11318 (uses Firewall.cancel_expire_timer()).
+
 Fixes QubesOS/qubes-issues#11319
 
 Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>
@@ -115,7 +117,7 @@
  
      def load_v1(self, xml_root):
          """Load old (Qubes < 4.0) firewall XML format"""
-@@ -629,6 +691,8 @@ class Firewall:
+@@ -629,12 +691,14 @@ class Firewall:
                  firewall_conf, permissions=0o664
              ) as tmp_io:
                  xml_tree.write(tmp_io, encoding="UTF-8", pretty_print=True)
@@ -124,6 +126,12 @@
          except EnvironmentError as err:
              msg = "firewall save error: {}".format(err)
              self.vm.log.error(msg)
+             raise qubes.exc.QubesException(msg)
+ 
+         self.vm.fire_event("firewall-changed")
+ 
+         if nearest_expire is not False:
+             self.cancel_expire_timer()
 diff --git a/qubes/tests/firewall.py b/qubes/tests/firewall.py
 index 7776894c..5126a2c1 100644
 --- a/qubes/tests/firewall.py
```

---

### 3. `qubes-core-agent-linux` (`%files` updates) & `qubes-mgmt-salt-dom0-update` (`ci/` test path move) (3/5 `PASS`, 2/5 `NEEDS-CHANGE`)

- **Fedora 41 RPM `__pycache__` `%files` verification (`rpm_spec/core-agent.spec.in`):**
  - Exact spec inspection + real Fedora 41 `rpmbuild -bb` (`RPM 4.20.1`, `Python 3.13.9`, `brp-python-bytecompile`, `check-files`) confirms `core-agent.spec.in` lists `%{python3_sitelib}/qubesagent/__pycache__` **without `%dir`** (line 1099 on `main`, line 1073 on `release4.3`), which recursively owns `__pycache__/` and all `.cpython-313.pyc` and `.cpython-313.opt-1.pyc` bytecode files inside it, while individual module entries use `%{python3_sitelib}/qubesagent/<name>.py*`.
  - Real `rpmbuild -bb` verified that all 5 new test modules (`test_qubes_iptables.py`, `test_rpc_scripts.py`, `test_firewall_leaks.py`, `test_startapp.py`, `test_vif_route_qubes.py`) and all 10 corresponding `__pycache__/test_*.cpython-313{.opt-1,}.pyc` files are packaged cleanly with `0` unpackaged files and `0` duplicate-entry warnings, and all `14/14` unit tests across those 5 modules pass under Python 3.13.9.
- **`qubes-mgmt-salt-dom0-update` (`PASS`):**
  - Verified with `qubes-mgmt-salt`'s real `Makefile.install` + `yaml-dumper` + Fedora 41 `rpmbuild -bb`: the published patch fails `rpmbuild -bb` (`exit 1: Installed (but unpackaged) file(s) found: /srv/formulas/test/update-formula/update/test_dom0_update.py`), while `out/post-saturation/pass2-unified/qubes-mgmt-salt-dom0-update.patch` (`ci/test_dom0_update.py`) applies with `git am --whitespace=error` on both `origin/main` (`320420b88e`, v4.3.6) and `origin/release4.3` (`0d17a8385d`, v4.3.5), passes `rpmbuild -bb` (`exit 0`) on both branches, passes `bash -n` and `py_compile`, and passes `7/7` pytest tests.
- **Defect in `out/post-saturation/pass2-unified/qubes-core-agent-linux-{main,r43}.patch` (`NEEDS-CHANGE`):**
  - Appending `test_rpc_scripts.py*` in commit `06/12` immediately after `p6`'s `test_qubes_iptables.py*` broke standalone `git am --whitespace=error` on bare `origin/main` (`573c5c0571`) and bare `origin/release4.3` (`e1cf5585c0`) (contradicting `rebase-and-lint-matrix.md` Rows 142 & 143) and broke `pass2 -> p6` commutativity (contradicting `pass2-unified/README.md`).
  - Placing the 4 `pass2` `%files` entries immediately after `%{python3_sitelib}/qubesagent/test_firewall.py*` separates them by 6 untouched lines from `p6`'s hunk at `test_getimgrgba.py*`. Tested: `out/post-saturation/p6-qubesd-net-whonix/qubes-core-agent-linux-{main,r43}.patch` remain completely unchanged (`PASS`), while `pass2-{main,r43}` pass `git am --whitespace=error` standalone, in `11320 -> 11321 -> h12-04 -> s6 -> p6 -> pass2`, and in `11320 -> 11321 -> h12-04 -> s6 -> pass2 -> p6` (producing identical trees `4676053e5940` on `main` and `c32ab496e695` on `release4.3`), and pass real Fedora 41 `rpmbuild -bb` both standalone and stacked.

#### 3.1 Exact Minimal Diff for `out/post-saturation/pass2-unified/qubes-core-agent-linux-main.patch`

```diff
--- a/out/post-saturation/pass2-unified/qubes-core-agent-linux-main.patch
+++ b/out/post-saturation/pass2-unified/qubes-core-agent-linux-main.patch
@@ -1139,17 +1139,17 @@
 +if __name__ == '__main__':
 +    unittest.main()
 diff --git a/rpm_spec/core-agent.spec.in b/rpm_spec/core-agent.spec.in
-index d7e7d2fd..6f2895c2 100644
+index faa5cb55..1374fee0 100644
 --- a/rpm_spec/core-agent.spec.in
 +++ b/rpm_spec/core-agent.spec.in
-@@ -1108,6 +1108,7 @@ rm -f %{name}-%{version}
- %{python3_sitelib}/qubesagent/test_tools.py*
- %{python3_sitelib}/qubesagent/test_getimgrgba.py*
- %{python3_sitelib}/qubesagent/test_qubes_iptables.py*
+@@ -1101,6 +1101,7 @@ rm -f %{name}-%{version}
+ %{python3_sitelib}/qubesagent/__init__.py*
+ %{python3_sitelib}/qubesagent/firewall.py*
+ %{python3_sitelib}/qubesagent/test_firewall.py*
 +%{python3_sitelib}/qubesagent/test_rpc_scripts.py*
- 
- %dir /usr/share/qubes/mime-override
- /usr/share/qubes/mime-override/globs
+ %{python3_sitelib}/qubesagent/vmexec.py*
+ %{python3_sitelib}/qubesagent/test_vmexec.py*
+ %{python3_sitelib}/qubesagent/xdg.py*
 -- 
 2.43.0
 
@@ -1672,17 +1672,17 @@
 +if __name__ == '__main__':
 +    unittest.main()
 diff --git a/rpm_spec/core-agent.spec.in b/rpm_spec/core-agent.spec.in
-index 6f2895c2..55b6fba0 100644
+index 1374fee0..fa29bf39 100644
 --- a/rpm_spec/core-agent.spec.in
 +++ b/rpm_spec/core-agent.spec.in
-@@ -1109,6 +1109,7 @@ rm -f %{name}-%{version}
- %{python3_sitelib}/qubesagent/test_getimgrgba.py*
- %{python3_sitelib}/qubesagent/test_qubes_iptables.py*
+@@ -1102,6 +1102,7 @@ rm -f %{name}-%{version}
+ %{python3_sitelib}/qubesagent/firewall.py*
+ %{python3_sitelib}/qubesagent/test_firewall.py*
  %{python3_sitelib}/qubesagent/test_rpc_scripts.py*
 +%{python3_sitelib}/qubesagent/test_firewall_leaks.py*
- 
- %dir /usr/share/qubes/mime-override
- /usr/share/qubes/mime-override/globs
+ %{python3_sitelib}/qubesagent/vmexec.py*
+ %{python3_sitelib}/qubesagent/test_vmexec.py*
+ %{python3_sitelib}/qubesagent/xdg.py*
 -- 
 2.43.0
 
@@ -1819,17 +1819,17 @@
 +if __name__ == '__main__':
 +    unittest.main()
 diff --git a/rpm_spec/core-agent.spec.in b/rpm_spec/core-agent.spec.in
-index 55b6fba0..7fd3631f 100644
+index fa29bf39..783e6590 100644
 --- a/rpm_spec/core-agent.spec.in
 +++ b/rpm_spec/core-agent.spec.in
-@@ -1110,6 +1110,7 @@ rm -f %{name}-%{version}
- %{python3_sitelib}/qubesagent/test_qubes_iptables.py*
+@@ -1103,6 +1103,7 @@ rm -f %{name}-%{version}
+ %{python3_sitelib}/qubesagent/test_firewall.py*
  %{python3_sitelib}/qubesagent/test_rpc_scripts.py*
  %{python3_sitelib}/qubesagent/test_firewall_leaks.py*
 +%{python3_sitelib}/qubesagent/test_startapp.py*
- 
- %dir /usr/share/qubes/mime-override
- /usr/share/qubes/mime-override/globs
+ %{python3_sitelib}/qubesagent/vmexec.py*
+ %{python3_sitelib}/qubesagent/test_vmexec.py*
+ %{python3_sitelib}/qubesagent/xdg.py*
 -- 
 2.43.0
 
@@ -2002,17 +2002,17 @@
 +if __name__ == '__main__':
 +    unittest.main()
 diff --git a/rpm_spec/core-agent.spec.in b/rpm_spec/core-agent.spec.in
-index 7fd3631f..8130490f 100644
+index 783e6590..ea851d19 100644
 --- a/rpm_spec/core-agent.spec.in
 +++ b/rpm_spec/core-agent.spec.in
-@@ -1111,6 +1111,7 @@ rm -f %{name}-%{version}
+@@ -1104,6 +1104,7 @@ rm -f %{name}-%{version}
  %{python3_sitelib}/qubesagent/test_rpc_scripts.py*
  %{python3_sitelib}/qubesagent/test_firewall_leaks.py*
  %{python3_sitelib}/qubesagent/test_startapp.py*
 +%{python3_sitelib}/qubesagent/test_vif_route_qubes.py*
- 
- %dir /usr/share/qubes/mime-override
- /usr/share/qubes/mime-override/globs
+ %{python3_sitelib}/qubesagent/vmexec.py*
+ %{python3_sitelib}/qubesagent/test_vmexec.py*
+ %{python3_sitelib}/qubesagent/xdg.py*
 -- 
 2.43.0
```

#### 3.2 Exact Minimal Diff for `out/post-saturation/pass2-unified/qubes-core-agent-linux-r43.patch`

```diff
--- a/out/post-saturation/pass2-unified/qubes-core-agent-linux-r43.patch
+++ b/out/post-saturation/pass2-unified/qubes-core-agent-linux-r43.patch
@@ -1139,17 +1139,17 @@
 +if __name__ == '__main__':
 +    unittest.main()
 diff --git a/rpm_spec/core-agent.spec.in b/rpm_spec/core-agent.spec.in
-index 69d43896..f18af231 100644
+index 46eaf525..879ed525 100644
 --- a/rpm_spec/core-agent.spec.in
 +++ b/rpm_spec/core-agent.spec.in
-@@ -1082,6 +1082,7 @@ rm -f %{name}-%{version}
- %{python3_sitelib}/qubesagent/test_tools.py*
- %{python3_sitelib}/qubesagent/test_getimgrgba.py*
- %{python3_sitelib}/qubesagent/test_qubes_iptables.py*
+@@ -1075,6 +1075,7 @@ rm -f %{name}-%{version}
+ %{python3_sitelib}/qubesagent/__init__.py*
+ %{python3_sitelib}/qubesagent/firewall.py*
+ %{python3_sitelib}/qubesagent/test_firewall.py*
 +%{python3_sitelib}/qubesagent/test_rpc_scripts.py*
- 
- %dir /usr/share/qubes/mime-override
- /usr/share/qubes/mime-override/globs
+ %{python3_sitelib}/qubesagent/vmexec.py*
+ %{python3_sitelib}/qubesagent/test_vmexec.py*
+ %{python3_sitelib}/qubesagent/xdg.py*
 -- 
 2.43.0
 
@@ -1672,17 +1672,17 @@
 +if __name__ == '__main__':
 +    unittest.main()
 diff --git a/rpm_spec/core-agent.spec.in b/rpm_spec/core-agent.spec.in
-index f18af231..c7b7e184 100644
+index 879ed525..4de9c306 100644
 --- a/rpm_spec/core-agent.spec.in
 +++ b/rpm_spec/core-agent.spec.in
-@@ -1083,6 +1083,7 @@ rm -f %{name}-%{version}
- %{python3_sitelib}/qubesagent/test_getimgrgba.py*
- %{python3_sitelib}/qubesagent/test_qubes_iptables.py*
+@@ -1076,6 +1076,7 @@ rm -f %{name}-%{version}
+ %{python3_sitelib}/qubesagent/firewall.py*
+ %{python3_sitelib}/qubesagent/test_firewall.py*
  %{python3_sitelib}/qubesagent/test_rpc_scripts.py*
 +%{python3_sitelib}/qubesagent/test_firewall_leaks.py*
- 
- %dir /usr/share/qubes/mime-override
- /usr/share/qubes/mime-override/globs
+ %{python3_sitelib}/qubesagent/vmexec.py*
+ %{python3_sitelib}/qubesagent/test_vmexec.py*
+ %{python3_sitelib}/qubesagent/xdg.py*
 -- 
 2.43.0
 
@@ -1819,17 +1819,17 @@
 +if __name__ == '__main__':
 +    unittest.main()
 diff --git a/rpm_spec/core-agent.spec.in b/rpm_spec/core-agent.spec.in
-index c7b7e184..6feb328b 100644
+index 4de9c306..30f804b2 100644
 --- a/rpm_spec/core-agent.spec.in
 +++ b/rpm_spec/core-agent.spec.in
-@@ -1084,6 +1084,7 @@ rm -f %{name}-%{version}
- %{python3_sitelib}/qubesagent/test_qubes_iptables.py*
+@@ -1077,6 +1077,7 @@ rm -f %{name}-%{version}
+ %{python3_sitelib}/qubesagent/test_firewall.py*
  %{python3_sitelib}/qubesagent/test_rpc_scripts.py*
  %{python3_sitelib}/qubesagent/test_firewall_leaks.py*
 +%{python3_sitelib}/qubesagent/test_startapp.py*
- 
- %dir /usr/share/qubes/mime-override
- /usr/share/qubes/mime-override/globs
+ %{python3_sitelib}/qubesagent/vmexec.py*
+ %{python3_sitelib}/qubesagent/test_vmexec.py*
+ %{python3_sitelib}/qubesagent/xdg.py*
 -- 
 2.43.0
 
@@ -2002,17 +2002,17 @@
 +if __name__ == '__main__':
 +    unittest.main()
 diff --git a/rpm_spec/core-agent.spec.in b/rpm_spec/core-agent.spec.in
-index 6feb328b..21c3c558 100644
+index 30f804b2..d140dc45 100644
 --- a/rpm_spec/core-agent.spec.in
 +++ b/rpm_spec/core-agent.spec.in
-@@ -1085,6 +1085,7 @@ rm -f %{name}-%{version}
+@@ -1078,6 +1078,7 @@ rm -f %{name}-%{version}
  %{python3_sitelib}/qubesagent/test_rpc_scripts.py*
  %{python3_sitelib}/qubesagent/test_firewall_leaks.py*
  %{python3_sitelib}/qubesagent/test_startapp.py*
 +%{python3_sitelib}/qubesagent/test_vif_route_qubes.py*
- 
- %dir /usr/share/qubes/mime-override
- /usr/share/qubes/mime-override/globs
+ %{python3_sitelib}/qubesagent/vmexec.py*
+ %{python3_sitelib}/qubesagent/test_vmexec.py*
+ %{python3_sitelib}/qubesagent/xdg.py*
 -- 
 2.43.0
```

---

### 4. `qubes-core-qubesdb` `s6` Commit-Message Fix (`PASS` — 3/3 files)

- Confirmed in `qubes-core-qubesdb` source (`origin/main` = `origin/release4.3` `ec6e82998c` and `v4.3.3` `aeb3c8d848`): `QDB_MAX_DATA` (`3072`) is enforced in `daemon/db-cmds.c:96` via `static int verify_hdr(struct qdb_hdr *untrusted_hdr, int vchan)`; `sanitize_hdr()` does not exist anywhere in the repository.
- Diffing all 3 `out/` patches against `/srv/qubes-lab/tracker/patches/verified/saturation/s6-ipc-unpacker-usb-auth/` confirms only `From <commit>` header hashes and the 1-word substitution `sanitize_hdr()` -> `verify_hdr()` changed.
- `git patch-id --stable` is **100% identical** between published and `out/` for all 3 files:
  - `qubes-core-qubesdb-main.patch` & `qubes-core-qubesdb-r43-v434.patch` (byte-identical SHA-256 `e695a6acb9ed...`): commit 1/2 `ee7f88eebf843343c850a2be1f3e73cf61318ded`, commit 2/2 `8e8ce03235b56bcbac4e901c8142d076ec13ed5b` (tree `4816265eeed7`; `965390ac32aa` with `pass2`).
  - `qubes-core-qubesdb-r43.patch` (`b04ff4dd54e9...`, `v4.3.3` baseline on top of `11322-...-r43.patch`): commit 1/1 `231c4dc3d7d548f090d9a97e500345f8eada7c72` (tree `52ed0a8b6575`; `08290d8c4be0` with `pass2`).

---

### 5. `rebase-and-lint-matrix.md` (324-Patch / 350-Row Audit) & `SUMMARY.md` (`NEEDS-CHANGE` on `11319-r43` standalone claim)

- **Completeness & checksums:** `sha256sum -c` passes for both `lane-v2-rebase-stack-lint/SHA256SUMS.txt` and `out/SHA256SUMS.txt`. Programmatic cross-check confirmed all `324` `.patch` files in `/srv/qubes-lab/tracker/patches/verified/` match the `324` distinct files (`350` rows) in `rebase-and-lint-matrix.md` §3, row totals match §1 (`191 + 119 + 16 + 6 + 5 + 4 + 3 + 3 + 2 + 1 = 350`), and all `20` distinct `out/` files are mapped.
- **3 `--whitespace=nowarn` inner-patch files verified:**
  - `frontiers/qubes-fwupd-main.patch` (`78180e9dd0`): fails `--whitespace=error`, applies cleanly with `--whitespace=nowarn` (`bc134e605e`); `105` whitespace-flagged lines, `0` outside added `.patch` files.
  - `saturation/s5-admin-salt-ansible-aem/qubes-fwupd-s5b-main.patch` (stacked on `bc134e605e`): fails `--whitespace=error`, applies cleanly with `--whitespace=nowarn` (`ee08bf87d1`); `6` whitespace-flagged lines, `0` outside added `.patch` files.
  - `saturation/s1-xen-boot/qubes-grub2-r43-1120-1121-txt-acm-processor-list.patch` (`00e34f1323`): fails `--whitespace=error`, applies cleanly with `--whitespace=nowarn` (`15c5616df8`); `7` whitespace-flagged lines, `0` outside added `.patch` files, matching `grub2.spec.in:366` (`git am --whitespace=nowarn %%{patches} </dev/null`).
- **Moved & special repositories spot-checked:**
  - `qubes-gui-agent-windows` (`e32cf3a072`, `origin/HEAD == origin/release4.3`): `git am --whitespace=error --keep-cr` PASS.
  - `qubes-desktop-linux-manager` (`d5aefb9de9`, +17 upstream commits): `git am --whitespace=error` PASS.
  - `qubes-desktop-linux-i3-settings-qubes` (`7eb0a20abf`): upstream `efc9f80` only touches `i3.config` / `i3.config.keycodes` (`#11336`), distinct from our `s4` patch (`qubes-i3-sensible-terminal`, `qubes-i3status.py`), which applies cleanly with `git am --whitespace=error` on both `main` and `release4.3`.
  - `qubes-ansible`, `qubes-mgmt-salt`, `qubes-core-admin-addon-kicksecure`: verified `git rev-list --count origin/HEAD..origin/release4.3 == 0` on all three (`release4.3` is a strict ancestor of `main`, behind by `28`, `6`, and `1` commits respectively).
  - External & R4.3 pins verified: `qubes-vmm-xen` `release4.3` `9a0e6ec386` (`4.19.6-7`), `qubes-vmm-xen-stubdom-linux` `release4.3` `QEMU_VERSION := 9.0.2` and `01-qubes-gui-agent-xen-hvm-stubdom-r43.patch` on pin `397b35c35d`, `qubes-linux-kernel` `stable-6.18` `4d5ced87b9` (`6.18.66`).

#### 5.1 Exact Minimal Diffs for `SUMMARY.md` and `rebase-and-lint-matrix.md`

*(Note: once §3.1 and §3.2 are applied to `out/post-saturation/pass2-unified/qubes-core-agent-linux-{main,r43}.patch`, `rebase-and-lint-matrix.md` Rows 142 & 143 `"alone on the branch head"` become accurate without changing those rows; and remember to update `SHA256SUMS.txt` / `out/SHA256SUMS.txt` after updating the 3 `NEEDS-CHANGE` patch files. Also update `tracker/patches/verified/core-python/README.md` line 3 when publishing so `11319-r43` is no longer described as standalone.)*

```diff
--- a/SUMMARY.md
+++ b/SUMMARY.md
@@ -142,6 +142,6 @@
 - Both full stacks apply.
 - On main, pass2 also applies before P6, and the final tree is the same.
-- Each of the 5 r43 files up to s5b (`11317a` to `11319`, s5b) also applies **alone** on bare release4.3.
-- **26 of 26 replays pass.**
+- 4 of the 5 r43 files up to s5b (`11317a`, `11317c`, `11318`, s5b) also apply **alone** on bare release4.3; the lint-cleaned `11319-r43` stacks on `11318-r43` (`Firewall.cancel_expire_timer()`), matching `main`.
+- **25 of 25 valid replays pass** (`P6-r43` and `pass2-r43` also commute in either order to `f1d31c5f0c6d`).
 - The published pass2-r43 file also still applies on the `out/` release4.3 stack (`logs/51-extra-replay.log`).
 
```

```diff
--- a/rebase-and-lint-matrix.md
+++ b/rebase-and-lint-matrix.md
@@ -120,5 +120,5 @@
 | 10 | `core-python/11318-qubes-core-admin-dispvm-firewall-r43.patch` | `qubes-core-admin` release4.3 | `16d5a73334` | APPLIES | **applies; replaced** | alone on the branch head | `core-python/11318-qubes-core-admin-dispvm-firewall-r43.patch` |
 | 11 | `core-python/11319-qubes-core-admin-firewall-expire-reload-main.patch` | `qubes-core-admin` HEAD | `cbc49fc803` | APPLIES-ON-STACK | **applies** | on the files of the same repo/branch before it (documented stack) |  |
-| 12 | `core-python/11319-qubes-core-admin-firewall-expire-reload-r43.patch` | `qubes-core-admin` release4.3 | `16d5a73334` | APPLIES | **applies; replaced** | alone on the branch head | `core-python/11319-qubes-core-admin-firewall-expire-reload-r43.patch` |
+| 12 | `core-python/11319-qubes-core-admin-firewall-expire-reload-r43.patch` | `qubes-core-admin` release4.3 | `16d5a73334` | APPLIES | **applies; replaced** | published file applied alone; replacement stacks on `11318-r43` (`Firewall.cancel_expire_timer()`), matching `main` | `core-python/11319-qubes-core-admin-firewall-expire-reload-r43.patch` |
 | 13 | `core-python/11320-qubes-core-agent-linux-nft-uplink-forward-main.patch` | `qubes-core-agent-linux` HEAD | `573c5c0571` | APPLIES | **applies** | alone on the branch head |  |
 | 14 | `core-python/11320-qubes-core-agent-linux-nft-uplink-forward-r43.patch` | `qubes-core-agent-linux` release4.3 | `e1cf5585c0` | APPLIES | **applies** | alone on the branch head |  |
```

---

## Round-2 Addendum (v2-final, 2026-12-09)

- **Reviewer:** `gemini/gemini-4-carbon`
- **Target verified (read-only):** `/srv/qubes-lab/runs/expansion-20261209/v2-final/` (`SHA256SUMS.txt` + all 20 `.patch` files: 18 replacements + 2 new `*-r43-v438.patch` files)
- **Round-2 Verdict:** **`20/20 PASS`**

### Round-2 Verification Checks

1. **Manifest & hash integrity:** `(cd /srv/qubes-lab/runs/expansion-20261209/v2-final && sha256sum -c SHA256SUMS.txt)` passed `20/20 OK`. All 15 unchanged Round-1 `PASS` files retain identical SHA-256 digests.
2. **`core-python/11319-qubes-core-admin-firewall-expire-reload-r43.patch` (`f5a4146b2d703d73799ee9f2db79d908e1d04805810c792509ee899435391eab`) — `PASS`:**
   - `+`/`-` lines are byte-for-byte unchanged from Round 1; `-U10` context now anchors `qubes/firewall.py` to `v2-final`'s `11318-r43`.
   - Standalone `git am --whitespace=error` on bare `release4.3` (`16d5a73334`) is cleanly refused (`error: patch failed: qubes/firewall.py:622`), and `git am --whitespace=error` on top of the old uncleaned `11318-r43` is also cleanly refused, eliminating the silent `AttributeError` standalone hazard.
   - `git am --whitespace=error` succeeds on `v2-final` `11318-r43 -> 11319-r43` (`tree ec367d694577`) and across the full 7-patch `release4.3` stack in both `p6 -> pass2` and `pass2 -> p6` orders, producing the exact tree `f1d31c5f0c6d`.
3. **`post-saturation/pass2-unified/qubes-core-agent-linux-main.patch` (`144cddd836f1c92305826bb0649bcef7c4beb40defc3906764e1728f4795eebf`) & `-r43.patch` (`a9ac4b3a40aba7f83211cea42b54bb557f386e4b4f2ddb42d409df854f500a47`) — `PASS`:**
   - Diff against Round 1 touches only the 4 `rpm_spec/core-agent.spec.in` hunks, re-anchoring `test_rpc_scripts.py*`, `test_firewall_leaks.py*`, `test_startapp.py*`, and `test_vif_route_qubes.py*` after `test_firewall.py*` (`lines 1101–1104` on `main`, `lines 1075–1078` on `release4.3`).
   - Both files pass `git am --whitespace=error` standalone on bare `origin/main` (`573c5c0571` -> `tree 8f6127f0d20d`) / bare `origin/release4.3` (`e1cf5585c0` -> `tree e1ef0139998c`), in full stack (`11320 -> 11321 -> h12-04 -> s6 -> p6 -> pass2`), and commuted (`11320 -> 11321 -> h12-04 -> s6 -> pass2 -> p6`), yielding identical final trees `4676053e5940` (`main`) and `c32ab496e695` (`release4.3`).
4. **`{saturation/s6-ipc-unpacker-usb-auth,post-saturation/p5-ipc-userspace}/qubes-app-linux-usb-proxy-r43-v438.patch` (`6803195947dbeec04b7274d2c51f93570c0390ff690147cdd4330778d3f3795a`) — `PASS`:**
   - Byte-identical to the verified `v4.3.8` `-main.patch` (`git am --whitespace=error` on `origin/release4.3` `ae8b6034f7` -> `tree ca855d278450`), while leaving the legacy `v4.3.6`/`v4.3.7` `qubes-app-linux-usb-proxy-r43.patch` files in `/srv/qubes-lab/tracker/` untouched.

### Final `v2-final/` Per-File Sign-Off (`20/20 PASS`)

| # | `v2-final/` Path | SHA-256 | Verdict |
|---:|---|---|---|
| 1 | `core-python/11317a-qubes-core-admin-tag-created-vm-with-r43.patch` | `8029278ea539c353775c1fb1e6a16a27d3438a68061f789dae7af0701f3eede2` | **PASS** |
| 2 | `core-python/11317c-qubes-core-admin-duplicate-ip-firewall-r43.patch` | `fc9c9fa3f5641868398f190f5b67dc6378207ea3fda231769d764f5e74da22c1` | **PASS** |
| 3 | `core-python/11318-qubes-core-admin-dispvm-firewall-r43.patch` | `b146805309c1ebc64839d39d11745b3444cc058395a871e43ca50b21865eef0f` | **PASS** |
| 4 | `core-python/11319-qubes-core-admin-firewall-expire-reload-r43.patch` | `f5a4146b2d703d73799ee9f2db79d908e1d04805810c792509ee899435391eab` | **PASS** |
| 5 | `post-saturation/p5-ipc-userspace/qubes-app-linux-usb-proxy-main.patch` | `6803195947dbeec04b7274d2c51f93570c0390ff690147cdd4330778d3f3795a` | **PASS** |
| 6 | `post-saturation/p5-ipc-userspace/qubes-app-linux-usb-proxy-r43-v438.patch` | `6803195947dbeec04b7274d2c51f93570c0390ff690147cdd4330778d3f3795a` | **PASS** |
| 7 | `post-saturation/p6-qubesd-net-whonix/qubes-core-admin-r43.patch` | `faf888a3ea34d3d049d34eee58ce72a06d27e8dfaec3eef96ec94aa31dbe7cff` | **PASS** |
| 8 | `post-saturation/p6-qubesd-net-whonix/qubes-core-agent-linux-main.patch` | `a376318fcda5b3ae09304753d3b1a0b90769a391c6e5be34077fb012174310a4` | **PASS** |
| 9 | `post-saturation/p6-qubesd-net-whonix/qubes-core-agent-linux-r43.patch` | `f512878de0aa23ae9e7fe2c2d0f08118371fe924e3854e85a461c0fa6002596b` | **PASS** |
| 10 | `post-saturation/pass2-unified/qubes-core-admin-main.patch` | `1bf9f610215eb730705aa5bd0f4114a961735bd82fd46a643cf4c0043b67147f` | **PASS** |
| 11 | `post-saturation/pass2-unified/qubes-core-admin-r43.patch` | `6c489873ae43cf545717f79145d7a9cab1bd66e1c7042af66beb36ab849cfed1` | **PASS** |
| 12 | `post-saturation/pass2-unified/qubes-core-agent-linux-main.patch` | `144cddd836f1c92305826bb0649bcef7c4beb40defc3906764e1728f4795eebf` | **PASS** |
| 13 | `post-saturation/pass2-unified/qubes-core-agent-linux-r43.patch` | `a9ac4b3a40aba7f83211cea42b54bb557f386e4b4f2ddb42d409df854f500a47` | **PASS** |
| 14 | `post-saturation/pass2-unified/qubes-mgmt-salt-dom0-update.patch` | `ec7f49dbcc7611a8d80918c7008b97550335e5748b8226c524a3b051095c32d4` | **PASS** |
| 15 | `saturation/s5-admin-salt-ansible-aem/qubes-core-admin-s5b-r43.patch` | `0fdd0aa06c53e5ec878c590fca0b604bccfa3f28ec5eea033314b479612d499a` | **PASS** |
| 16 | `saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-usb-proxy-main.patch` | `6803195947dbeec04b7274d2c51f93570c0390ff690147cdd4330778d3f3795a` | **PASS** |
| 17 | `saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-usb-proxy-r43-v438.patch` | `6803195947dbeec04b7274d2c51f93570c0390ff690147cdd4330778d3f3795a` | **PASS** |
| 18 | `saturation/s6-ipc-unpacker-usb-auth/qubes-core-qubesdb-main.patch` | `e695a6acb9edc36573994a31902e1becfd8d7b465685e037f32bd2295f34f6e5` | **PASS** |
| 19 | `saturation/s6-ipc-unpacker-usb-auth/qubes-core-qubesdb-r43-v434.patch` | `e695a6acb9edc36573994a31902e1becfd8d7b465685e037f32bd2295f34f6e5` | **PASS** |
| 20 | `saturation/s6-ipc-unpacker-usb-auth/qubes-core-qubesdb-r43.patch` | `b04ff4dd54e9cb5128af35eec340215fcace332df0596cf35f417b42a6d626be` | **PASS** |
