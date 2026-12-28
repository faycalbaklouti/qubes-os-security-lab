# Whonix tags and features can be set by untrusted qubes and templates [sec:mid]

This record covers the fix for [QubesOS/qubes-issues#11497](https://github.com/QubesOS/qubes-issues/issues/11497) and the ready PR [QubesOS/qubes-core-admin-addon-whonix#34](https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/34). An untrusted backup restored in paranoid mode, a restricted ManagementVM, or a compromised non-Whonix TemplateVM controls the tags and features it sends. The Whonix extension in dom0 accepts them without an administrator check, so the qube claims a Whonix identity and reaches the live Whonix gateway and workstation over qrexec. Unit tests confirmed all three missing checks. A live dom0 run on Qubes OS 4.3.2 reproduced the missing tag and feature permission checks. The change refuses tag and feature changes from non-admin callers, guards a template's default disposable, and limits the features-request handler to the initial import of a dom0-created template.

## Setup

| Item | Value |
|---|---|
| Base | `QubesOS/qubes-core-admin-addon-whonix` `origin/main` at `cc2b3689c8e0b1f7776dd377043887e4b9302dff`, tree `1eb29a1bc63df5434026ee4c323cae26bd3e01aa` |
| Commit 1 (production fix) | `6d27646c471fb34f7d9241b94ddd7a4610c7b1a4`, tree `05dc134fe272ae2fffab1d427f4ce358d2e2ea35` |
| Commit 2 (tests) | `48dccefba8031fc4f5936b8a982402cd81be6648`, tree `721b80eda0878c3632e21af403173fc5746a4d37` |
| Branch | `fix/protect-whonix-tags-and-features` |
| Release branch | `origin/release4.3` at `a844012ac47819f9f3315cd72e5e8da3f4eb357a` (Qubes OS 4.3.2, version 4.3.7) |

Both commits are authored and committed by `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, with no trailers. Commit 1 changes `qubeswhonix/__init__.py` and adds small pylint stubs under `test-packages/qubes/`. Commit 2 adds the unit tests under `qubeswhonix/tests/`.

<details><summary>Files</summary>

- `0001-Protect-Whonix-tags-and-features.patch`
- `0002-Add-tests-for-Whonix-tag-and-feature-guards.patch`
- `review-r2-gemini-neon.md`
- `live-qubes-4.3.2.log`

</details>

## What breaks

The extension in `qubeswhonix/__init__.py` checks no permission for the five Whonix policy tags and the two Whonix features.

| Kind | Names |
|---|---|
| Tags | `anon-gateway`, `sdwdate-gui-server`, `anon-vm`, `sdwdate-gui-client`, `whonix-updatevm` |
| Features | `whonix-gw`, `whonix-ws` |

The backup restore policy in `qubes-core-admin` allows the restore helper to set tags and features on the qube being restored. Once set, the Whonix policy grants the qube silent access to the live Whonix gateway and workstation. The default policy also sends its updates to `sys-whonix`.

The template default disposable changes without checking that the template is a Whonix template:

https://github.com/QubesOS/qubes-core-admin-addon-whonix/blob/cc2b3689c8e0b1f7776dd377043887e4b9302dff/qubeswhonix/__init__.py#L128-L139

```python
        if template_for_dispvms and getattr(vm, "template", None):
            # If VM is a DVM and it's template has a DVM that is not a
            # Workstation, use itself for the template.
            template = qubes.vm.qubesvm.get_active_template(vm)
            template_default_dispvm = getattr(template, "default_dispvm", None)
            if (
                template_default_dispvm
                and not template_default_dispvm.features.check_with_template(
                    "whonix-ws"
                )
            ):
                template.default_dispvm = vm
```

Any TemplateVM can advertise the Whonix features at any time, and any value counts:

https://github.com/QubesOS/qubes-core-admin-addon-whonix/blob/cc2b3689c8e0b1f7776dd377043887e4b9302dff/qubeswhonix/__init__.py#L256-L268

```python
    @qubes.ext.handler("features-request")
    def on_features_request(self, vm, _event, untrusted_features):
        """Handle whonix-ws/whonix-gw template advertising itself"""
        # Allow VM to advertise itself as whonix-ws. But do not allow to drop
        #  that info on its own
        if not isinstance(vm, qubes.vm.templatevm.TemplateVM):
            return
        if "whonix-gw" in untrusted_features:
            vm.features["whonix-gw"] = True
            vm.tags.add("whonix-updatevm")
        if "whonix-ws" in untrusted_features:
            vm.features["whonix-ws"] = True
            vm.tags.add("whonix-updatevm")
```

The release branch has the same three missing checks. It differs from main by 20 lines, and `set_ws_dispvm()` reads `vm.template` directly instead of resolving the active template. A backport of Commit 1 there needs `vm.template.features.get("whonix-ws", None)`.

## The fix

Commit 1 adds two admin-permission handlers. They refuse tag and feature changes from any caller other than dom0 for the five Whonix policy tags and the two Whonix features. It changes a template's default disposable only when the template itself has `whonix-ws`. It accepts the Whonix features in the features-request handler only during the initial import of a template created by dom0. The import must happen before the distribution, agent version or vmexec features are set, and the values must be `1`. Checking those other features instead of qrexec keeps qvm-template install working, since the template postprocess script already sets qrexec before the PostInstall hook runs.

Commit 2 adds three unit tests. They cover the admin-permission handlers, the template default disposable guard, and the features-request gate for a fresh import, an initialized template, a restored template, a template still being restored and non-1 values.

## Verification

All commands ran on Linux 6.8.0 x86_64 with Python 3.12.3, pytest 7.4.4, pylint 4.2.1, black 26.12.0 and mypy 2.5.0, with bytecode writing disabled.

<details><summary>Before the fix: base code with the final tests</summary>

```text
$ cd base-with-tests && PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=test-packages:. python3 -m pytest -q -p no:cacheprovider qubeswhonix/tests/test_whonix.py 2>&1; echo PYTEST_RC=$?
FFF                                                                      [100%]
=================================== FAILURES ===================================
_____________ TC_QubesWhonix.test_000_protected_tags_and_features ______________

self = <qubeswhonix.tests.test_whonix.TC_QubesWhonix testMethod=test_000_protected_tags_and_features>

    def test_000_protected_tags_and_features(self):
        admin = qubes.vm.adminvm.AdminVM()
        for event in (
            "admin-permission:admin.vm.tag.Set",
            "admin-permission:admin.vm.tag.Remove",
        ):
>           for tag in qubeswhonix.PROTECTED_TAGS:
E           AttributeError: module 'qubeswhonix' has no attribute 'PROTECTED_TAGS'

qubeswhonix/tests/test_whonix.py:45: AttributeError
____________ TC_QubesWhonix.test_001_set_ws_dispvm_guards_template _____________

self = <qubeswhonix.tests.test_whonix.TC_QubesWhonix testMethod=test_001_set_ws_dispvm_guards_template>

    def test_001_set_ws_dispvm_guards_template(self):
        for whonix_ws, expected in ((None, "default-dvm"), (True, "ws-dvm")):
            default_dvm = FakeVM("default-dvm")
            template = FakeTemplateVM({"whonix-ws": whonix_ws})
            template.default_dispvm = default_dvm
            ws_dvm = FakeVM("ws-dvm")
            ws_dvm.default_dispvm = default_dvm
            ws_dvm.template_for_dispvms = True
            ws_dvm.template = template
            self.ext.set_ws_dispvm(
                FakeApp(default_dvm, template, ws_dvm), ws_dvm
            )
>           self.assertEqual(template.default_dispvm.name, expected)
E           AssertionError: 'ws-dvm' != 'default-dvm'
E           - ws-dvm
E           + default-dvm

qubeswhonix/tests/test_whonix.py:74: AssertionError
_________ TC_QubesWhonix.test_002_features_request_only_initial_setup __________

self = <qubeswhonix.tests.test_whonix.TC_QubesWhonix testMethod=test_002_features_request_only_initial_setup>

    def test_002_features_request_only_initial_setup(self):
        # qvm-template-postprocess sets qrexec before running PostInstall.
        created = FakeTemplateVM({"qrexec": "1"}, tags={"created-by-dom0"})
        self.ext.on_features_request(
            created, "features-request", {"whonix-gw": "1", "whonix-ws": "1"}
        )
        self.assertTrue(created.features["whonix-gw"])
        self.assertTrue(created.features["whonix-ws"])
        self.assertEqual(created.tags, {"created-by-dom0", "whonix-updatevm"})
    
        initialized = FakeTemplateVM(
            {"qrexec": "1", "os-distribution": "fedora"},
            tags={"created-by-dom0"},
        )
        self.ext.on_features_request(
            initialized, "features-request", {"whonix-ws": "1"}
        )
>       self.assertNotIn("whonix-ws", initialized.features)
E       AssertionError: 'whonix-ws' unexpectedly found in {'qrexec': '1', 'os-distribution': 'fedora', 'whonix-ws': True}

qubeswhonix/tests/test_whonix.py:93: AssertionError
=========================== short test summary info ============================
FAILED qubeswhonix/tests/test_whonix.py::TC_QubesWhonix::test_000_protected_tags_and_features
FAILED qubeswhonix/tests/test_whonix.py::TC_QubesWhonix::test_001_set_ws_dispvm_guards_template
FAILED qubeswhonix/tests/test_whonix.py::TC_QubesWhonix::test_002_features_request_only_initial_setup
3 failed in 0.02s
PYTEST_RC=1
```

</details>

<details><summary>Commit 1 alone</summary>

```text
$ cd commit1-only && PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=test-packages python3 -m pylint --reports=n qubeswhonix 2>/dev/null; echo PYLINT_RC=$?

------------------------------------
Your code has been rated at 10.00/10

PYLINT_RC=0
```

```text
$ cd commit1-only && PYTHONDONTWRITEBYTECODE=1 black -l80 --check qubeswhonix test-packages 2>&1; echo BLACK_RC=$?
All done! ✨ 🍰 ✨
8 files would be left unchanged.
BLACK_RC=0
```

```text
$ cd commit1-only && PYTHONDONTWRITEBYTECODE=1 mypy --ignore-missing-imports qubeswhonix; echo MYPY_RC=$?
Success: no issues found in 1 source file
MYPY_RC=0
```

```text
$ cd commit1-only && PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=test-packages python3 -c 'import qubeswhonix; print("import ok")'; echo IMPORT_RC=$?
import ok
IMPORT_RC=0
```

</details>

<details><summary>After the fix: branch head tests and linters</summary>

```text
$ cd branch-head && PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=test-packages:. python3 -m pytest -q -p no:cacheprovider qubeswhonix/tests/test_whonix.py 2>&1; echo PYTEST_RC=$?
...                                                                      [100%]
3 passed in 0.01s
PYTEST_RC=0
```

```text
$ cd branch-head && PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=test-packages:. python3 -m unittest -v qubeswhonix.tests.test_whonix; echo UNITTEST_RC=$?
UNITTEST_RC=0
test_000_protected_tags_and_features (qubeswhonix.tests.test_whonix.TC_QubesWhonix.test_000_protected_tags_and_features) ... ok
test_001_set_ws_dispvm_guards_template (qubeswhonix.tests.test_whonix.TC_QubesWhonix.test_001_set_ws_dispvm_guards_template) ... ok
test_002_features_request_only_initial_setup (qubeswhonix.tests.test_whonix.TC_QubesWhonix.test_002_features_request_only_initial_setup) ... ok

----------------------------------------------------------------------
Ran 3 tests in 0.000s

OK
```

```text
$ cd branch-head && PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=test-packages python3 -m pylint --reports=n qubeswhonix 2>/dev/null; echo PYLINT_RC=$?

------------------------------------
Your code has been rated at 10.00/10

PYLINT_RC=0
```

```text
$ cd branch-head && PYTHONDONTWRITEBYTECODE=1 black -l80 --check qubeswhonix test-packages 2>&1; echo BLACK_RC=$?
All done! ✨ 🍰 ✨
10 files would be left unchanged.
BLACK_RC=0
```

```text
$ cd branch-head && PYTHONDONTWRITEBYTECODE=1 mypy --ignore-missing-imports qubeswhonix; echo MYPY_RC=$?
Success: no issues found in 3 source files
MYPY_RC=0
```

</details>

<details><summary>Build and install check</summary>

```text
$ cd branch-head && PYTHONDONTWRITEBYTECODE=1 python3 setup.py -q build 2>&1; echo BUILD_RC=$?
warning: build_py: byte-compiling is disabled, skipping.

BUILD_RC=0
```

```text
$ cd branch-head && PYTHONDONTWRITEBYTECODE=1 python3 setup.py -q install --root=/tmp/qubeswhonix-install-root --no-compile 2>&1; echo INSTALL_RC=$?
/usr/local/lib/python3.12/dist-packages/setuptools/_distutils/cmd.py:90: SetuptoolsDeprecationWarning: setup.py install is deprecated.
!!

        ********************************************************************************
        Please avoid running ``setup.py`` directly.
        Instead, use pypa/build, pypa/installer or other
        standards-based tools.

        This deprecation is overdue, please update your project and remove deprecated
        calls to avoid build errors in the future.

        See https://blog.ganssle.io/articles/2021/10/setup-py-deprecated.html for details.
        ********************************************************************************

!!
  self.initialize_options()
warning: build_py: byte-compiling is disabled, skipping.

warning: install_lib: byte-compiling is disabled, skipping.

INSTALL_RC=0
```

```text
$ cd branch-head && find /tmp/qubeswhonix-install-root -type f | sort
/tmp/qubeswhonix-install-root/usr/local/lib/python3.12/dist-packages/qubeswhonix-4.4.0-py3.12.egg-info/dependency_links.txt
/tmp/qubeswhonix-install-root/usr/local/lib/python3.12/dist-packages/qubeswhonix-4.4.0-py3.12.egg-info/entry_points.txt
/tmp/qubeswhonix-install-root/usr/local/lib/python3.12/dist-packages/qubeswhonix-4.4.0-py3.12.egg-info/PKG-INFO
/tmp/qubeswhonix-install-root/usr/local/lib/python3.12/dist-packages/qubeswhonix-4.4.0-py3.12.egg-info/SOURCES.txt
/tmp/qubeswhonix-install-root/usr/local/lib/python3.12/dist-packages/qubeswhonix-4.4.0-py3.12.egg-info/top_level.txt
/tmp/qubeswhonix-install-root/usr/local/lib/python3.12/dist-packages/qubeswhonix/__init__.py
```

</details>

<details><summary>Patch replay</summary>

`git am` of the two patches onto the base commit in a fresh clone reproduces the same trees as the branch.

```text
$ cd patch-replay && git log --format='%H %T %an <%ae> %s' -2
43d725f0b0356dda805789b113265f9dca763aee 721b80eda0878c3632e21af403173fc5746a4d37 faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> Add tests for Whonix tag and feature guards
d7570109affc1d2ab66a81fb43fcc8634b1e4bb1 05dc134fe272ae2fffab1d427f4ce358d2e2ea35 faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> Protect Whonix tags and features
```

```text
$ cd patch-replay && git status --porcelain=v1 --ignored; echo GIT_STATUS_RC=$?
GIT_STATUS_RC=0
```

</details>

## Live Qubes OS 4.3.2 verification

The live run used a Qubes OS 4.3.2 dom0 with the released `qubes-core-admin-addon-whonix-4.3.7-1.fc41` package. Commit 1's hunks were applied to the installed module, and `qubesd` was restarted. Before the change, a `personal` qube targeting an `untrusted` qube sent seven non-AdminVM calls for the protected tags and features. All seven returned `OK`. Those calls set and removed the `anon-gateway` tag and set `anon-vm`. They also set and removed the Whonix gateway and workstation features. After the change, live `qubesd` closed the socket for all seven and logged `WARNING: permission denied` for each one. Non-AdminVM calls for custom tags still returned `OK`. Dom0 tag and feature calls still worked for the Whonix gateway tag and the Whonix gateway feature.

The pristine module (`f99d12da...`) was restored afterwards. `qubesd` is active, and the `untrusted` qube's features are clean. Only its three default tags remain.

There are three caveats:

- The hunks were applied directly to the installed `qubes-core-admin-addon-whonix-4.3.7-1.fc41` package, without rebuilding the RPM or booting `origin/main` live. Release 4.3.7 reads the default disposable through `vm.template`, while main resolves it through the active template.
- The live dom0 run covered the `admin-permission` handlers end to end. The features-request handler and the disposable guard were verified by unit tests against main, not by a live `qvm-template` install.
- The upstream code-signing check passed. On GitLab CI, `pylint` and the r4.2 and r4.3 builds passed, while `install` fails on the pre-existing R4.4 dependency mismatch seen on other PRs against main.

<details><summary>Live Qubes OS 4.3.2 dom0 before/after trace (decisive lines)</summary>

```text
RPM: qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch
PRISTINE_SHA: f99d12dab901bbc2c29c294f47313b0708100554ea09510a251e85804ca1bcad
=== BEFORE (stock qubes-core-admin-addon-whonix-4.3.7-1.fc41) ===
  non_admin_tag_set_anon_gw: OK
  non_admin_tag_rm_anon_gw: OK
  non_admin_tag_set_anon_vm: OK
  non_admin_feat_set_whonix_gw: OK
  non_admin_feat_rm_whonix_gw: OK
  non_admin_feat_set_whonix_ws: OK
  non_admin_feat_rm_whonix_ws: OK
  non_admin_tag_set_custom_ok: OK
  non_admin_tag_rm_custom_ok: OK
  dom0_tag_set_anon_gw_ok: OK
  dom0_tag_rm_anon_gw_ok: OK
  dom0_feat_set_whonix_gw_ok: OK
  dom0_feat_rm_whonix_gw_ok: OK
=== AFTER (Commit 1 hunks applied to live qubesd qubeswhonix/__init__.py) ===
  non_admin_tag_set_anon_gw: RAW:b''
  non_admin_tag_rm_anon_gw: RAW:b''
  non_admin_tag_set_anon_vm: RAW:b''
  non_admin_feat_set_whonix_gw: RAW:b''
  non_admin_feat_rm_whonix_gw: RAW:b''
  non_admin_feat_set_whonix_ws: RAW:b''
  non_admin_feat_rm_whonix_ws: RAW:b''
  non_admin_tag_set_custom_ok: OK
  non_admin_tag_rm_custom_ok: OK
  dom0_tag_set_anon_gw_ok: OK
  dom0_tag_rm_anon_gw_ok: OK
  dom0_feat_set_whonix_gw_ok: OK
  dom0_feat_rm_whonix_gw_ok: OK
=== qubesd journalctl (AFTER) ===
Dec 28 03:22:24 dom0 qubesd[127437]: WARNING: permission denied for call b'admin.vm.tag.Set'+b'anon-gateway' (b'personal' → b'untrusted') with payload of 0 bytes
Dec 28 03:22:24 dom0 qubesd[127437]: WARNING: permission denied for call b'admin.vm.tag.Remove'+b'anon-gateway' (b'personal' → b'untrusted') with payload of 0 bytes
Dec 28 03:22:24 dom0 qubesd[127437]: WARNING: permission denied for call b'admin.vm.tag.Set'+b'anon-vm' (b'personal' → b'untrusted') with payload of 0 bytes
Dec 28 03:22:24 dom0 qubesd[127437]: WARNING: permission denied for call b'admin.vm.feature.Set'+b'whonix-gw' (b'personal' → b'untrusted') with payload of 1 bytes
Dec 28 03:22:24 dom0 qubesd[127437]: WARNING: permission denied for call b'admin.vm.feature.Remove'+b'whonix-gw' (b'personal' → b'untrusted') with payload of 0 bytes
Dec 28 03:22:24 dom0 qubesd[127437]: WARNING: permission denied for call b'admin.vm.feature.Set'+b'whonix-ws' (b'personal' → b'untrusted') with payload of 1 bytes
Dec 28 03:22:24 dom0 qubesd[127437]: WARNING: permission denied for call b'admin.vm.feature.Remove'+b'whonix-ws' (b'personal' → b'untrusted') with payload of 0 bytes
=== RESTORE ===
RESTORED_PRISTINE_SHA: f99d12dab901bbc2c29c294f47313b0708100554ea09510a251e85804ca1bcad
QUBESD_STATUS: active
UNTRUSTED_WHONIX_FEATURES: CLEAN | TAGS: audiovm-dom0,created-by-dom0,guivm-dom0
```

</details>

## What was not done

A live Whonix template install through `qvm-template` and a paranoid-mode restore test are not done. An independent review checked the code and the patch replay and reported no blockers.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery and initial analysis | Gemini 4 Carbon |
| Triage and deduplication | Gemini 4 Neon |
| Fix and test code | Claude Sonnet 5.6 |
| Independent code and patch-replay review | Gemini 4 Neon |
| Issue, PR and proof text | Claude Sonnet 5.6 |
| Independent prose review | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Carbon found the issue, Gemini 4 Neon triaged and reviewed the change, Claude Sonnet 5.6 wrote the fix, tests and text, and no step was checked by hand.
