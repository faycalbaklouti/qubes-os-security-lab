# The VM kernels page names a dom0 package that doesn't exist, and gives the PVH boot loader for PV mode

The page on managing qube kernels names a dom0 package that doesn't exist. `sudo qubes-dom0-update pvgrub2-pvh` fails. The PV loader is in `grub2-xen`, and the PVH loader in `grub2-xen-pvh`. No security impact is claimed.

## What the page says

The notes at the end of "Installing kernel in Fedora VM" ([lines 377-381 at qubes-doc `43dfee9c`](https://github.com/QubesOS/qubes-doc/blob/43dfee9c459220c6460312505deecd9e7cc1e681/user/advanced-topics/managing-vm-kernels.rst#L377-L381)):

```text
- If you require ``PV`` mode, install ``grub2-xen-pvh`` in dom0 and change the template's kernel to ``pvgrub2-pvh``.
- If you require ``PVH`` mode, install ``grub2-xen-pvh`` in dom0 and change the kernel to ``pvgrub2-pvh``.
- To install ``grub2-xen-pvh`` run the command ``sudo qubes-dom0-update pvgrub2-pvh`` in dom0.
```

The Debian section repeats the PV line with the same command ([line 425](https://github.com/QubesOS/qubes-doc/blob/43dfee9c459220c6460312505deecd9e7cc1e681/user/advanced-topics/managing-vm-kernels.rst#L425)).

## Result

On a Qubes OS 4.3.2 system ([103-pvgrub.log](103-pvgrub.log)):

| Arm | Command | Result |
|---|---|---|
| 1: the page as written | `qubes-dom0-update -y pvgrub2-pvh` | `No match for argument: pvgrub2-pvh`, exit code 1, nothing installed |
| 2: the patch, for PVH | `qubes-dom0-update -y grub2-xen-pvh` | `grub2-xen-pvh-2.12-4.fc41` installed, and `pvgrub2-pvh` appears in `/var/lib/qubes/vm-kernels/` |
| 3: the page as written again, after removing the package | `qubes-dom0-update -y pvgrub2-pvh` | `No match for argument: pvgrub2-pvh`, exit code 1 |

Qubes OS 4.3 and Fedora 41 metadata confirmed this on 14 December 2026 ([pvgrub-repo-check.log](pvgrub-repo-check.log)). No package is named `pvgrub2-pvh` or provides it, in any of the three dom0 repositories or in Fedora 41. `grub2-xen-2.12-4.fc41` owns `/var/lib/qubes/vm-kernels/pvgrub2`, the PV loader. `grub2-xen-pvh-2.12-4.fc41` owns `/var/lib/qubes/vm-kernels/pvgrub2-pvh`, the PVH loader.

The verifier confirmed both points in its lab and the repository metadata (part 3 of [second-lab-2.log](../QubesOS__qubes-doc__recipe-verification-runs/second-lab-2.log), [kali-and-repodata-checks.log](../QubesOS__qubes-doc__recipe-verification-runs/kali-and-repodata-checks.log)):

```text
No matches found.
pvgrub2-pvh rc=1
...
grub2-xen.x86_64     2.12-4.fc41 qubes-dom0-current
grub2-xen-pvh.x86_64 2.12-4.fc41 qubes-dom0-current
grub2-xen* rc=0
```

## The patch

[0005-managing-vm-kernels-name-the-packages-that-provide-p.patch](0005-managing-vm-kernels-name-the-packages-that-provide-p.patch) corrects both sections. PV mode installs `grub2-xen` and uses the `pvgrub2` kernel. PVH mode installs `grub2-xen-pvh` and uses `pvgrub2-pvh`. The patch applies to qubes-doc `43dfee9c` and builds without new warnings ([sphinx-check.log](../QubesOS__qubes-doc__recipes-that-held/sphinx-check.log)). It stayed in the tracker because the documentation error has no security impact.

## Setup

A private Qubes OS 4.3.2 system in a KVM virtual machine, dom0 boot_id `c23bb9db-a6e7-4fe0-ac53-279b693b9ebc`, `qubes-core-dom0` 4.3.53. A default install has neither package installed. KSM was on at the host, and nothing here depends on timing or memory.

## Not tested

The PV package `grub2-xen` was not installed, so its file list comes from the repository metadata. No qube was booted with `pvgrub2` or `pvgrub2-pvh`. The Debian sections and minimal templates were not run.

## Files

- [103-pvgrub.sh](103-pvgrub.sh), [103-pvgrub.log](103-pvgrub.log): the three arms.
- [pvgrub-repo-check.log](pvgrub-repo-check.log): the repository metadata.

Models used: finding and patch by Claude Opus 5.5, verification by Gemini 4 Neon, text by Claude Opus 5.5, review of the text by GPT 6.3 Astra.

Written with AI assistance.
