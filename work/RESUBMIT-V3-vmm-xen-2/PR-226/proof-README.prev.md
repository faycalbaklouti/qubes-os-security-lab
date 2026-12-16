# QubesOS/qubes-vmm-xen#226: domctl lock leak after a failed domain creation

On R4.3, a domain creation that fails because of an explicit domain ID or because Xen ran out of domain IDs leaves Xen's domctl lock held. Every later toolstack call that needs the lock hangs, `qvm-start` included, until dom0 reboots. This record tests the revised commit, which leaves through the normal unlock path on those errors. The commit was built the way it ships and booted in a Qubes OS 4.3.2 dom0, before, after and with the change reverted.

Branch tested: tree `4e0ce03140b6cd7158336905a6c688f6b7093753`, one commit on release4.3 `b65c59ed05bc` (4.19.6-8).

release4.3 has since moved to 4.19.6-9 (`60777e871b5a`). That release only adds the XSA-552 patches 0513 and 0514, which don't touch `xen/common/domctl.c`, and the branch merges into it without conflicts. The 4.19.6-9 merge itself wasn't built or booted.

## Result

| Hypervisor booted in dom0 | explicit domain ID, then a locked createdomain | 32,752nd createdomain on a fresh boot, then a locked createdomain | `qvm-start` after the explicit trigger |
|---|---|---|---|
| shipped xen-hypervisor-4.19.6-7.fc41 (before) | -22, then no return in 20 s | -12, then no return in 20 s | not run |
| release4.3 at b65c59ed, rebuilt (reverted) | -22, then no return in 20 s | -12, then no return in 20 s | not started after 120 s |
| release4.3 at b65c59ed with this commit (after) | -22, then create 0 and destroy 0 | -12, then -12 again at once | the qube starts |

"No return in 20 s" means the domctl lock is leaked. Each trigger ran on a fresh dom0 boot. A test qube went through create, start, `qvm-run`, shutdown and removal on the reverted build before its trigger, and on the fixed build after its trigger.

The same tests on the PR's old base, 4.19.6-7 rebuilt with and without the commit, give the same results (`traces/run-after7-*`, `traces/run-reverted7-*`). In the after7 run the exhaustion came in the same boot as the other tests, so it failed at the 32,750th creation.

## How it was run

The test machine is a Qubes OS 4.3.2 system running in a QEMU/KVM virtual machine, with KSM on at the host. KSM doesn't matter here: the only timing is the probe's 20-second wait. Its dom0 runs kernel 6.18.64-1.qubes.fc41. The system qubes were shut down for the test because it needs no network.

The probe `scripts/domctl-probe.c` issues domctls through /dev/xen/privcmd. In "explicit" mode it asks for domain ID 5. In "exhaust" mode it creates and destroys domains until creation fails. Then a child process tries a locked XEN_DOMCTL_createdomain, and the probe waits 20 seconds for it to return. Pass means the call returns. Fail means it doesn't, because the lock is still held. The probe also reads dom0's domain info first, which doesn't take the lock and works in every run.

The 4.19.6-7 packages were built with rpmbuild in a Fedora 41 container from the official xen-4.19.6-7.fc41 source RPM. That source RPM is signed with key 1c3d9b627f3fada4, and its 80 patches and config are byte-identical to release4.3 at 9a0e6ec386ae. The fixed build replaces patch 1011 with the branch's version.

The 4.19.6-8 packages come from release4.3 at b65c59ed, built as is and with the commit merged. The merged tree is the branch's tree. These builds use the same source tarball and a spec rendered from xen.spec.in the same way as the official 4.19.6-7 spec.

Each set replaced the installed xen, xen-hypervisor, xen-libs, xen-licenses, xen-runtime and python3-xen packages. `rpm -V xen-hypervisor` was clean on every boot. The shipped hypervisor ran on the first two boots, before any package was replaced.

After a leaked lock, dom0 can't stop its qubes, so the next boot came from a sysrq reboot after `sync`.

## Not covered

No bare-metal machine was booted on the changed hypervisor. The 32,752 creations came from the probe, not from qubes started through qubesd. The -EEXIST path, which needs a domain ID that is already in use, is changed the same way but wasn't exercised. The sequential allocation never hands out such an ID.

## Files

- `traces/`: the complete output of each run.
- `scripts/`: the probe and its hash, the test scripts, the package swap and both container builds.
- `build/`: the patch file as built, the release4.3 commits built, RPM hashes and build log lines.

In `traces/run-after8-qvm-start.log`, `test-qube2` already existed. The reverted boot created it, and its start hung there. These copies use short names for the test directory.

Written with AI assistance: AI models found the bug, wrote the patch and this record, and ran the builds and tests, with no step checked by hand.
