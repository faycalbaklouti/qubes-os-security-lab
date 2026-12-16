A paranoid mode restore aborts and restores nothing if a qube's template is missing from both the backup and the system. `--ignore-missing` and `--skip-broken` don't help. Before the restore applies either option, it reads `default_template`, or `default_dispvm` for a named disposable. The policy refuses that read in the restore disposable, and the restore fails with "Failed to access 'default_template' property".  For example, a new installation may have different template names.

Allow the restore disposable to read `default_template` and `default_dispvm` from dom0. It can already list every qube. These reads only identify the defaults. With `--ignore-missing`, the qube gets the default template. `--skip-broken` skips that qube and restores the rest.

 The restore still skips a named disposable with a missing disposable template because the policy forbids creating disposables, but restores the rest.

 Only the policy commit cherry-picks onto `release4.3`: its test helper doesn't pass restore options.

[collapsed: Testing and verification]

[collapsed: Signed 4.3.53, --ignore-missing]

[collapsed: 4.3.53 rebuilt with the two rules, same command]

Fixes QubesOS/qubes-issues#8481

Written with AI assistance: a user reported the bug, and AI models wrote the patch and this text and ran the tests on Qubes OS 4.3.2 test systems, with no check by hand.
