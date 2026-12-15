`PolicyAdmin` restricts direct policy filenames in `policy.Replace` and `policy.include.Replace` to `/etc/qubes/policy.d` and `/etc/qubes/policy.d/include`, matching `ToposortMixIn.save_included_path()`. However, `ValidateParser` resolves `!include`, `!include-service`, and `!include-dir` directives without checking that the resolved target stays inside those two directories.

Because `qubes-policy-admin` runs in `dom0` as the desktop user (`user`, group `qubes`), a qube delegated even single-file `policy.include.Replace +<name>` can submit `!include` pointing to `/home/user/*`, `/var/lib/qubes/qubes.xml`, or `/etc/fstab` and read tokens back via `PolicyAdminSyntaxException` on stderr, or write `!include-dir` pointing outside `/etc/qubes/policy.d`.

Check resolved paths in `ValidateParser.resolve_filepath()` and `ValidateParser.resolve_dirpath()` so files must reside in `policy_path` or `policy_path/include` and `!include-dir` targets must resolve to `policy_path/include` (which also blocks `!include-dir .` recursion). `FilePolicy` is unchanged for local `dom0` policy files.

Observed on Qubes OS 4.3.2 (`qubes-core-qrexec-4.3.15-1.fc41.x86_64`, nested lab, KSM on at L0) from an AppVM granted only `policy.include.Replace +e2e-u17-demo` and `policy.Replace +30-e2e-u17-dir`:

```text
# Before (stock parser.py):
!include /home/user/u17_dom0_secret.txt ->
  Policy change validation failed: /home/user/u17_dom0_secret.txt:1: invalid action: DOM0_USER_SECRET_8822 (EXIT=1)
!include-dir /tmp/e2e-u17-outside -> EXIT=0 (wrote /etc/qubes/policy.d/30-e2e-u17-dir.policy)

# After (patched parser.py):
!include /home/user/u17_dom0_secret.txt ->
  invalid path /home/user/u17_dom0_secret.txt, only paths inside the directories /etc/qubes/policy.d and /etc/qubes/policy.d/include are considered (EXIT=1)
!include-dir /tmp/e2e-u17-outside -> rejected, file not created (EXIT=1)
!include include/e2e-u17-demo2 -> EXIT=0, qubes-policy-lint: OK
```

Unit tests in a Fedora 41 container pass (`215 passed`, including `test_api_replace_rejects_out_of_bounds_includes`), `black -l 80 --check` is clean, and `pylint --rcfile=.pylintrc` scores `10.00/10`.

Untested scope: `parser.py` was patched in place on `qubes-core-qrexec-4.3.15-1.fc41.x86_64` (sha256 hashes recorded before/after and restored afterwards) rather than rebuilding the full C+Python x86_64 RPM; not tested against custom local `dom0` symlinks pointing outside `/etc/qubes/policy.d`.

Raw proof files: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3ac0e35601d502d59558ab0469e4da1c856d4dc9/proofs/QubesOS__qubes-core-qrexec__validateparser-include-bounds/README.md

<details>
<summary>Before: stock qubes-core-qrexec-4.3.15-1.fc41</summary>

```text
# host=dom0 boot_id=24496f04-737e-4e14-9bc8-e8e71ace04e5 date=2026-12-13T00:44:45Z
# package: qubes-core-qrexec-4.3.15-1.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
# sha256 parser.py: 15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
-rw------- 1 user user 41 Dec 13 00:44 /home/user/u17_dom0_secret.txt
--- Test 2a: argument-scoped policy.include.Replace +e2e-u17-demo reading /home/user/u17_dom0_secret.txt (0600 user:user) ---
Policy change validation failed: /home/user/u17_dom0_secret.txt:1: invalid action: DOM0_USER_SECRET_8822
EXIT=1
--- Test 2b: argument-scoped policy.include.Replace +e2e-u17-demo reading /var/lib/qubes/qubes.xml (0660 root:qubes) ---
Policy change validation failed: /var/lib/qubes/qubes.xml:1: wrong number of fields
EXIT=1
--- Test 2c: argument-scoped policy.include.Replace +e2e-u17-demo reading /etc/fstab ---
Policy change validation failed: /etc/fstab:12: invalid action: ext4
EXIT=1
--- Test 2d: policy.Replace +30-e2e-u17-dir with !include-dir /tmp/e2e-u17-outside ---
EXIT=0
-rw-rw-r-- 1 user user 34 Dec 13 00:45 /etc/qubes/policy.d/30-e2e-u17-dir.policy
!include-dir /tmp/e2e-u17-outside
```

</details>

<details>
<summary>After + regression: patched parser.py on qubes-core-qrexec-4.3.15-1.fc41</summary>

