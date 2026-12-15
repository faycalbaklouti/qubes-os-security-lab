A policy rule can deny reading one feature by argument, but it doesn't match the same read with more text after the feature name. The mismatch matters only with a custom policy that denies a particular feature but allows other arguments. The shipped policy has no such rule.

`admin.vm.feature.CheckWithTemplate` and `CheckWithTemplateAndAdminVM` share one parser for their argument. The parser accepts `+deferred` after the feature name and ignores any other text there. Both methods now reject any option other than `deferred` with `ProtocolError`. To deny a feature, a policy still has to deny both `+NAME` and `+NAME+deferred`, because the deferred form reads it from the template the qube will use after its next start. Only `main` is affected. Qubes OS 4.3 doesn't have this parser.

I tested it on Qubes OS 4.3.2 with `qubes-core-dom0` built from `main`, in three runs: without the commit, with it, and without it again ([test record](PROOF_URL)). The build used an earlier `main` whose `qubes/api/admin.py` is identical to the base of this branch. The policy denied `+test-secret` and `+test-secret+deferred` and allowed the rest:

| Argument | Without the commit | With the commit |
|---|---|---|
| `test-secret` | Request refused | Request refused |
| `test-secret+x` | `secret-from-active-template` | `ProtocolError`, "Option must match: deferred" |
| `test-public+deferred` | `from-deferred-template` | `from-deferred-template` |

Both methods answered alike. The arguments `test-secret+` and `test-secret+deferred+x` got the answers of the second row. The new unit test fails without the fix and passes with it.
