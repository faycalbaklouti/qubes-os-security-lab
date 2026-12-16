On main, `qvm-firewall <qube> del` fails with "expected payload" when only one rule remains. The rule stays. Cloning a qube with an empty rule list also fails, and restoring one from a backup reports a firewall error. Both leave the new qube with the default accept-all rule. `qvm-notes --delete` fails with the same error.

qubesd rejects empty payloads for `admin.vm.firewall.Set` and `admin.vm.notes.Set`. Clients send an empty payload to set an empty rule list or clear notes. The regression came with 0843cf91, so release4.3 is not affected.

Both methods now accept empty payloads, as `admin.vm.feature.Set` does for empty values. Non-empty payloads, permissions and the other methods don't change.

[collapsed: Testing and verification]

[collapsed: Without this change: delete the only firewall rule]

[collapsed: With this change: the same]

[collapsed: Unit tests test_587_firewall_set_empty and test_notes_set]

Fixes QubesOS/qubes-issues#11400

Written with AI assistance: AI models found the regression, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.
