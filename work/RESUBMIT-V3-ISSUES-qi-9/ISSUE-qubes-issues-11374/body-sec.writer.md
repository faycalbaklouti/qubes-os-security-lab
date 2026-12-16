### Qubes OS release

R4.4 development: qubes-core-dom0 4.4.1 built from qubes-core-admin main (d6f47cb4), tested on an R4.3.2 dom0. R4.3 is not affected.

### Brief summary

A qube that dom0's qrexec policy allows to check features of another qube, for example a management qube, can read a feature value that the policy denies it. It controls the argument of the call. A policy can deny one feature by argument, with deny rules for `+NAME` and `+NAME+deferred` before a `*` allow rule. The calling qube can still read that feature by adding any extra option, such as `+NAME+x`. That argument matches neither deny rule, the `*` rule allows it, and qubesd drops the extra option and returns the denied value.

I think this is rare. It needs a hand-written per-feature deny list with a wildcard allow, and no shipped policy has one. The effect is limited to reading one denied feature value. The caller can't write anything or run code.

On an R4.3.2 dom0 with a main build, the denied feature was refused as `+test-secret` and `+test-secret+deferred`. It was returned as `+test-secret+x`, `+test-secret+` and `+test-secret+deferred+x`, on both affected calls. With the fix the same calls failed with `ProtocolError`.

The affected calls are `admin.vm.feature.CheckWithTemplate` and `admin.vm.feature.CheckWithTemplateAndAdminVM`. They silently ignore unknown options after the feature name. Only `+deferred` is valid.

### Steps to reproduce

1. In dom0: `qvm-create -l red test-a && qvm-create -l red test-mgmt && qvm-features test-a test-feat on-vm`
2. In dom0: `echo 'admin.vm.feature.CheckWithTemplate * test-mgmt test-a allow target=dom0' > /etc/qubes/policy.d/30-test.policy`
3. In test-mgmt, run a plain lookup: `qrexec-client-vm test-a admin.vm.feature.CheckWithTemplate+test-feat`
4. In test-mgmt: `qrexec-client-vm test-a admin.vm.feature.CheckWithTemplate+test-feat+bogus`

Cleanup (dom0): `rm /etc/qubes/policy.d/30-test.policy`

### Expected behavior

Step 4 rejects the unknown option.

### Actual behavior

Steps 3 and 4 both return `0`, then `on-vm`.

### Additional information

- Workaround: none needed for shipped policies.
- Cause: the code drops everything after the first `+` unless it is exactly `deferred`: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/api/admin.py#L1425-L1433
- Fix: QubesOS/qubes-core-admin#1017 (open) rejects unknown options with `ProtocolError`.
- Policy test (per-feature deny rules, both methods, before and after the fix): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/QubesOS__qubes-core-admin__1017-r2/README.md
- Proof (bare-metal 4.3.2 dom0, main before the fix and the PR after): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/94ef341adecb128d2fc673666f5fc181a1ff067f/proofs/QubesOS__qubes-core-admin__1017/README.md

<details><summary>Admin API answers with main, before the fix</summary>

The log separates response fields with `|`.

```
[before] test-mgmt -> test-a admin.vm.feature.CheckWithTemplate+test-feat => rc=0 out=0|on-vm err=
[before] test-mgmt -> test-a admin.vm.feature.CheckWithTemplate+test-feat+bogus => rc=0 out=0|on-vm err=
```

</details>

Written with AI assistance: AI models found the bug, ran the steps on a Qubes OS 4.3.2 dom0 with qubes-core-dom0 built from main and wrote this text; no person re-ran the steps by hand.
