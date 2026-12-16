An attacker who controls an interface qube keeps global write access to the Admin API in dom0 after the user lowers its global permissions in pillar. This happens when the user changes them from `rwx` to `ro` or removes the setting, then applies the state again. I showed this on Qubes OS 4.3.2 with the stock package (4.3.19-1): `sys-gui` created a qube and set a global property after the change to `ro`.

The state only appends the qube's entries to `admin-global-ro` or `admin-global-rwx`. so the `rwx` entries stay in dom0 while Salt reports success. 

reword as a shorter direct imperative sentence without the self-referential lead-in, keeping the same append-and-remove behaviour If pillar sets neither `ro` nor `rwx` (no key, another value or a disabled pillar top), both sets of entries are removed. 

the state removes only lines in the exact form it writes, whoever added them. 

If you already lowered the permission, apply the state once more after updating, with its pillar enabled.

[collapsed: Testing and verification]

[collapsed: Before: main (4.4.0 RPM), after the change from rwx to ro]

[collapsed: After: this commit (4.4.0 RPM), the same step]

[collapsed: Regression: this commit, the state applied again with the pillar unchanged]

Fixes QubesOS/qubes-issues#11416

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a virtual machine, with nothing checked by hand.
