`PolicyAdmin` restricts direct target filenames in `policy.Replace` and `policy.include.Replace` to `policy_path` and `policy_path/include`, but `ValidateParser` resolves `!include`, `!include-service`, and `!include-dir` directives inside newly submitted overrides without checking that the resolved target stays inside `policy_path`. Under a custom policy delegating `policy.include.Replace +<name>` to a qube, validation can open files outside `/etc/qubes/policy.d` readable by the `dom0` desktop user (`user`, group `qubes`) and return tokens from those files in `PolicySyntaxError` messages, or accept `!include-dir .` recursion.

No default or common Qubes OS configuration (including `sys-gui`, `sys-gui-gpu`, and `sys-gui-vnc`) delegates `policy.Replace` or `policy.include.Replace` to a qube, and `include/admin-policy-rwx` already documents that policy write access grants full system control. This is a defense-in-depth hardening fix with no demonstrated security impact.

Validate resolved include targets in `ValidateParser.resolve_filepath()` and `ValidateParser.resolve_dirpath()` only when `filepath in self.overrides`, requiring `base_path in path.parents`. This blocks external paths, symlinks escaping `policy_path`, and `!include-dir .` in submitted overrides while allowing drop-in subdirectories such as `custom.d`. Pre-existing on-disk policy files are left untouched so local `dom0` administrators who use external `!include`, `!include-dir`, or symlinked `.policy` files can still save unrelated rules through `qubes-global-config` and `qubes-policy-editor-gui`.

Tested on Qubes OS 4.3.2 (`qubes-core-qrexec-4.3.15-1.fc41.x86_64` and `qubes-desktop-linux-manager-4.3.26-1.fc41.noarch`, nested lab, KSM on at L0):

| Scenario | Stock (`4.3.15-1`) | Patched |
|---|---|---|
| Custom-delegated `policy.include.Replace` with `!include /home/user/u17_dom0_secret.txt`, `qubes.xml`, `/etc/fstab` | Opened all three; leaked `DOM0_USER_SECRET_8822` and `ext4` on stderr | Rejected all three before open (`only paths inside /etc/qubes/policy.d are allowed`, `EXIT=1`) |
| `!include-dir /tmp/e2e-u17-outside`, `!include-dir .`, symlink inside `include/` pointing outside | Accepted `!include-dir /tmp/e2e-u17-outside` (`EXIT=0`, wrote file) | Rejected all three (`EXIT=1`, `CONFIRMED_NOT_CREATED`) |
| Valid `!include include/e2e-u17-demo2` | Accepted | `EXIT=0`, `qubes-policy-lint` `LINT_RC=0` |
| Local `dom0` `PolicyManager.save_rules`, `PolicyClientWrapper.policy_replace` (unrelated file and `!include-dir custom.d`), `policy.GetFiles` with pre-existing external `!include`, `!include-dir`, and symlinked `.policy` | `ALL_OK` (4/4) | `ALL_OK` (4/4), while delegated out-of-bounds overrides stay rejected |

Unit tests in a Fedora 41 container pass (`219 passed`, `12/12` in `qrexec/tests/policy/admin.py`; `test_api_replace_rejects_out_of_bounds_includes` fails on `main` `af105736` and passes with this change, while `test_api_replace_preserves_existing_external_includes` passes on both). `black -l 80 --check` is clean and `pylint --rcfile=.pylintrc` scores `10.00/10`.

Untested scope: `parser.py` was patched in place on `qubes-core-qrexec-4.3.15-1.fc41.x86_64` (sha256 recorded before and after, restored cleanly with `rpm -V` exit `0`) rather than rebuilding the full x86_64 RPM. Local `dom0` policy-tool regressions exercised `PolicyManager.save_rules()` and `PolicyClientWrapper.policy_replace()` directly as `dom0` `user` over `PolicyClient` -> `qubes-policy-admin` rather than driving GTK windows over X11. By design, editing an existing file that itself contains an external `!include` through the Policy Admin API places that file in `self.overrides` and rejects the external include; editing unrelated policy files continues to work.

Raw proof files: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/41a231e59c671c1d23ae08b9bae6ea69cb06e7b2/proofs/QubesOS__qubes-core-qrexec__validateparser-include-bounds/README.md

