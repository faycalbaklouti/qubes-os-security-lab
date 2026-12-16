# qubes-gui-daemon#195, revision: the SELinux module in dom0

Every dom0 install or update of the GUI daemon's SELinux package prints an error and leaves the module out of the policy store. The error is `Failed to resolve typeattributeset statement`. With the revision (commit `cb31a8c2`) the module installs. Where `qubes-misc` is loaded, the resulting policy is the same as with `main`.

| dom0 `rpm -Uvh` of `qubes-gui-daemon-selinux` | install output | module in the store |
|---|---|---|
| official 4.3.20 | `Failed to resolve typeattributeset statement`, `semodule:  Failed!` | no |
| built from `main` (4d8c2519) | the same | no |
| built from this branch | no error | yes |
| built from `main` again, after removing the module | the same error | no |

## The same policy

The revision writes the five rules in a plain `optional { require { } }` block. The first head of the PR (987b810b) used the `optional_policy` and `gen_require` macros instead. Both compile to the same module, with the same 25-line CIL (sha256 `153b6ebf89a64b6f...`). So the earlier test of that head in an SELinux-enforcing Fedora 44 qube applies to the revision too ([earlier proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c2ab57bd89461159d7f2d9ecc1aad4f1a0e2312e/proofs/QubesOS__qubes-gui-daemon__195/README.md)).

In a Fedora 41 policy store with `qubes-misc`, the binary policy is identical with the module from `main` and with the module from the revision. `sesearch` shows the same five type transitions for `xserver_t` in both. Without `qubes-misc`, as in dom0, the module from `main` fails to load and the module from the revision loads.

## How it was run

1. The dom0 RPMs were built from `rpm_spec/gui-daemon.spec.in` in a Fedora 41 container with the Qubes R4.3 repositories, from `main` 4d8c2519 and from this branch.
2. Each SELinux package was installed in dom0 with `rpm -Uvh`, so that its install script runs semodule. After each install, `semodule -l` showed whether the module is in the store.
3. `%post` installs the module at priority 200. So before `main` went in again, `semodule -X 200 -r qubes-gui-daemon` removed it.
4. With the packages of the revision installed, a text copied in one throwaway qube arrived in another (Ctrl+Shift+C, Ctrl+Shift+V).
5. At the end the official 4.3.20 RPMs went back (the header hashes match), and `rpm -V` was clean. The store held no `qubes-gui-daemon` module, as at the start.
6. The policy comparison ran in a throwaway Fedora 41 container with `selinux-policy-targeted` 41.47. The warning `rename ... Invalid cross-device link` in its output comes from the file system of the container.

The full console output is in [traces.md](traces.md).

## Environment

Qubes OS 4.3.2 in a KVM virtual machine, with Xen 4.19.6 and the dom0 kernel `6.18.64-1.qubes.fc41`. SELinux is disabled in dom0, as shipped. The other dom0 packages were not re-checked against `current` and `security-testing` for this run.

## Not covered

A full running `sys-gui` qube.

Models used: patch by Claude Opus 5.5, test runs by Claude Opus 5.5, text by Claude Opus 5.5.
