### Qubes OS release

R4.4 development: qubes-core-dom0 4.4.1 built from qubes-core-admin main (d6f47cb4), tested on an R4.3.2 dom0. R4.3 is not affected.

### Brief summary

If a qube asks for a feature value and adds an unknown option, it still gets the value. The Admin API calls `admin.vm.feature.CheckWithTemplate` and `admin.vm.feature.CheckWithTemplateAndAdminVM` accept any unknown option after the feature name. They then answer as if no option was given. These calls know only one option, `+deferred`. Yet `+feature+bogus`, `+feature+deferred+x` and `+feature+` (trailing plus) all return the feature value. So a typo in an option is silently ignored instead of reported. This affects management qubes and dom0 tools that call these methods. It started with commit c62902d2, which added `+deferred`.

### Steps to reproduce

1. In dom0: `qvm-create -l red test-a && qvm-create -l red test-mgmt && qvm-features test-a test-feat on-vm`
2. In dom0: `echo 'admin.vm.feature.CheckWithTemplate * test-mgmt test-a allow target=dom0' > /etc/qubes/policy.d/30-test.policy`
3. In test-mgmt, do the plain lookup to compare against: `qrexec-client-vm test-a admin.vm.feature.CheckWithTemplate+test-feat`
4. In test-mgmt: `qrexec-client-vm test-a admin.vm.feature.CheckWithTemplate+test-feat+bogus`

Cleanup (dom0): `rm /etc/qubes/policy.d/30-test.policy`

### Expected behavior

The call in step 4 rejects the unknown option.

### Actual behavior

The call in step 4 returns the same value as step 3 (`0`, then `on-vm`).

### Additional information

- Workaround: none needed for shipped policies.
- Cause: the code drops everything after the first `+` unless it is exactly `deferred`: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/api/admin.py#L1425-L1433
- Fix: QubesOS/qubes-core-admin#1017 (open) rejects unknown options with `ProtocolError("Invalid feature option")`.
- Limitation: I tested only `CheckWithTemplate` live. `CheckWithTemplateAndAdminVM` uses the same parsing helper, so I think it behaves the same way.
- Proof (bare-metal 4.3.2 dom0, main before the fix and the PR after): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/aaf9a9ed5c59e68d9af139408155b97bbd3bdddb/proofs/QubesOS__qubes-core-admin__1017/README.md

<details><summary>Admin API answers with main, before the fix</summary>

The log joins the fields of the answer with `|`.

```
[before] test-mgmt -> test-a admin.vm.feature.CheckWithTemplate+test-feat => rc=0 out=0|on-vm err=
[before] test-mgmt -> test-a admin.vm.feature.CheckWithTemplate+test-feat+bogus => rc=0 out=0|on-vm err=
```

</details>

Written with AI assistance: AI models found the bug, ran the steps on a Qubes OS 4.3.2 dom0 with qubes-core-dom0 built from main and wrote this text; no person re-ran the steps by hand.