<details>
<summary>Before: stock qubes-core-qrexec-4.3.15-1.fc41</summary>

```text
# host=dom0 boot_id=501e4570-4dcf-4fbd-89b4-dc52cd64d32c date=2026-12-13T02:47:36Z
# uname=6.18.64-1.qubes.fc41.x86_64 xen=4.19.6 ksm_L0=on
qubes-core-qrexec-4.3.15-1.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
qubes-desktop-linux-manager-4.3.26-1.fc41.noarch
# sha256 parser.py: 15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
-rw------- 1 user user 38 Dec 13 02:47 /home/user/u17_dom0_secret.txt
--- Test 2a: policy.include.Replace+e2e-u17-demo with !include /home/user/u17_dom0_secret.txt (0600 user:user) ---
Policy change validation failed: /home/user/u17_dom0_secret.txt:1: invalid action: DOM0_USER_SECRET_8822
EXIT=1
--- Test 2b: policy.include.Replace+e2e-u17-demo with !include /var/lib/qubes/qubes.xml (0660 root:qubes) ---
Policy change validation failed: /var/lib/qubes/qubes.xml:1: wrong number of fields
EXIT=1
--- Test 2c: policy.include.Replace+e2e-u17-demo with !include /etc/fstab ---
Policy change validation failed: /etc/fstab:12: invalid action: ext4
EXIT=1
--- Test 2d: policy.Replace+30-e2e-u17-dir with !include-dir /tmp/e2e-u17-outside ---
EXIT=0
-rw-rw-r-- 1 user user 34 Dec 13 02:47 /etc/qubes/policy.d/30-e2e-u17-dir.policy
!include-dir /tmp/e2e-u17-outside
```

</details>

<details>
<summary>After: patched parser.py on qubes-core-qrexec-4.3.15-1.fc41</summary>

