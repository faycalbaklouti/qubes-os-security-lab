An attacker controlling an interface qube keeps global write access to the Admin API in dom0 after the user lowers its global permissions in pillar. The user switches from `rwx` to `ro` or removes the setting, then reapplies the state. On Qubes OS 4.3.2 with the stock package (4.3.19-1), `sys-gui` created a qube and set a global property after the change to `ro`.

The state only appends the qube's entries to `admin-global-ro` or `admin-global-rwx`.

The state now appends the entries for the configured value and removes the qube's entries from the other file. If pillar sets neither `ro` nor `rwx` (no key, another value or a disabled pillar top), the state removes both sets.

The state removes only lines in the exact form it writes, whoever added them.

[collapsed: Testing and verification]

[collapsed: Before: main (4.4.0 RPM), after the change from rwx to ro]

[collapsed: After: this commit (4.4.0 RPM), the same step]

[collapsed: Regression: this commit, state reapplied with unchanged pillar]

Fixes QubesOS/qubes-issues#11416

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a virtual machine, with nothing checked by hand.
