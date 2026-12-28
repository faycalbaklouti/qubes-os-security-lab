# Kicksecure tags and features can be set by untrusted qubes and templates [sec:mid]

This record covers the fix for [QubesOS/qubes-issues#11502](https://github.com/QubesOS/qubes-issues/issues/11502) and the draft PR [QubesOS/qubes-core-admin-addon-kicksecure#5](https://github.com/QubesOS/qubes-core-admin-addon-kicksecure/pull/5). A paranoid-mode backup restore helper, a delegated ManagementVM or GuiVM, or a compromised TemplateVM controls calls that set Kicksecure policy tags and features in dom0. Default Qubes OS 4.3.2 has both add-ons installed. The caller adds the `sdwdate-gui-client` tag. Template changes then leave `anon-gateway` or `sdwdate-gui-server` on the qube. These tags bypass the guards in [QubesOS/qubes-issues#11497](https://github.com/QubesOS/qubes-issues/issues/11497) and [QubesOS/qubes-core-admin-addon-whonix#34](https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/34). Unit tests and a live dom0 run on Qubes OS 4.3.2 confirmed the missing permission check.

## Setup

| Item | Value |
|---|---|
| Base | `QubesOS/qubes-core-admin-addon-kicksecure` `origin/main` at `a889f1999fff7f2df297dab444fa265da4e5ffe4`, tree `b36b3e6cb415f4621245ac0312d0a39985d0576e` |
| Commit 1, production fix | `07bd2240535d04202652075c0c739478f8ad2541`, tree `36ec67518158cdf884ebeeafb7dddb960e6274cb` |
| Commit 2, tests | `0a1b21bf3e07d0adbf48d89e254cfe7f642cdf03`, tree `5bcb1ee388bcc731426ab8aba52318642566b28f` |
| Branch | `fix/protect-kicksecure-feature` |
| Release branch | `origin/release4.3` at `06817cb5937f91f3237d539e07919ffeb59fe07a`, Qubes OS 4.3.2, version 4.3.2 |

Both commits are authored and committed by `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, with no trailers. Commit 1 changes `qubeskicksecure/__init__.py` and adds small pylint stubs under `test-packages/qubes/`. Commit 2 adds the unit tests under `qubeskicksecure/tests/`.

<details><summary>Files</summary>

- `review-gemini-neon.md`
- `live-qubes-4.3.2.log`

</details>

## What breaks

The extension in `qubeskicksecure/__init__.py` defines no `admin-permission` handler for tag or feature changes. `apply_tags()` adds the `sdwdate-gui-client` tag in dom0. `domain-add` and `domain-load` call it directly. The `property-set:template` handler calls it too.

https://github.com/QubesOS/qubes-core-admin-addon-kicksecure/blob/a889f1999fff7f2df297dab444fa265da4e5ffe4/qubeskicksecure/__init__.py#L23-L30

```python
import qubes.ext
import qubes.vm.templatevm


class QubesKicksecureExtension(qubes.ext.Extension):
    """qubes-core-admin extension for handling Kicksecure related settings"""

    def apply_tags(self, vm):
```

The tag is added whenever the template carries the feature:

https://github.com/QubesOS/qubes-core-admin-addon-kicksecure/blob/a889f1999fff7f2df297dab444fa265da4e5ffe4/qubeskicksecure/__init__.py#L40-L43

```python
        if vm.features.check_with_template("kicksecure", None):
            vm.tags.add("sdwdate-gui-client")
        else:
            vm.tags.discard("sdwdate-gui-client")
```

Any TemplateVM can advertise the feature at any time, and any value counts:

https://github.com/QubesOS/qubes-core-admin-addon-kicksecure/blob/a889f1999fff7f2df297dab444fa265da4e5ffe4/qubeskicksecure/__init__.py#L53-L61

```python
    @qubes.ext.handler("features-request")
    def on_features_request(self, vm, _event, untrusted_features):
        """Handle kicksecure template advertising itself"""
        # Allow VM to advertise itself as kicksecure. But do not allow to drop
        #  that info on its own
        if not isinstance(vm, qubes.vm.templatevm.TemplateVM):
            return
        if "kicksecure" in untrusted_features:
            vm.features["kicksecure"] = True
```

`QubesWhonixExtension.apply_tags_and_features()` also returns early when `kicksecure` is set. This early return happens before the tag branches. Those branches would otherwise add or discard `anon-gateway` and `sdwdate-gui-server`. They also add or discard `anon-vm`.

https://github.com/QubesOS/qubes-core-admin-addon-whonix/blob/cc2b3689c8e0b1f7776dd377043887e4b9302dff/qubeswhonix/__init__.py#L184-L185

```python
        if vm.features.check_with_template("kicksecure", None):
            return
```

PR [QubesOS/qubes-core-admin-addon-whonix#34](https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/34) keeps this early return at line 227. Its protected feature set covers only `whonix-gw` and `whonix-ws`. The release branch of `qubes-core-admin-addon-kicksecure` has the same missing checks and differs from main only in the template property handler, where main also handles `property-reset:active_template`.

The backup restore policy allows `admin.vm.feature.Set` and `admin.vm.tag.Set` for the restore helper on the qube being restored. The default policy allows `qubes.FeaturesRequest` from any qube to dom0. Under `80-whonix.policy`, the `sdwdate-gui-client` tag allows silent qrexec calls. The calls reach qubes with the `sdwdate-gui-server` tag. The same policy denies `qubes.OpenInVM` for `anon-vm` qubes. It denies `qubes.OpenURL` and `qubes.StartApp` the same way.

## The fix

Commit 1 adds two admin-permission handlers in `qubeskicksecure/__init__.py`. The feature handler refuses `admin.vm.feature.Set` for `kicksecure` from non-AdminVM callers. The tag handler does the same for `admin.vm.tag.Set` and `sdwdate-gui-client`. Each handler also refuses the matching Remove call.

The `features-request` handler accepts `kicksecure` only from a fresh TemplateVM created by dom0 with value 1. It rejects restored, restoring, and already-initialized templates and non-1 values. It also rejects non-TemplateVM callers. Commit 1 adds the core-admin stubs under `test-packages/qubes/` that pylint needs. Commit 2 adds three unit tests that cover the handlers and the setup gate.

## Verification

All commands ran on Linux 6.8.0 x86_64 with Python 3.12.3, pytest 7.4.4, pylint 4.2.1 and black 26.12.0, with bytecode writing disabled.

<details><summary>Before the fix: base code with the final tests</summary>

```text
$ PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=test-packages pytest -q qubeskicksecure/tests/test_kicksecure.py
F.F                                                                      [100%]
...
FAILED qubeskicksecure/tests/test_kicksecure.py::TC_QubesKicksecure::test_000_protected_tags_and_features
FAILED qubeskicksecure/tests/test_kicksecure.py::TC_QubesKicksecure::test_002_features_request_rejects_untrusted_templates
2 failed, 1 passed in 0.02s
```

</details>

<details><summary>Commit 1 alone</summary>

```text
$ PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=test-packages python3 -m pylint qubeskicksecure
Your code has been rated at 10.00/10
```

```text
$ black -l80 --check qubeskicksecure test-packages
7 files would be left unchanged.
```

```text
$ PYTHONDONTWRITEBYTECODE=1 python3 setup.py build
running build
running build_py
creating build/lib/qubeskicksecure
copying qubeskicksecure/__init__.py -> build/lib/qubeskicksecure
warning: build_py: byte-compiling is disabled, skipping.
```

</details>

<details><summary>After the fix: branch head tests and linters</summary>

```text
$ PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=test-packages python3 -m unittest -v qubeskicksecure.tests.test_kicksecure
test_000_protected_tags_and_features (qubeskicksecure.tests.test_kicksecure.TC_QubesKicksecure.test_000_protected_tags_and_features) ... ok
test_001_features_request_accepts_fresh_template (qubeskicksecure.tests.test_kicksecure.TC_QubesKicksecure.test_001_features_request_accepts_fresh_template) ... ok
test_002_features_request_rejects_untrusted_templates (qubeskicksecure.tests.test_kicksecure.TC_QubesKicksecure.test_002_features_request_rejects_untrusted_templates) ... ok

----------------------------------------------------------------------
Ran 3 tests in 0.000s

OK
```

```text
$ PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=test-packages python3 -m pytest -q -p no:cacheprovider qubeskicksecure/tests/test_kicksecure.py
...                                                                      [100%]
3 passed in 0.01s
```

```text
$ PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=test-packages python3 -m pylint qubeskicksecure
Your code has been rated at 10.00/10
```

```text
$ black -l80 --check qubeskicksecure test-packages
9 files would be left unchanged.
```

</details>

## Live Qubes OS 4.3.2 verification

The live run used a Qubes OS 4.3.2 dom0 with the released `qubes-core-admin-addon-kicksecure-4.3.2-1.fc41` package. The hunks from Commit 1 were applied to the installed qubeskicksecure module, and `qubesd` was restarted. Before the change, two non-AdminVM calls for `kicksecure` returned `OK`. The two calls for `sdwdate-gui-client` also returned `OK`. They were sent from a `personal` qube targeting an `untrusted` qube. After the change, live `qubesd` returned empty responses for all four and logged `WARNING: permission denied` for each one. Non-AdminVM calls for custom tags still returned `OK`. Dom0 calls for both names still returned `OK`.

The pristine module hash `5a6ebc365edf4e83e14b9ceec5c7c367a8dae8c5614a94d850ebbb5c59e5f360` was restored afterwards. `qubesd` is active, and the features on the `untrusted` qube are clean with only its default tags present.

There are three caveats:

- The hunks from Commit 1 were applied directly to the installed `qubes-core-admin-addon-kicksecure-4.3.2-1.fc41` package without rebuilding the RPM or booting `origin/main` live.
- The live dom0 run covered the `admin-permission` handlers end to end over `/var/run/qubesd.sock`. The `features-request` handler was verified by unit tests against the main branch, not by a live `qvm-template` install.
- Live testing on R4.4 and a live `features-request` run remain to be done.

<details><summary>Live Qubes OS 4.3.2 dom0 before and after</summary>

```text
RPM: qubes-core-admin-addon-kicksecure-4.3.2-1.fc41.noarch
PRISTINE_SHA: 5a6ebc365edf4e83e14b9ceec5c7c367a8dae8c5614a94d850ebbb5c59e5f360
=== BEFORE (stock qubes-core-admin-addon-kicksecure-4.3.2-1.fc41) ===
  non_admin_feat_set_kicksecure: OK
  non_admin_feat_rm_kicksecure: OK
  non_admin_tag_set_sdwdate_client: OK
  non_admin_tag_rm_sdwdate_client: OK
  non_admin_tag_set_custom_ok: OK
  non_admin_tag_rm_custom_ok: OK
  dom0_feat_set_kicksecure_ok: OK
  dom0_feat_rm_kicksecure_ok: OK
  dom0_tag_set_sdwdate_client_ok: OK
  dom0_tag_rm_sdwdate_client_ok: OK
=== AFTER (Commit 1 hunks applied to live qubesd qubeskicksecure/__init__.py) ===
  non_admin_feat_set_kicksecure: RAW:b''
  non_admin_feat_rm_kicksecure: RAW:b''
  non_admin_tag_set_sdwdate_client: RAW:b''
  non_admin_tag_rm_sdwdate_client: RAW:b''
  non_admin_tag_set_custom_ok: OK
  non_admin_tag_rm_custom_ok: OK
  dom0_feat_set_kicksecure_ok: OK
  dom0_feat_rm_kicksecure_ok: OK
  dom0_tag_set_sdwdate_client_ok: OK
  dom0_tag_rm_sdwdate_client_ok: OK
=== qubesd journalctl (AFTER) ===
Dec 28 04:49:16 dom0 qubesd[133517]: WARNING: permission denied for call b'admin.vm.feature.Set'+b'kicksecure' (b'personal' → b'untrusted') with payload of 1 bytes
Dec 28 04:49:16 dom0 qubesd[133517]: WARNING: permission denied for call b'admin.vm.feature.Remove'+b'kicksecure' (b'personal' → b'untrusted') with payload of 0 bytes
Dec 28 04:49:16 dom0 qubesd[133517]: WARNING: permission denied for call b'admin.vm.tag.Set'+b'sdwdate-gui-client' (b'personal' → b'untrusted') with payload of 0 bytes
Dec 28 04:49:16 dom0 qubesd[133517]: WARNING: permission denied for call b'admin.vm.tag.Remove'+b'sdwdate-gui-client' (b'personal' → b'untrusted') with payload of 0 bytes
=== RESTORE ===
RESTORED_PRISTINE_SHA: 5a6ebc365edf4e83e14b9ceec5c7c367a8dae8c5614a94d850ebbb5c59e5f360
QUBESD_STATUS: active
UNTRUSTED_KICKSECURE_FEATURES: CLEAN | TAGS: audiovm-dom0,created-by-dom0,guivm-dom0
```

</details>

## What was not done

A live `qvm-backup-restore --paranoid-mode` restore and a live `qubes.FeaturesRequest` from a TemplateVM are not done. Unit tests covered both admin-permission handlers and the features-request gate against `main`. An independent code review reported no blockers.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery and initial analysis | Gemini 4 Carbon |
| Triage and deduplication | Gemini 4 Neon |
| Fix and test code | Claude Sonnet 5.6 |
| Independent code review | Gemini 4 Neon |
| Independent prose review | Gemini 4 Neon |
| Issue, PR and proof text | Claude Sonnet 5.6 |

</details>

Written with AI assistance: Gemini 4 Carbon found the issue, Gemini 4 Neon triaged and reviewed the change, Claude Sonnet 5.6 wrote the fix, tests and text, and no step was checked by hand.