```text
# host=dom0 boot_id=501e4570-4dcf-4fbd-89b4-dc52cd64d32c date=2026-12-13T02:47:42Z
# uname=6.18.64-1.qubes.fc41.x86_64 xen=4.19.6 ksm_L0=on
qubes-core-qrexec-4.3.15-1.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
qubes-desktop-linux-manager-4.3.26-1.fc41.noarch
# stock sha256:   15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e  /root/exp-u17-rev/backups/parser.py.stock
# patched sha256: dab1c63dc4cb5400c6e8b39455dfc98cb35a5e0b5bb84a27510eecb11411e371  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
--- /root/exp-u17-rev/backups/parser.py.stock	2026-09-19 00:00:00.000000000 +0000
+++ /usr/lib/python3.13/site-packages/qrexec/policy/parser.py	2026-12-13 02:47:42.040143131 +0000
@@ -2157,10 +2157,35 @@
             if path.parent == dirpath and content is not None:
                 self.load_policy_file(io.StringIO(content), path)
 
+    def _validate_included_path(
+        self,
+        path: pathlib.Path,
+        included_path: pathlib.PurePosixPath,
+        *,
+        filepath,
+        lineno,
+    ) -> None:
+        if filepath not in self.overrides:
+            return
+        assert self.policy_path is not None
+        base_path = pathlib.Path(self.policy_path).resolve()
+        if base_path not in path.parents:
+            raise exc.PolicySyntaxError(
+                filepath,
+                lineno,
+                "invalid path {}, only paths inside {policypath} "
+                "are allowed".format(
+                    included_path, policypath=self.policy_path
+                ),
+            )
+
     def resolve_filepath(
         self, included_path: pathlib.PurePosixPath, *, filepath, lineno
     ) -> Tuple[TextIO, pathlib.PurePath]:
         path = self.resolve_path(included_path)
+        self._validate_included_path(
+            path, included_path, filepath=filepath, lineno=lineno
+        )
         if path in self.overrides:
             if self.overrides[path] is None:
                 raise exc.PolicySyntaxError(
@@ -2173,6 +2198,17 @@
             included_path, filepath=filepath, lineno=lineno
         )
 
+    def resolve_dirpath(
+        self, included_path: pathlib.PurePosixPath, *, filepath, lineno
+    ) -> pathlib.Path:
+        path = self.resolve_path(included_path)
+        self._validate_included_path(
+            path, included_path, filepath=filepath, lineno=lineno
+        )
+        return super().resolve_dirpath(
+            included_path, filepath=filepath, lineno=lineno
+        )
+
     def handle_rule(self, rule, *, filepath, lineno):
         pass
 
--- Test 2a AFTER: !include /home/user/u17_dom0_secret.txt ---
Policy change validation failed: /etc/qubes/policy.d/include/e2e-u17-demo:1: invalid path /home/user/u17_dom0_secret.txt, only paths inside /etc/qubes/policy.d are allowed
EXIT=1
--- Test 2b AFTER: !include /var/lib/qubes/qubes.xml ---
Policy change validation failed: /etc/qubes/policy.d/include/e2e-u17-demo:1: invalid path /var/lib/qubes/qubes.xml, only paths inside /etc/qubes/policy.d are allowed
EXIT=1
--- Test 2c AFTER: !include /etc/fstab ---
Policy change validation failed: /etc/qubes/policy.d/include/e2e-u17-demo:1: invalid path /etc/fstab, only paths inside /etc/qubes/policy.d are allowed
EXIT=1
--- Test 2d AFTER: !include-dir /tmp/e2e-u17-outside ---
Policy change validation failed: /etc/qubes/policy.d/30-e2e-u17-dir.policy:1: invalid path /tmp/e2e-u17-outside, only paths inside /etc/qubes/policy.d are allowed
EXIT=1
ls: cannot access '/etc/qubes/policy.d/30-e2e-u17-dir.policy': No such file or directory
CONFIRMED_NOT_CREATED
--- Test 2e AFTER: !include-dir . (policy directory including itself) ---
Policy change validation failed: /etc/qubes/policy.d/30-e2e-u17-dir.policy:1: invalid path ., only paths inside /etc/qubes/policy.d are allowed
EXIT=1
ls: cannot access '/etc/qubes/policy.d/30-e2e-u17-dir.policy': No such file or directory
CONFIRMED_NOT_CREATED
--- Test 2f AFTER: symlink inside include/ pointing at /home/user/u17_dom0_secret.txt ---
Policy change validation failed: /etc/qubes/policy.d/include/e2e-u17-demo:1: invalid path include/e2e-u17-symlink, only paths inside /etc/qubes/policy.d are allowed
EXIT=1
--- Test 2g AFTER (normal use): !include include/e2e-u17-demo2 ---
EXIT=0
include/e2e-u17-demo now contains: !include include/e2e-u17-demo2
LINT_RC=0
```

</details>

<details>
<summary>Regression (live Qubes OS 4.3.2): local dom0 qubes-global-config and policy editor with pre-existing external includes and symlinks</summary>

