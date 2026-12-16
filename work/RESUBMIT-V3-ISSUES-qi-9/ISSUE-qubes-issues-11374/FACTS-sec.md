Edit of our own open issue QubesOS/qubes-issues#11374 after a priority re-judge changed its tag from [bug:low] to [sec:low]. The issue and its fix PR QubesOS/qubes-core-admin#1017 share one tag.

What to change, and nothing else:
- The title becomes exactly: admin.vm.feature.CheckWithTemplate silently ignores unknown +options suffixes [sec:low]
- The Brief summary opens with the four security grounds below, in plain sentences, before any code name. The rest of the Brief summary may stay as posted or shrink so that nothing repeats.
- Additional information gets one more line: the proof page of the policy test (link below).
- Every other line stays exactly as in the posted body below: release line, steps, cleanup, Expected, Actual, the other Additional information lines, the fold and the last line.
- No model names, no @mentions, no lab or host names. Six template headings exactly as posted.

Security grounds (each must stay true to the proof page of the policy test):
- Attacker: a qube that dom0's qrexec policy allows to call admin.vm.feature.CheckWithTemplate or admin.vm.feature.CheckWithTemplateAndAdminVM on a target qube, for example a management qube. It controls the argument of the call.
- Boundary: dom0's qrexec policy for the Admin API. A policy can deny one feature by argument (a "+NAME" deny rule, and "+NAME+deferred" deny, before a "*" allow rule). The calling qube can still read that denied feature's value by adding any extra option, for example "+NAME+x": that argument doesn't match the deny rules, the "*" rule allows it, and qubesd drops the extra option and returns the denied value.
- Precondition and how common it is: rare. No shipped policy denies single features of these methods, so it needs a hand-written per-feature deny list with a wildcard allow. The code exists only on qubes-core-admin main (R4.4 development); R4.3 is not affected.
- What was shown: on a Qubes OS 4.3.2 dom0 with qubes-core-dom0 built from main (d6f47cb4), "+test-secret" and "+test-secret+deferred" were refused, while "+test-secret+x", "+test-secret+" and "+test-secret+deferred+x" returned the denied value, on both methods. With the fix from QubesOS/qubes-core-admin#1017 the same calls failed with ProtocolError.
- The effect is a read of one feature value the policy denies; no write and no code execution.

Proof page of the policy test (14 Dec 2026, both methods, before and after the fix):
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/QubesOS__qubes-core-admin__1017-r2/README.md

The body as posted now (keep every line not named above):

````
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
- Proof (bare-metal 4.3.2 dom0, main before the fix and the PR after): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/94ef341adecb128d2fc673666f5fc181a1ff067f/proofs/QubesOS__qubes-core-admin__1017/README.md

<details><summary>Admin API answers with main, before the fix</summary>

The log separates response fields with `|`.

```
[before] test-mgmt -> test-a admin.vm.feature.CheckWithTemplate+test-feat => rc=0 out=0|on-vm err=
[before] test-mgmt -> test-a admin.vm.feature.CheckWithTemplate+test-feat+bogus => rc=0 out=0|on-vm err=
```

</details>

Written with AI assistance: AI models found the bug, ran the steps on a Qubes OS 4.3.2 dom0 with qubes-core-dom0 built from main and wrote this text; no person re-ran the steps by hand.
````

Facts that require changing two posted lines (the policy test supersedes them):
- The "Limitation" line is no longer true: the policy test ran both methods live. Replace it with nothing, or with the proof line for the policy test.
- The posted "Fix" line quotes the error text `ProtocolError("Invalid feature option")`. The revised PR's error text, as the policy test shows it, is "Option must match: deferred". Say ProtocolError without quoting the old message.
