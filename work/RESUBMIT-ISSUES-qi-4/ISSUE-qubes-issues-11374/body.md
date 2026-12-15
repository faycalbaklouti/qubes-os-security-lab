### Qubes OS release

No release yet. The bug is in the development version of `qubes-core-admin` (4.4.1). R4.3 doesn't have the code that parses these options, which came with QubesOS/qubes-core-admin@c62902d2bb4b.

### Brief summary

Two Admin API calls return a feature's value even when an unknown option follows the feature name. The calls are `admin.vm.feature.CheckWithTemplate` and `admin.vm.feature.CheckWithTemplateAndAdminVM`. They recognize only the option `deferred` and ignore anything else after a second `+`. So `+secret+x` returns the same as `+secret`. If a custom policy denies `+secret` but allows other arguments, it will still allow `+secret+x`.

### Steps to reproduce

1. Clone `qubes-core-admin` and `qubes-core-qrexec` side by side. Check out the branch of QubesOS/qubes-core-admin#1017, which adds a test:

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

Both calls should reject an unknown option, so the test should pass. [`admin.vm.Shutdown`](https://github.com/QubesOS/qubes-core-admin/blob/a9419362d5b9acfb72f855c8037f8d7323180505/qubes/api/admin.py#L1279-L1283) already rejects options it doesn't know.

### Actual behavior

With the code from `main`, the test fails at its first unknown option. There `admin.vm.feature.CheckWithTemplate` raises no error for `test-feature+unknown`. I ran `./run-tests` in a Fedora 41 container with the test dependencies installed, with `main` at QubesOS/qubes-core-admin@a9419362. The run ended like this:

```
>               with self.assertRaises(qubes.exc.ProtocolError):
E               AssertionError: ProtocolError not raised
[...]
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_313_feature_checkwithtemplate_options
================= 1 failed, 303 deselected, 1 warning in 0.63s =================
```

This is a unit test, not a run on Qubes OS.

### Additional information

Both calls share [this option parser](https://github.com/QubesOS/qubes-core-admin/blob/a9419362d5b9acfb72f855c8037f8d7323180505/qubes/api/admin.py#L1425-L1433). QubesOS/qubes-core-admin#1017 makes it reject unknown options. The policy example above assumes a custom rule for single features, and the unit test doesn't exercise qrexec policy. The [full output of my test run](PROOF_URL) also shows the run with the fix.

Models used: finding by unknown, verification by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 and unknown, text by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Neon.

Written with AI assistance.
