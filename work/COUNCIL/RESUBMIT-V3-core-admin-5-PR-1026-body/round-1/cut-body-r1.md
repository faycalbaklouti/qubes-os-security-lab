A paranoid mode restore aborts and restores nothing if a qube's template is missing from both the backup and the system. `--ignore-missing` and `--skip-broken` don't help. Before the restore applies either option, it reads `default_template`, or `default_dispvm` for a named disposable. The policy refuses that read in the restore disposable, and the restore fails with "Failed to access 'default_template' property".  For example, a new installation may have different template names.

Allow the restore disposable to read `default_template` and `default_dispvm` from dom0. It can already list every qube. These reads only identify the defaults. With `--ignore-missing`, the qube gets the default template. `--skip-broken` skips that qube and restores the rest.

 The restore still skips a named disposable with a missing disposable template because the policy forbids creating disposables, but restores the rest.

 Only the policy commit cherry-picks onto `release4.3`: its test helper doesn't pass restore options.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 in QEMU/KVM guests, not on hardware: the signed `qubes-core-dom0` 4.3.53, then 4.3.53 rebuilt with this policy change, then the signed package again. With the signed package, both options exit 1 with the error and restore nothing. With the change, `--ignore-missing` restores the qube on the default template and `--skip-broken` skips it and restores the other qube. The same holds for `default_dispvm`. The new integration test fails, passes and fails again, respectively. A paranoid restore with all templates present and a normal restore in dom0 work with both packages, and the restore disposable still can't read `default_netvm`, `clockvm`, or another qube's `netvm` or notes. On main, I ran lint and unit tests only. `test_000_basic_backup` didn't finish on the test system. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f8afe7f90c7385a446299ef06538b181b363c753/proofs/QubesOS__qubes-core-admin__paranoid-restore-policy/README.md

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
