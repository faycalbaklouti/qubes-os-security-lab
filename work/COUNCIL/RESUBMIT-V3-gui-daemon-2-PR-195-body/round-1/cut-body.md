Installing or upgrading `qubes-gui-daemon-selinux` in dom0 prints this error:

    Failed to resolve typeattributeset statement at .../qubes-gui-daemon/cil:5
    semodule:  Failed!

The package installs, but the policy module doesn't. The failure has no runtime effect because dom0 disables SELinux. 

Only `qubes-misc` declares the required type `qubes_var_run_t`. Its package, qubes-core-agent-selinux, isn't installed in dom0. dom0 still gets this subpackage through `Requires: (qubes-gui-daemon-selinux if selinux-policy)`, so semodule rejects the whole module there.

Move the five `filetrans_pattern` rules for this type into an `optional` block with its own `require`. The qubes-core-qubesdb policy handles the same type this way. The module then installs in dom0. 

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 under KVM with SELinux disabled in dom0 as shipped. I installed each package with `rpm -Uvh` and then checked `semodule -l`, because `%post` ignores semodule's result. With both the official 4.3.20 package and a build of `main`, semodule failed and the module was absent from the store. With this change it installed without error, and copying text from one qube to another still worked. In a Fedora 41 policy store with `qubes-misc`, both builds produced identical binary policies. Without `qubes-misc`, only the patched module loaded. I didn't test a full GUI domain such as sys-gui. Proof: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

Install in dom0, `main`:
```
   Failed to resolve typeattributeset statement at /var/lib/selinux/targeted/tmp/modules/200/qubes-gui-daemon/cil:5
   Failed to resolve AST
   semodule:  Failed!
   qubes-gui-daemon module in the SELinux store: 0
```
Install in dom0, this change:
```
   Updating / installing...
   qubes-gui-daemon module in the SELinux store: 1
```
Policy with qubes-misc (Fedora 41 store):
```
-- binary policy with qubes-misc: main vs revision: identical; PR head vs revision: identical
```

</details>

Fixes QubesOS/qubes-issues#10373

Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a virtual machine, with nothing checked by hand.
