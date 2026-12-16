Installing or upgrading `qubes-gui-daemon-selinux` in dom0 prints this error:

    Failed to resolve typeattributeset statement at .../qubes-gui-daemon/cil:5
    semodule:  Failed!

The package installs, but the policy module doesn't. SELinux is disabled in dom0, so the failure has no runtime effect there. Users still see the error on every update.

The module requires `qubes_var_run_t`. Only the `qubes-misc` module from qubes-core-agent-selinux declares that type, and that package isn't installed in dom0. dom0 still gets this subpackage through `Requires: (qubes-gui-daemon-selinux if selinux-policy)`, so semodule rejects the whole module there.

This change moves the five `filetrans_pattern` rules that use `qubes_var_run_t` into an `optional` block with its own `require`. The qubes-core-qubesdb policy handles the same type this way. The module then installs in dom0. Where `qubes-misc` is present, the resulting policy is unchanged.

Fixes QubesOS/qubes-issues#10373

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 in a KVM virtual machine, with SELinux disabled in dom0 as shipped. I installed each package with `rpm -Uvh` and then checked `semodule -l`, because `%post` ignores semodule's result. With the official 4.3.20 package and with a build of `main`, semodule failed and the module wasn't in the store. With this change it installed without error, and copying text from one qube to another still worked. In a Fedora 41 policy store with `qubes-misc`, the binary policy is the same with the module from `main` and with this one, and without `qubes-misc` only this one loads. I didn't test a full GUI domain such as sys-gui. Proof: PROOF_URL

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
