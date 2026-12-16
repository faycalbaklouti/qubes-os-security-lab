# Facts: QubesOS/qubes-gui-daemon#195 (revision of 16 Dec 2026)

Title: unchanged, `selinux: make the qubes_var_run_t rules optional [bug:low]`.
Kind: bug, low. No security claim.

One commit, `selinux/qubes-gui-daemon.te`, 12 insertions, 6 deletions, a plain `optional { require { } }` block. (The PR's history is not part of the text: don't mention earlier versions.)

## Symptom (visible)

- Every dom0 install or upgrade of `qubes-gui-daemon-selinux` prints `Failed to resolve typeattributeset statement at .../qubes-gui-daemon/cil:5` and `semodule: Failed!`. The package installs, but the policy module doesn't.
- Reported by users in QubesOS/qubes-issues#10373.
- The module fails to install. SELinux is disabled in dom0, so the failure has no runtime effect there.

## Cause (visible)

- The module requires the type `qubes_var_run_t`. Only the `qubes-misc` module of qubes-core-agent-selinux declares it, and that package is installed in qubes, not in dom0. dom0 still gets this subpackage through `Requires: (qubes-gui-daemon-selinux if selinux-policy)`, and semodule rejects the whole module there.

## Change (visible)

- The five `filetrans_pattern` rules that use `qubes_var_run_t` move into an optional block with their own `require`, as the qubes-core-qubesdb policy does for the same type. This file already uses plain `require` blocks.
- The module then installs in dom0. Where `qubes-misc` is present the resulting policy is unchanged.

## Verification (Testing fold)

- dom0 run: Qubes OS 4.3.2 in a KVM virtual machine, Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, SELinux disabled in dom0 as shipped. Each `qubes-gui-daemon-selinux` package was installed with `rpm -Uvh` so that its `%post` runs semodule; after each install, `semodule -l` showed whether the module is in the store. RPM success alone proves nothing here, because `%post` ignores semodule's result.
  - official 4.3.20: the error, module in the store: 0
  - built from `main` 4d8c2519: the error, 0
  - built from this change: no error, 1
  - module removed at its install priority, then `main` again: the error, 0
- Regression with this change installed: text copied in one qube arrived in another (Ctrl+Shift+C, Ctrl+Shift+V); the target's qubes-guid kept running.
- Policy check: in a Fedora 41 policy store (selinux-policy-targeted 41.47) with `qubes-misc`, the binary policy is identical with the module from `main` and from this change, and `sesearch` shows the same five `type_transition xserver_t qubes_var_run_t:file qubes_gui_shmid_t shm.id.N` rules. Without `qubes-misc`, as in dom0, the module from `main` fails to load and this one loads.
- The build of the tested packages (labelled `rev195` in the trace) came from an earlier commit with the same tree as this commit (6b441e87). The module from this commit decompiles to the same CIL as the tested one and as the old PR head's (sha256 153b6ebf...).
- At the end the official 4.3.20 RPMs went back (`rpm -V` clean) and the store held no `qubes-gui-daemon` module, as at the start.
- Earlier test of the old PR head, same compiled module: in an SELinux-enforcing Fedora 44 qube with `qubes-misc`, both modules load with the same five rules and Xorg with shmoverride.so creates `/run/qubes/shm.id.4` with 0 AVC denials; the file got the label `qubes_var_run_t` with either module and without one, so that run shows the rules are present, not that they take effect.
- Not tested: a full running GUI domain such as sys-gui.
- Proof: PROOF_URL; the earlier proof of the old head: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c2ab57bd89461159d7f2d9ecc1aad4f1a0e2312e/proofs/QubesOS__qubes-gui-daemon__195/README.md

## Decisive lines (trace folds)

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

## References

- Fixes QubesOS/qubes-issues#10373
