Installing or upgrading `qubes-gui-daemon-selinux` in dom0 prints this error:

    Failed to resolve typeattributeset statement at .../qubes-gui-daemon/cil:5
    semodule:  Failed!

The package installs, but the policy module doesn't. The failure has no runtime effect because dom0 disables SELinux. 

Only `qubes-misc` declares the required type `qubes_var_run_t`. Its package, qubes-core-agent-selinux, isn't installed in dom0. dom0 still gets this subpackage through `Requires: (qubes-gui-daemon-selinux if selinux-policy)`, so semodule rejects the whole module there.

Move the five `filetrans_pattern` rules for this type into an `optional` block with its own `require`. The qubes-core-qubesdb policy handles the same type this way. The module then installs in dom0. 

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes QubesOS/qubes-issues#10373

Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a virtual machine, with nothing checked by hand.
