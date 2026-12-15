### Qubes OS release

No release yet: the bug is only on `main` of `qubes-core-admin` (version 4.4.1). R4.3 doesn't have the option code, which came with QubesOS/qubes-core-admin@c62902d2bb4b.

### Brief summary

Two Admin API calls return a feature's value even when an unknown option follows the feature name. The calls are `admin.vm.feature.CheckWithTemplate` and `admin.vm.feature.CheckWithTemplateAndAdminVM`. They recognize only the option `deferred` and ignore anything else after a second `+`. So `+secret+x` returns the same as `+secret`. A policy that denies the second form but allows other arguments will still allow the first.

### Steps to reproduce

1. Clone `qubes-core-admin` and `qubes-core-qrexec` side by side, and check out the fix branch, which adds a test:

   ```sh
   git clone https://github.com/QubesOS/qubes-core-admin
   git clone https://github.com/QubesOS/qubes-core-qrexec
   cd qubes-core-admin
   git fetch origin pull/1017/head && git checkout FETCH_HEAD
   ```

2. Put back the code from `main` and run the test:

   ```sh
   git checkout origin/main -- qubes/api/admin.py
   ./run-tests qubes/tests/api_admin.py -k test_313_feature_checkwithtemplate_options
   ```

### Expected behavior

Both calls reject an unknown option, so the test passes. [`admin.vm.Shutdown`](https://github.com/QubesOS/qubes-core-admin/blob/a9419362d5b9acfb72f855c8037f8d7323180505/qubes/api/admin.py#L1279-L1283) already rejects options it doesn't know.

### Actual behavior

With the code from `main`, the calls raise no error for an unknown option, and the test fails. I ran the steps in a Fedora 41 container, with the fix branch at fc22566c and `main` at a9419362. The run ended like this:

```
>               with self.assertRaises(qubes.exc.ProtocolError):
E               AssertionError: ProtocolError not raised
[...]
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_313_feature_checkwithtemplate_options
================= 1 failed, 303 deselected, 1 warning in 0.63s =================
```

This is a unit test, not a run on Qubes OS.

### Additional information

Both calls share [this option parser](https://github.com/QubesOS/qubes-core-admin/blob/a9419362d5b9acfb72f855c8037f8d7323180505/qubes/api/admin.py#L1425-L1433). QubesOS/qubes-core-admin#1017 makes it reject unknown options. The shipped policy has no rule that denies a single feature, so only a custom policy of that kind is affected. The whole output of my test run is in [this folder](PROOF_URL).

Models used: finding by unknown, verification by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 and unknown, text by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Neon.

Written with AI assistance.
