# qubes-issues#11383: backup restore tests of the earlier qubes-core-admin-client#545

Backup verification reports success for a backup that lacks a qube's private volume, as long as another file of that qube is still in it ([QubesOS/qubes-issues#11383](https://github.com/QubesOS/qubes-issues/issues/11383)). The unit and regression tests ran in a container against earlier versions of the fix in [QubesOS/qubes-core-admin-client#545](https://github.com/QubesOS/qubes-core-admin-client/pull/545). At that time #545 also bounded the scrypt parameters and the size of `qubes.xml`, and it made a restore fail when an archive doesn't extract. The tests cover those parts too.

The bare-metal run of the PR (hand-ported to 4.3.36) is section 6 of the run report in [trace 66](../../traces/66-baremetal-open-prs-live-verify-2026-12-12.txt).

As of 18 December 2026 the issue is open. On 16 December #545 was narrowed to one fix, for [QubesOS/qubes-issues#11402](https://github.com/QubesOS/qubes-issues/issues/11402) ([record](../QubesOS__qubes-core-admin-client__545-rework/README.md)). So #545 no longer has the missing-volume check for #11383. The issue's steps were run as written on 14 December 2026 ([record](../QubesOS__qubes-issues__11383-steps-20261214/README.md)).

## Result

The regression tests of the second version:

| Run | Result |
|---|---|
| base | 7 failed, 5 passed |
| second version of the fix | 12 passed |

On the base, the four tests of the missing-volume check stop with a `TypeError` or an `AttributeError`, because they call the interface that the fix adds. One of them is `test_omitted_volume_is_detected`:

```text
E       TypeError: BackupRestore._restore_vm_data() got an unexpected keyword argument 'required_archives'
```

The base run shows only that the check is missing. Running the issue's steps showed how the base handles such a backup.

The tests of the first version cover the scrypt and `qubes.xml` bounds:

| Run | Result |
|---|---|
| before the fix | 2 failed, 2 passed |
| with the fix | 4 passed |

The two that fail before the fix are `test_unauthenticated_scrypt_parameters_are_rejected_before_kdf` and `test_qubes_xml_size_limit_is_enforced`.

## Files

The files retain the test run's original contents and scratch paths. Only lab host names, addresses and instance IDs would have been replaced.

- [`backup-prefix.log`](backup-prefix.log), 2911 bytes: the first version's tests, before the fix
- [`backup-postfix.log`](backup-postfix.log), 98 bytes: the same tests with the fix
- [`v2-regression-base.log`](v2-regression-base.log), 15424 bytes: the regression tests of the second version, on the base
- [`v2-regression-v2.log`](v2-regression-v2.log), 590 bytes: the same tests with the second version
- [`scrypt-param-probe.log`](scrypt-param-probe.log), 916 bytes: how scrypt handles crafted and real header parameters, with and without `-f`

Written with AI assistance: AI agents ran these tests, Claude Opus 5.5 rewrote this page on 18 December 2026 and GPT 6.3 Astra reviewed the rewrite, with nothing checked by hand.
