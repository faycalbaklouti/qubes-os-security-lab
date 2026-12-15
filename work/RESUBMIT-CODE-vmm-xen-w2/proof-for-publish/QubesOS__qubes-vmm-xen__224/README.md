# QubesOS/qubes-vmm-xen#224: libxenvchan crash when vchan server init fails

When a vchan server can't get its event channel or its first shared page, dom0's qrexec-client crashes with SIGSEGV instead of failing cleanly. This record tests the revised patch, which allocates the vchan structure zeroed. The patch was built the way it ships and installed in a Qubes OS 4.3.2 dom0, before, after and with the change reverted.

Branch tested: tree `77f198e68d9f1cc09005e096170959935f9a51c6`, one commit on `main` `9b0525df4bcc`.

## Result

| xen-libs in dom0 | grant sharing fails, MALLOC_PERTURB_=165, 3 runs | same without MALLOC_PERTURB_ | normal dom0-to-qube calls |
|---|---|---|---|
| shipped 4.19.6-7.fc41 (before) | exit 139, SIGSEGV, x3 | exit 125 x3 | 3/3 and 5 MB, twice |
| 4.19.6-7 with this patch (after) | exit 125 x3, "Failed to start data vchan server" | exit 125 x3 | 3/3 and 5 MB, twice |
| 4.19.6-7 rebuilt without it (reverted) | exit 139, SIGSEGV, x3 | exit 125 x3 | 3/3 and 5 MB, twice |

Exit 125 is qrexec-client reporting the failure, and 139 is the crash. MALLOC_PERTURB_=165 fills fresh heap memory with a pattern, as old data would in a process that has run for a while. Without it, the new structure usually comes from zeroed pages and the bug stays hidden.

## How it was run

The test machine is a Qubes OS 4.3.2 system running in a QEMU/KVM virtual machine, with KSM on at the host. KSM doesn't matter for a crash test. Its dom0 runs kernel 6.18.64-1.qubes.fc41 and Xen 4.19.6. The target is a qube named `work`, based on fedora-44-xfce, with no net qube. The system qubes were shut down for the test because it needs no network.

All packages were built with rpmbuild in a Fedora 41 container from the official xen-4.19.6-7.fc41 source RPM. That source RPM is signed with key 1c3d9b627f3fada4, and its 80 patches and config are byte-identical to release4.3 at 9a0e6ec386ae. The "after" build adds the PR's patch file unchanged, as Patch0640, because the number 0630 is taken on release4.3. The vchan library source and its header are byte-identical between this 4.19.6-7 patch stack and the 4.22.0 stack of `main`. So the code tested is the code on `main`.

Each package set replaced the installed xen, xen-hypervisor, xen-libs, xen-licenses, xen-runtime and python3-xen packages. `rpm -V xen-libs` was clean after each install.

The script `scripts/t224.sh` forces the failure for one process only. It runs `qrexec-client -d work user:true` in a private mount namespace where /dev/null covers /dev/xen/gntalloc. The grant-sharing ioctl then fails with ENOTTY. A domain that hit its gntalloc limit gets ENOSPC from the same call, on the same error path.

For normal use, the script makes three `qvm-run --pass-io work 'echo ok'` calls and pipes 5 MB through qvm-run, before and after the failing runs.

The `main` branch itself was built too. Its xen.spec.in was rendered for 4.22.0 and built with rpmbuild in the same Fedora 41 container. The source tarball came from the signed RELEASE-4.22.0 tag, checked against the repository's xen.org-key.asc. Patch 0630 applied and the build finished.

## Not covered

No Qubes OS release runs Xen 4.22 yet, so the `main` package was built but not installed. The test forced the failure for one process and didn't drive dom0 to its real gntalloc limit. Fedora and Debian qubes use their distribution's libxenvchan, and the Arch VM package doesn't apply this patch, as with patch 0602.

## Files

- `traces/`: the complete output of each arm.
- `scripts/`: the test, the package swap and both container builds.
- `build/`: the patch file as built, the spec lines, RPM hashes and build log lines.

These copies use short names for the qube and the test directory.

Models used: finding by an unrecorded model, verification by Claude Opus 5.5, patch by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

Written with AI assistance.
