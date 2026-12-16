Salt dry runs set qube properties or assign PCI devices despite reporting only predicted changes. Both `qvm.prefs` and `qvm.devices` report `Result: None`.

With `test=True`, both states now report predicted changes but skip the qubesadmin calls that set or reset properties or assign or unassign devices. 

The issue's direct module call (`qubesctl qvm.prefs ... test=true`) still ignores `test=true`. `tests/tests-salt-call` already notes that direct module calls don't support test mode. Supporting it would require changing how all `qvm.*` functions handle arguments.

[collapsed: Testing and verification]

[collapsed: Stock 4.3.8-1]

[collapsed: Patched]

[collapsed: Stock reinstalled]

Related to QubesOS/qubes-issues#9279

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on a Qubes OS 4.3.2 test system, with nothing checked by hand.
