# Paranoid backup restore can set qemu-extra-args on a restored HVM

On Qubes OS 4.3.2, the creator of an untrusted backup restored in paranoid mode controls flags passed to the QEMU process of a restored HVM qube. The restore disposable carries `@tag:backup-restore-mgmt`, and the restore policy lets it set any feature on qubes tagged `@tag:backup-restore-in-progress`. The libvirt template passes `qemu-extra-args` verbatim into the emulator command line, and a live run showed the stored value in that command line.

## Setup

| Item | Value |
|---|---|
| Release | Qubes OS 4.3.2 |
| Dom0 packages | `qubes-core-dom0-4.3.51-1.fc41.noarch`, `xen-hypervisor-4.19.5-2.fc41.x86_64` |
| Stubdomain | `xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64` |
| Libvirt driver | `libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64` |
| Base | `QubesOS/qubes-core-admin` `origin/main` at `8e45f31d198d5e70a991e77ab38395ea60424ada` |
| Fix | `fed72d6214389fa2c1ce2c6e60559eff4bb6aae3`, tree `02ffbebc05994d92dc3dc0ee8a8b842151fed1a9` |
| Tests | `c6de52691d7ec18283d1143f5d778b56e1f74dca`, tree `57211d551e9bb9e43e4c95f562c5a68d0aeb36c7` |

## Scope

The base policy allows the wildcard call at [`qubes-rpc-policy/85-admin-backup-restore.policy` lines 17-18](https://github.com/QubesOS/qubes-core-admin/blob/8e45f31d198d5e70a991e77ab38395ea60424ada/qubes-rpc-policy/85-admin-backup-restore.policy#L17-L18):

```text
## Allow it to configure just created qubes
admin.vm.feature.Set            *   @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0
```

The template builds the emulator command line from the feature at [`templates/libvirt/xen.xml` lines 189-191](https://github.com/QubesOS/qubes-core-admin/blob/8e45f31d198d5e70a991e77ab38395ea60424ada/templates/libvirt/xen.xml#L189-L191):

```text
                {% set qemu_opts_common = "-qubes-audio:audiovm_xid=" ~
                    audiovm_xid ~ " " ~
                    vm.features.check_with_template('qemu-extra-args', '') -%}
```

The fix adds one deny rule above the wildcard allow in the restore policy. `PROHIBITED_FEATURES` is unchanged, so dom0 administrators keep the feature for debugging. The test commit adds a policy regression test in `qubes/tests/ext_admin.py` with an installed-package fallback to `/etc/qubes/policy.d/85-admin-backup-restore.policy`.

## What was verified

The live run on Qubes OS 4.3.2 overlaid the patched policy file on dom0 without rebuilding the RPM. The run evaluated the paranoid-mode policy through `FilePolicy` rather than running a full `disp-backup-restore` VM restore.

Before the change, the policy returned `AllowResolution` for `admin.vm.feature.Set +qemu-extra-args`, and the rendered libvirt XML put the stored value into the emulator command line. In the same live run, starting the test HVM logged `[2026-12-27 15:34:21] qemu: -probe-extra-arg: invalid option` in the stubdomain console log at `/var/log/xen/console/guest-test-hvm-dm.log`.

After overlaying the patched policy from `fed72d62`, the same call returned `AccessDenied` and cited line 19 of the policy file. Other features, `gui` and `video-model`, stayed allowed. A dom0 administrator could still set and unset `qemu-extra-args`.

The regression test passed against the patched policy in a checkout and with the installed-package layout. Against the base policy it failed with `AssertionError: AccessDenied not raised`. The three pytest runs gave 1 failed and 4 passed on the base plus the new test, 4 passed with Commit 1 alone, and 5 passed at HEAD.

## Observed output

```text
=== STEP 1: BEFORE (unmodified Qubes OS 4.3.2 policy) ===
BEFORE_POLICY +qemu-extra-args -> AllowResolution
BEFORE_POLICY +gui -> AllowResolution
BEFORE_POLICY +video-model -> AllowResolution
STORED_QEMU_EXTRA_ARGS='-probe-extra-arg'
XML: <emulator
XML: cmdline="-qubes-audio:audiovm_xid=0 -probe-extra-arg"
--- BEFORE stubdom dm console decisive lines ---
[2026-12-27 15:34:21] qemu: -probe-extra-arg: invalid option
=== STEP 2: AFTER (overlay patched 85-admin-backup-restore.policy from commit fed72d62) ===
AFTER_POLICY +qemu-extra-args -> AccessDenied: denied by policy /etc/qubes/policy.d/85-admin-backup-restore.policy:19
AFTER_POLICY +gui -> AllowResolution
AFTER_POLICY +video-model -> AllowResolution
=== STEP 3: Normal-use regression check (dom0 admin can still set/unset qemu-extra-args) ===
DOM0_SET_READBACK='-dom0-debug-ok'
DOM0_UNSET_OK=True
```

<details><summary>Files</summary>

- `0001-Deny-qemu-extra-args-during-backup-restore.patch`: the policy fix commit.
- `0002-tests-cover-qemu-extra-args-denied-during-backup-res.patch`: the regression test commit.
- `live-qubes-4.3.2.log`: the complete live Qubes OS 4.3.2 trace.
- `review-r2-gemini-neon.md`: the round-2 independent code review.

</details>

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery | Gemini 4 Carbon |
| Adversarial QSB triage | Gemini 4 Neon |
| Fix and test code (rounds 1 and 2) | Claude Sonnet 5.6 |
| Independent code reviews (rounds 1 and 2) | Gemini 4 Neon |
| Issue, PR and proof prose | Claude Sonnet 5.6 |
| Prose review | Gemini 4 Neon |
| Live Qubes OS 4.3.2 verification | Automated run on Qubes OS 4.3.2 dom0 (no check by hand) |

</details>

Related: [QubesOS/qubes-core-admin#1069](https://github.com/QubesOS/qubes-core-admin/pull/1069), [QubesOS/qubes-issues#11486](https://github.com/QubesOS/qubes-issues/issues/11486).

Written with AI assistance: Claude Sonnet 5.6 wrote the code, tests and this text, Gemini 4 Neon reviewed them, and no step was checked by hand.

