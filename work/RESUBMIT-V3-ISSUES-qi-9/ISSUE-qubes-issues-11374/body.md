### Qubes OS release

R4.4 development: qubes-core-dom0 4.4.1 built from qubes-core-admin main (d6f47cb4), tested on an R4.3.2 dom0. R4.3 is not affected.

### Brief summary

A qube that asks for a feature value gets it even when it adds an unknown option. The Admin API calls `admin.vm.feature.CheckWithTemplate` and `admin.vm.feature.CheckWithTemplateAndAdminVM` silently ignore unknown options after the feature name. Only `+deferred` is valid. Even `+feature+deferred+x` and `+feature+` (trailing plus) return the feature value. This affects management qubes and dom0 tools using these calls.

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
- Fix: QubesOS/qubes-core-admin#1017 (open) rejects unknown options with `ProtocolError("Invalid feature option")`.
- Limitation: I tested only `CheckWithTemplate` live. I expect the same behavior from `CheckWithTemplateAndAdminVM` because both use the same parser.
- Proof (bare-metal 4.3.2 dom0, main before the fix and the PR after): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/aaf9a9ed5c59e68d9af139408155b97bbd3bdddb/proofs/QubesOS__qubes-core-admin__1017/README.md

<details><summary>Admin API answers with main, before the fix</summary>

The log separates response fields with `|`.

```
[before] test-mgmt -> test-a admin.vm.feature.CheckWithTemplate+test-feat => rc=0 out=0|on-vm err=
[before] test-mgmt -> test-a admin.vm.feature.CheckWithTemplate+test-feat+bogus => rc=0 out=0|on-vm err=
```

</details>

Written with AI assistance: AI models found the bug, ran the steps on a Qubes OS 4.3.2 dom0 with qubes-core-dom0 built from main and wrote this text; no person re-ran the steps by hand.