```text
# host=dom0 boot_id=501e4570-4dcf-4fbd-89b4-dc52cd64d32c date=2026-12-13T02:47:47Z
# uname=6.18.64-1.qubes.fc41.x86_64 xen=4.19.6 ksm_L0=on
qubes-core-qrexec-4.3.15-1.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
qubes-desktop-linux-manager-4.3.26-1.fc41.noarch
# Pre-existing local dom0 policy written by an administrator (not through the Policy Admin API):
#   25-e2e-local-includes.policy -> !include /tmp/e2e-u17-ext.policy;!include-dir /tmp/e2e-u17-ext;!include-dir custom.d;
#   26-e2e-local-symlink.policy -> /tmp/e2e-u17-ext.policy
=== parser.py variant: stock (15d9cecb50490011...) ===
/etc/qubes/policy.d/25-e2e-local-includes.policy:1: error: invalid path /tmp/e2e-u17-ext.policy, only paths inside the directories /etc/qubes/policy.d and /etc/qubes/policy.d/include are considered
[stock] qubes-policy-lint rc=1
[stock] qubes-global-config PolicyManager.save_rules(50-config-e2e-test): OK ['qubes.E2eGlobalCfg\t*\t@anyvm\t@anyvm\tdeny']
[stock] policy editor saves unrelated 30-e2e-editor-test: OK 'qubes.E2eEditor * @anyvm @anyvm deny\n'
[stock] policy editor saves new 30-e2e-custom-dir with !include-dir custom.d: OK '!include-dir custom.d\n'
[stock] policy.GetFiles still lists rules from external and custom.d files: OK (['/tmp/e2e-u17-ext.policy', '26-e2e-local-symlink'], ['10-custom'])
[stock] RESULT: ALL_OK
=== parser.py variant: old-aa6f9c8 (2570e4bfa88ee201...) ===
/etc/qubes/policy.d/25-e2e-local-includes.policy:1: error: invalid path /tmp/e2e-u17-ext.policy, only paths inside the directories /etc/qubes/policy.d and /etc/qubes/policy.d/include are considered
[old-aa6f9c8] qubes-policy-lint rc=1
[old-aa6f9c8] qubes-global-config PolicyManager.save_rules(50-config-e2e-test): FAILED (exit 1)
[old-aa6f9c8] policy editor saves unrelated 30-e2e-editor-test: FAILED (exit 1)
[old-aa6f9c8] policy editor saves new 30-e2e-custom-dir with !include-dir custom.d: FAILED (exit 1)
[old-aa6f9c8] policy.GetFiles still lists rules from external and custom.d files: OK (['/tmp/e2e-u17-ext.policy', '26-e2e-local-symlink'], ['10-custom'])
[old-aa6f9c8] RESULT: 3_FAILED
=== parser.py variant: revised-2148ad7 (dab1c63dc4cb5400...) ===
/etc/qubes/policy.d/25-e2e-local-includes.policy:1: error: invalid path /tmp/e2e-u17-ext.policy, only paths inside the directories /etc/qubes/policy.d and /etc/qubes/policy.d/include are considered
[revised-2148ad7] qubes-policy-lint rc=1
[revised-2148ad7] qubes-global-config PolicyManager.save_rules(50-config-e2e-test): OK ['qubes.E2eGlobalCfg\t*\t@anyvm\t@anyvm\tdeny']
[revised-2148ad7] policy editor saves unrelated 30-e2e-editor-test: OK 'qubes.E2eEditor * @anyvm @anyvm deny\n'
[revised-2148ad7] policy editor saves new 30-e2e-custom-dir with !include-dir custom.d: OK '!include-dir custom.d\n'
[revised-2148ad7] policy.GetFiles still lists rules from external and custom.d files: OK (['/tmp/e2e-u17-ext.policy', '26-e2e-local-symlink'], ['10-custom'])
[revised-2148ad7] RESULT: ALL_OK
=== Revised patch: qube with delegated policy.include.Replace / policy.Replace is still refused while the local includes exist ===
Policy change validation failed: /etc/qubes/policy.d/include/e2e-u17-demo:1: invalid path /home/user/u17_dom0_secret.txt, only paths inside /etc/qubes/policy.d are allowed
EXIT=1
Policy change validation failed: /etc/qubes/policy.d/30-e2e-u17-dir.policy:1: invalid path /tmp/e2e-u17-ext, only paths inside /etc/qubes/policy.d are allowed
EXIT=1
ls: cannot access '/etc/qubes/policy.d/30-e2e-u17-dir.policy': No such file or directory
CONFIRMED_NOT_CREATED
=== Stock parser.py restored ===
15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
RPM_V_RC=0
```

</details>

<details>
<summary>Unit tests and lint (Fedora 41 container: 219 passed, pre-fix fail on main, black, pylint 10.00/10)</summary>

