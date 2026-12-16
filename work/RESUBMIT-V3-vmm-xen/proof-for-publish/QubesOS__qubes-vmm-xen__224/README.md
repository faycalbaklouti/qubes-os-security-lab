# QubesOS/qubes-vmm-xen#224: libxenvchan crash when vchan server init fails

When a vchan server can't get its event channel or its first shared page, dom0's qrexec-client crashes with SIGSEGV instead of failing cleanly. Patch 0630 allocates the vchan structure zeroed. This record shows the patch built the way it ships and installed in a Qubes OS 4.3.2 dom0, with the shipped library, with the patch, and rebuilt without it.

Branch: tree `d10102e103bb028fddddf7ed1a78cf3f88a02587`, one commit on `main` `9b0525df4bcc`.

## Result

| xen-libs in dom0 | grant sharing fails, MALLOC_PERTURB_=165, 3 runs | same without MALLOC_PERTURB_ | normal dom0-to-qube calls |
|---|---|---|---|
| shipped 4.19.6-7.fc41 (before) | exit 139, SIGSEGV, x3 | exit 125 x3 | 3/3 and 5 MB, twice |
| 4.19.6-7 with this patch (after) | exit 125 x3, "Failed to start data vchan server" | exit 125 x3 | 3/3 and 5 MB, twice |
| 4.19.6-7 rebuilt without it (reverted) | exit 139, SIGSEGV, x3 | exit 125 x3 | 3/3 and 5 MB, twice |

Exit 125 is qrexec-client reporting the failure, and 139 is the crash. MALLOC_PERTURB_=165 fills fresh heap memory with a pattern, as old data would in a process that has run for a while. Without it, the new structure usually comes from zeroed pages and the bug stays hidden.

## What was built

The runs took place on 15 Dec 2026. All packages were built with rpmbuild in a Fedora 41 container from the official xen-4.19.6-7.fc41 source RPM, signed with key 1c3d9b627f3fada4. Its 80 patches and config are byte-identical to release4.3 at 9a0e6ec386ae. The "after" build adds the patch as Patch0640, because the number 0630 is taken on release4.3.

The patch file built then (`build/0640-tools-libs-vchan-initialize-the-structure-before-err.patch`) and the one on the branch (`build/0630-libvchan-allocate-the-server-structure-zeroed.patch`) change `tools/libs/vchan/init.c` from the same blob to the same blob (`a081dd4c9a..2fedf54bcb`). Only the patch description and file name differ. The vchan library source and its header are byte-identical between the 4.19.6-7 patch stack and the 4.22.0 stack of `main`, and no other patch in either stack touches `init.c`.

The `main` branch was built too, with the same one-line change as patch 0630. Its xen.spec.in was rendered for 4.22.0 and built in the same container from the signed RELEASE-4.22.0 tag, checked against the repository's xen.org-key.asc. The patch applied and the build finished.

## How it was run

The test machine is a Qubes OS 4.3.2 system in a QEMU/KVM virtual machine, with KSM on at the host; KSM doesn't matter for a crash test. Its dom0 runs kernel 6.18.64-1.qubes.fc41 and Xen 4.19.6. The target is a qube named `work`, based on fedora-44-xfce, with no net qube.

Each package set replaced the installed xen, xen-hypervisor, xen-libs, xen-licenses, xen-runtime and python3-xen packages, and `rpm -V xen-libs` was clean after each install.

`scripts/t224.sh` forces the failure for one process only. It runs `qrexec-client -d work user:true` in a private mount namespace where /dev/null covers /dev/xen/gntalloc, so the grant-sharing ioctl fails with ENOTTY. A domain that reached its gntalloc limit gets ENOSPC from the same call, on the same error path. For normal use, the script makes three `qvm-run --pass-io work 'echo ok'` calls and pipes 5 MB through qvm-run, before and after the failing runs.

## Not covered

No Qubes OS release runs Xen 4.22 yet, so the `main` package was built but not installed. The test forced the failure for one process and didn't drive dom0 to its real gntalloc limit. Fedora and Debian qubes use their distribution's libxenvchan, and the Arch VM package doesn't apply this patch, as with patch 0602.

## Files

- `traces/`: the complete output of each arm.
- `scripts/`: the test, the package swap and both container builds.
- `build/`: both patch files, the spec lines, RPM hashes and build log lines.

These copies use short names for the qube and the test directory.
