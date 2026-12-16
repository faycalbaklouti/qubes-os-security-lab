A paranoid mode restore restores nothing if a qube's template is missing from both the backup and the system. Before applying `--ignore-missing` or `--skip-broken`, the restore reads `default_template`, or `default_dispvm` for a named disposable. The policy refuses that read in the restore disposable, and the restore fails with "Failed to access 'default_template' property".

Allow the restore disposable to read both properties from dom0. It can already list every qube; the reads only identify the defaults. With `--ignore-missing`, the qube gets the default template. `--skip-broken` skips that qube and restores the rest.

Policy still forbids creating disposables, so the restore skips a named disposable with a missing disposable template and restores the rest.

4.3 is affected. Only the policy commit cherry-picks onto `release4.3`, whose test helper doesn't pass restore options.

[collapsed: Testing and verification]

[collapsed: Signed 4.3.53, --ignore-missing]

[collapsed: 4.3.53 rebuilt with the two rules, same command]

Fixes QubesOS/qubes-issues#8481

Written with AI assistance: a user reported the bug, and AI models wrote the patch and this text and ran the tests on Qubes OS 4.3.2 test systems, with no check by hand.
