# Finding 09: managing-vm-kernels.rst: `sudo qubes-dom0-update pvgrub2-pvh` names a package that doesn't exist, and the PV notes point to the PVH boot loader

**Page:** `user/advanced-topics/managing-vm-kernels.rst` (QubesOS/qubes-doc `main` at `43dfee9c`, 2026-12-09): the notes at the end of "Installing kernel in Fedora VM" and the `Virtualization` mode list in "Installing kernel in Debian VM".
**Checked against:** the dom0 repository metadata of Qubes OS 4.3 (`yum.qubes-os.org/r4.3/{current,current-testing,security-testing}/host/fc41`) and Fedora 41 (release and updates, archive), fetched 14 Dec 2026 14:05-14:10 UTC from a Linux host (boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`); the lab dom0 (boot_id `c23bb9db-a6e7-4fe0-ac53-279b693b9ebc`, `qubes-core-dom0-4.3.53`) for what a default install has.

No security impact is claimed. It is a functional documentation bug: the install command fails, and the PV instructions name a boot loader that is built for PVH.

## What the page says

Fedora section notes:

```
- If you require ``PV`` mode, install ``grub2-xen-pvh`` in dom0 and change the template's kernel to ``pvgrub2-pvh``.
- If you require ``PVH`` mode, install ``grub2-xen-pvh`` in dom0 and change the kernel to ``pvgrub2-pvh``.
- To install ``grub2-xen-pvh`` run the command ``sudo qubes-dom0-update pvgrub2-pvh`` in dom0.
```

The Debian section repeats the PV line with the same command. Further down, the page's own Qube Manager steps say the opposite for PV: "If `Virtualization` is set to `PV` -> `Kernel` -> choose `pvgrub2`".

## What is true on 4.3

| Page | Repository metadata (`logs/pvgrub-repo-check.log`) |
|---|---|
| `sudo qubes-dom0-update pvgrub2-pvh` installs `grub2-xen-pvh` | no package is named `pvgrub2-pvh` or provides it, in any of the three Qubes 4.3 dom0 repositories or in Fedora 41: `package named 'pvgrub2-pvh': False \| any package provides 'pvgrub2-pvh': False`, Fedora 41 primary metadata `lines mentioning pvgrub2-pvh = 0` |
| PV mode: install `grub2-xen-pvh`, kernel `pvgrub2-pvh` | `grub2-xen-2.12-4.fc41` owns `/var/lib/qubes/vm-kernels/pvgrub2` (the PV loader); `grub2-xen-pvh-2.12-4.fc41` owns `/var/lib/qubes/vm-kernels/pvgrub2-pvh` (the PVH loader) |
| (default install) | neither package is installed; dom0 offers only its own kernels (`6.18.51-1.fc41`, `6.18.64-1.fc41`) (`logs/103-pvgrub.log`, section "before") |

## Live run (private nested lab, `logs/103-pvgrub.log`)

| Arm | Command | Result |
|---|---|---|
| 1: page as written | `qubes-dom0-update -y pvgrub2-pvh` | `No match for argument: pvgrub2-pvh`, rc=1, nothing installed |
| 2: patched page (PVH) | `qubes-dom0-update -y grub2-xen-pvh` | `grub2-xen-pvh-2.12-4.fc41` installed, rc=0; `pvgrub2-pvh` appears in `/var/lib/qubes/vm-kernels/` |
| 3: page as written again, after `dnf remove grub2-xen-pvh` | `qubes-dom0-update -y pvgrub2-pvh` | `No match for argument: pvgrub2-pvh`, rc=1 |

`-y` was added only to run unattended. Arm 1 took 943 s because the lab host was overloaded while the update qube refreshed its metadata. The PV package (`grub2-xen`) was not installed in the lab; its file list comes from the repository metadata above.

## Fix

Patch `patch/0005-managing-vm-kernels-name-the-packages-that-provide-p.patch` (qubes-doc branch `vm-kernels-pvgrub`, commit `590479fe`, author faycalbaklouti, unsigned), 4 insertions, 6 deletions: PV mode installs `grub2-xen` (`sudo qubes-dom0-update grub2-xen`) and uses the `pvgrub2` kernel; PVH mode installs `grub2-xen-pvh` (`sudo qubes-dom0-update grub2-xen-pvh`) and uses `pvgrub2-pvh`; the wrong command line is removed, and the Debian section gets the same package names.

## Not covered

The page's main recipe for non-minimal templates (clone, `virt_mode hvm`, `kernel ''`) was run on the shared main lab and is reported in finding 10. Not run: installing a kernel in a minimal template (`dnf install kernel qubes-kernel-vm-support grub2`, `grub2-install /dev/xvda`), the Debian sections, and booting a qube with `pvgrub2` or `pvgrub2-pvh`.

## Status

Tracker-only: functional documentation fix, no security impact (user decision 14 Dec). Duplicate check (14 Dec): a qubes-doc search for `pvgrub2-pvh` finds only closed PRs (#891, merged 2019, which wrote the Debian instructions, and #1342); qubes-issues has no report of the wrong package name (qubes-issues#5212, open, is the general "promote using in-vm kernel" issue). Open qubes-doc PR #1765 edits the same page (+38/-3, a section on building kernel modules for the dom0 kernel) but not these lines; the other open PRs (#1733, #1738, #1747, #1779, #1782, #1787, #1788) don't touch the page.

---

Lab host names, internal paths and test-qube names in this folder were replaced with neutral ones (`test-...`, `<workdir>`, `other-lab-qube`); nothing else in the logs was changed.