```text
# host=dom0 boot_id=24496f04-737e-4e14-9bc8-e8e71ace04e5 date=2026-12-13T01:03:47Z
# package: qubes-core-qrexec-4.3.15-1.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
# stock sha256: 15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
# patched sha256: 2570e4bfa88ee2016e9d8336474cab9014edce2c20f77dd662aa5e9e21729e66  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
--- /root/e2e-test/backups/parser.py.stock	2026-09-19 00:00:00.000000000 +0000
+++ /usr/lib/python3.13/site-packages/qrexec/policy/parser.py	2026-12-13 01:03:47.525803117 +0000
@@ -2157,10 +2157,39 @@
             if path.parent == dirpath and content is not None:
                 self.load_policy_file(io.StringIO(content), path)
 
+    def _validate_included_path(
+        self,
+        path: pathlib.Path,
+        included_path: pathlib.PurePosixPath,
+        *,
+        filepath,
+        lineno,
+        is_dir: bool = False,
+    ) -> None:
+        assert self.policy_path is not None
+        base_path = pathlib.Path(self.policy_path).resolve()
+        include_path = (base_path / "include").resolve()
+        if is_dir:
+            allowed = path == include_path
+        else:
+            allowed = path.parent in (base_path, include_path)
+        if not allowed:
+            raise exc.PolicySyntaxError(
+                filepath,
+                lineno,
+                "invalid path {}, only paths inside the directories "
+                "{policypath} and {policypath}/include are considered".format(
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
@@ -2173,6 +2202,17 @@
             included_path, filepath=filepath, lineno=lineno
         )
 
+    def resolve_dirpath(
+        self, included_path: pathlib.PurePosixPath, *, filepath, lineno
+    ) -> pathlib.Path:
+        path = self.resolve_path(included_path)
--- Test 2a AFTER: !include /home/user/u17_dom0_secret.txt ---
Policy change validation failed: /etc/qubes/policy.d/include/e2e-u17-demo:1: invalid path /home/user/u17_dom0_secret.txt, only paths inside the directories /etc/qubes/policy.d and /etc/qubes/policy.d/include are considered
EXIT=1
--- Test 2b AFTER: !include /var/lib/qubes/qubes.xml ---
Policy change validation failed: /etc/qubes/policy.d/include/e2e-u17-demo:1: invalid path /var/lib/qubes/qubes.xml, only paths inside the directories /etc/qubes/policy.d and /etc/qubes/policy.d/include are considered
EXIT=1
--- Test 2c AFTER: !include /etc/fstab ---
Policy change validation failed: /etc/qubes/policy.d/include/e2e-u17-demo:1: invalid path /etc/fstab, only paths inside the directories /etc/qubes/policy.d and /etc/qubes/policy.d/include are considered
EXIT=1
--- Test 2d AFTER: !include-dir /tmp/e2e-u17-outside ---
Policy change validation failed: /etc/qubes/policy.d/30-e2e-u17-dir.policy:1: invalid path /tmp/e2e-u17-outside, only paths inside the directories /etc/qubes/policy.d and /etc/qubes/policy.d/include are considered
EXIT=1
ls: cannot access '/etc/qubes/policy.d/30-e2e-u17-dir.policy': No such file or directory
CONFIRMED_NOT_CREATED
--- Test 2e AFTER: !include-dir . (self-cycle guard) ---
Policy change validation failed: /etc/qubes/policy.d/30-e2e-u17-dir.policy:1: invalid path ., only paths inside the directories /etc/qubes/policy.d and /etc/qubes/policy.d/include are considered
EXIT=1
--- Test 2f REGRESSION: valid !include include/e2e-u17-demo2 ---
EXIT=0
!include include/e2e-u17-demo2
qubes-policy-lint: OK
S.5....T.    /usr/lib/python3.13/site-packages/qrexec/policy/__pycache__/parser.cpython-313.pyc
```

</details>

<details>
<summary>Unit tests: pytest qrexec/tests/policy/*.py qrexec/tests/tools/*.py (Fedora 41 container)</summary>

```text
........................................................................ [ 33%]
........................................................................ [ 66%]
.......................................................................  [100%]
=============================== warnings summary ===============================
qrexec/tests/policy/admin_client.py::Client::test_api_get
  qrexec/policy/admin_client.py:78: DeprecationWarning: Method 'policy_include_get()' is deprecated, use 'policy_get()' instead
    warn(

qrexec/tests/policy/admin_client.py::Client::test_api_list
  qrexec/policy/admin_client.py:61: DeprecationWarning: Method 'policy_include_list()' is deprecated, use 'policy_list()' instead
    warn(

qrexec/tests/policy/admin_client.py::Client::test_api_remove
  qrexec/policy/admin_client.py:119: DeprecationWarning: Method 'policy_include_remove()' is deprecated, use 'policy_remove()' instead
    warn(

qrexec/tests/policy/admin_client.py::Client::test_api_replace
  qrexec/policy/admin_client.py:101: DeprecationWarning: Method 'policy_include_replace()' is deprecated, use 'policy_replace()' instead
    warn(

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
215 passed, 4 warnings in 14.65s
```

</details>

Written with AI assistance.