```text
=== black -l 80 --check qrexec/policy/parser.py qrexec/tests/policy/admin.py ===
All done! ✨ 🍰 ✨
2 files would be left unchanged.

=== SKIP_SOCKET_TESTS=1 pytest -q -o 'python_files=*.py' qrexec/tests/policy/ qrexec/tests/tools/ qrexec/tests/server.py ===
........................................................................ [ 32%]
........................................................................ [ 65%]
........................................................................ [ 98%]
...                                                                      [100%]
219 passed, 4 warnings in 14.20s

--- pytest -v qrexec/tests/policy/admin.py ---
============================= test session starts ==============================
platform linux -- Python 3.13.9, pytest-8.3.4, pluggy-1.5.0 -- /usr/bin/python3
cachedir: .pytest_cache
rootdir: /src
plugins: asyncio-0.24.0
asyncio: mode=Mode.STRICT, default_loop_scope=None
collecting ... collected 12 items

qrexec/tests/policy/admin.py::test_api_basic PASSED                      [  8%]
qrexec/tests/policy/admin.py::test_api_list PASSED                       [ 16%]
qrexec/tests/policy/admin.py::test_api_get PASSED                        [ 25%]
qrexec/tests/policy/admin.py::test_api_replace PASSED                    [ 33%]
qrexec/tests/policy/admin.py::test_api_replace_check_token PASSED        [ 41%]
qrexec/tests/policy/admin.py::test_api_replace_validate PASSED           [ 50%]
qrexec/tests/policy/admin.py::test_api_remove PASSED                     [ 58%]
qrexec/tests/policy/admin.py::test_api_remove_check_token PASSED         [ 66%]
qrexec/tests/policy/admin.py::test_api_remove_validate PASSED            [ 75%]
qrexec/tests/policy/admin.py::test_api_get_files PASSED                  [ 83%]
qrexec/tests/policy/admin.py::test_api_replace_rejects_out_of_bounds_includes PASSED [ 91%]
qrexec/tests/policy/admin.py::test_api_replace_preserves_existing_external_includes PASSED [100%]

============================== 12 passed in 0.13s ==============================

--- pre-fix fail on parent af105736 ---
/usr/lib/python3.13/site-packages/pytest_asyncio/plugin.py:208: PytestDeprecationWarning: The configuration option "asyncio_default_fixture_loop_scope" is unset.
The event loop scope for asynchronous fixtures will default to the fixture caching scope. Future versions of pytest-asyncio will default the loop scope for asynchronous fixtures to function scope. Set the default fixture loop scope explicitly in order to avoid unexpected behavior in the future. Valid fixture loop scopes are: "function", "class", "module", "package", "session"

  warnings.warn(PytestDeprecationWarning(_DEFAULT_FIXTURE_LOOP_SCOPE_UNSET))
============================= test session starts ==============================
platform linux -- Python 3.13.9, pytest-8.3.4, pluggy-1.5.0 -- /usr/bin/python3
cachedir: .pytest_cache
rootdir: /tmp/base
plugins: asyncio-0.24.0
asyncio: mode=Mode.STRICT, default_loop_scope=None
collecting ... collected 12 items / 10 deselected / 2 selected

qrexec/tests/policy/admin.py::test_api_replace_rejects_out_of_bounds_includes FAILED [ 50%]
qrexec/tests/policy/admin.py::test_api_replace_preserves_existing_external_includes PASSED [100%]

=================================== FAILURES ===================================
_______________ test_api_replace_rejects_out_of_bounds_includes ________________

policy_dir = PosixPath('/tmp/tmpxk3jq2a3')
api = <qrexec.policy.admin.PolicyAdmin object at 0x7325c35c4050>

    def test_api_replace_rejects_out_of_bounds_includes(policy_dir, api):
        outside_file = policy_dir.parent / "dom0_secret.txt"
        outside_file.write_text("TOKEN_1 TOKEN_2 SECRET_TOKEN_3\n")
        outside_dir = policy_dir.parent / "outside.d"
        outside_dir.mkdir()
        (outside_dir / "10-ext.policy").write_text("rpc.Name * * * deny\n")
    
        with pytest.raises(PolicyAdminSyntaxException) as exc_info:
            api.handle_request(
                "policy.Replace",
                "30-test",
                f"new\n!include-service rpc.Name * {outside_file}\n".encode(),
            )
>       assert "SECRET_TOKEN_3" not in str(exc_info.value)
E       AssertionError: assert 'SECRET_TOKEN_3' not in 'Policy chan...CRET_TOKEN_3'
E         
E         'SECRET_TOKEN_3' is contained here:
E           Policy change validation failed: /tmp/dom0_secret.txt:1: invalid action: SECRET_TOKEN_3
E         ?                                                                          ++++++++++++++

qrexec/tests/policy/admin.py:296: AssertionError
=========================== short test summary info ============================
FAILED qrexec/tests/policy/admin.py::test_api_replace_rejects_out_of_bounds_includes
================== 1 failed, 1 passed, 10 deselected in 0.08s ==================
PRE_FIX_EXPECTED_FAIL_RC=1

--- pylint summary ---
Your code has been rated at 10.00/10
```

</details>

Written with AI assistance.
