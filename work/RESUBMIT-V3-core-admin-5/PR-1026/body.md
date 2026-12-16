A paranoid mode restore restores nothing if a qube's template is missing from both the backup and the system. Before applying `--ignore-missing` or `--skip-broken`, the restore reads `default_template`, or `default_dispvm` for a named disposable. The policy refuses that read in the restore disposable, and the restore fails with "Failed to access 'default_template' property".

Allow the restore disposable to read both properties from dom0. It can already list every qube. The reads only identify the defaults. With `--ignore-missing`, the qube gets the default template. `--skip-broken` skips that qube and restores the rest.

Policy still forbids creating disposables, so the restore skips a named disposable with a missing disposable template and restores the rest.

4.3 is affected. Only the policy commit cherry-picks onto `release4.3`, whose test helper doesn't pass restore options.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 in QEMU/KVM guests, not on hardware, with the signed `qubes-core-dom0` 4.3.53, then 4.3.53 rebuilt with this policy change, then the signed package again (full logs on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/QubesOS__qubes-core-admin__paranoid-restore-policy/README.md)). With the signed package, both options exit 1 and restore nothing, and the new integration test fails. With the change, both options work as described above, including for `default_dispvm`, and the test passes. A restore with every template present, a normal restore in dom0 and the refused reads of `default_netvm` and `clockvm` behave the same with both packages. On main I ran only lint and four unit test modules, and the existing `test_000_basic_backup` didn't finish on the test system.

</details>

<details><summary>Signed 4.3.53, --ignore-missing</summary>

```
$ qvm-backup-restore --verbose --paranoid-mode --auto-close --ignore-missing -d backup-store --passphrase-file /root/proof/pass /home/user/bk-m1/qubes-backup-2026-12-14T155426
qvm-backup-restore: error: Failed to access 'default_template' property
exit code: 1
```

</details>

<details><summary>4.3.53 rebuilt with the two rules, same command</summary>

```
qubesadmin.backup: vm=mail orig_template=oldtpl -> default_template=fedora-44-xfce
qubesadmin.backup: -> Restoring keep...
qubesadmin.backup: -> Restoring mail...
exit code: 0
```

</details>

Fixes QubesOS/qubes-issues#8481

Written with AI assistance: a user reported the bug, and AI models wrote the patch and this text and ran the tests on Qubes OS 4.3.2 test systems, with no check by hand.
