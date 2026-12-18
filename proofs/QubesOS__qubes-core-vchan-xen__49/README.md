# qubes-core-vchan-xen#49, earlier version: qubes ran with restricted privcmd and still noticed a dead peer

With the earlier version of the PR and a kernel that has the proposed event-channel status ioctl, qubes ran with restricted privcmd and their agents held no privcmd descriptor. The ioctl is `IOCTL_EVTCHN_STATUS`. A vchan caller still noticed a killed peer after 10 s, as today. On today's kernels with the default settings, nothing changed. With restricted privcmd but no ioctl, qubes booted but didn't notice a peer that was destroyed without closing the vchan, so that combination should not be shipped.

The tests ran on bare-metal Qubes OS 4.3.2. The raw output is in [`run.log`](run.log) and, for the second kernel variant, [`run-kernel-variant2.log`](run-kernel-variant2.log).

Pull request: [QubesOS/qubes-core-vchan-xen#49](https://github.com/QubesOS/qubes-core-vchan-xen/pull/49), open on 18 December 2026. This page covers an earlier head, `50573168` ("vchan: use IOCTL_EVTCHN_STATUS for peer checks in VMs", [`source-head.txt`](source-head.txt)). The pull request was later revised on top of upstream `main` `866285a`. Its head is now `69b83b52` ("Defer opening libxenctrl outside dom0"), and the revision has its own record: [QubesOS__qubes-core-vchan-xen__49-rev-866285a](../QubesOS__qubes-core-vchan-xen__49-rev-866285a/README.md).

## Result

Each case used one qube, checked as described under [What was run](#what-was-run). "restricted" means the kernel command line without `xen_privcmd.unrestricted`.

| Case | libvchan / kernel | privcmd |
|---|---|---|
| v49-1 | stock / stock | unrestricted (today's default) |
| v49-2 | stock / with ioctl | restricted |
| v49-3 | PR / with ioctl | restricted |
| v49-4 | PR / stock (no ioctl) | restricted |
| v49-5 | PR / stock (no ioctl) | unrestricted |
| v49-6 | PR / with ioctl | unrestricted |

| Case | Boots | privcmd held by agents | Caller after the peer is killed |
|---|---|---|---|
| v49-1 | yes | yes (4 fds each) | exits after 10 s |
| v49-2 | **no** | n/a | n/a |
| v49-3 | yes | **none** | exits after 10 s |
| v49-4 | yes | yes, lazily | **still waiting at 60 s** |
| v49-5 | yes | yes | exits after 10 s |
| v49-6 | yes | none | exits after 11 s |

In case v49-2, `qubes-sysinit` hangs and `qvm-start` fails after 60 s (`Cannot connect to qrexec agent`). In case v49-4, the agents open privcmd lazily and their hypercalls are blocked, and the caller keeps waiting: that is the documented fallback, ring flags only. Every caller that exits prints `vchan connection closed early`.

In every qube that booted, the normal call after the peer restart, the 3 MB call from the peer into the qube, and 5 dom0 -> qube calls worked.

From `run.log`, the peer-death check of case v49-3 and then of case v49-4. Both run the PR with restricted privcmd, and only v49-3 has the ioctl:

```text
caller exit=255 after 10 s (124 = still waiting at 60 s)
  out: 2026-12-12 10:17:07.080 qrexec-client-vm[878]: process_io.c:251:qrexec_process_io: vchan connection closed early (fds: 1 -1 -1, status: -1 -1)
[...]
caller exit=124 after 60 s (124 = still waiting at 60 s)
```

## The kernel side

No Linux kernel has `IOCTL_EVTCHN_STATUS` today: an unknown `/dev/xen/evtchn` ioctl returns `ENOSYS`. The test added the ioctl to the `xen-evtchn` module of the Qubes VM kernel.

- [`xen-evtchn-add-IOCTL_EVTCHN_STATUS.patch`](xen-evtchn-add-IOCTL_EVTCHN_STATUS.patch) is the kernel change, against `drivers/xen/evtchn.c` and `include/uapi/xen/evtchn.h` of Linux 6.18.64 (the same files as mainline). It passes `{dom, port}` to `EVTCHNOP_status` and returns the status. A descriptor restricted with `IOCTL_EVTCHN_RESTRICT_DOMID` may only ask about `DOMID_SELF` and its restricted domain. The ABI (`'E'`, 8, `{unsigned dom, port, status}`) is the one the PR defines.
- The module was built out of tree with the same compiler as the kernel (GCC 14.3.1, `kernel-devel-6.18.64-1.qubes.fc41`). It went into a copy of the VM kernel directory (`/var/lib/qubes/vm-kernels/6.18.64-1.fc41-l3evtchn`, everything else identical). Qubes using it log `loading out-of-tree module taints kernel` and show taint `OE`, which proves the patched module is the one loaded.
- "restricted" means the kernel command line without `xen_privcmd.unrestricted` (a copy of `default-kernelopts-common.txt` without that word). The kernel then logs `xen_privcmd: No target domain found, blocking all hypercalls`, which is the setting [QubesOS/qubes-issues#9717](https://github.com/QubesOS/qubes-issues/issues/9717) wants for qubes.

## What was run

The script is [`t49.sh`](t49.sh), its raw output is `run.log`, and the console excerpts are `v49-*-console-excerpt.txt`. Each qube was started, read `/name` from QubesDB, and had its GUI agent checked. The script then listed the `/dev/xen` devices that `qrexec-agent`, `qubesdb-daemon` and `qubes-gui` hold open.

For the peer-death check, the qube calls `test.L3Hold`, a 40 s service, in another qube. dom0 runs `qvm-kill` on that qube after 6 s. After the peer restarted, the script made a normal call, a 3 MB call in the other direction (this qube as the vchan client), and 5 dom0 -> qube calls.

## Second kernel variant

The audit already had a kernel patch for this ioctl, written for QubesOS/qubes-issues#9717 ([`xen-evtchn-add-IOCTL_EVTCHN_STATUS-variant2.patch`](xen-evtchn-add-IOCTL_EVTCHN_STATUS-variant2.patch) here). It is stricter than the one above:

- `DOMID_SELF` queries only work for ports bound to the same file descriptor.
- A query about another domain must use port `~0U`, and Xen's `EINVAL` for that probe is returned as success (status closed).
- It also requires `CAP_SYS_ADMIN` for `IOCTL_EVTCHN_BIND_STATIC` and hardens `bind_evtchn_to_irq_chip()` in `events_base.c`.

`events_base.c` is built into the kernel, so only the `drivers/xen/evtchn.c` and uapi header parts of this patch could go into the module, and the `events_base.c` hunk was not tested. The module was built the same way (`xen-evtchn.ko` SHA-256 `1ab81efb...`). The cases that depend on the kernel were rerun with it ([`run-kernel-variant2.log`](run-kernel-variant2.log), script [`t49b.sh`](t49b.sh)):

| Case | Boots | privcmd held by agents | Caller after the peer is killed |
|---|---|---|---|
| v49-1 | yes | yes | exits after 10 s |
| v49-2 | **no** | n/a | n/a |
| v49-3 | yes | **none** | exits after 10 s |
| v49-6 | yes | none | exits after 10 s |

Case v49-1 runs the stock kernel, and the others the variant-2 ioctl. The cases keep their libvchan and privcmd setting from the first table. In case v49-2, `qvm-start` fails after 62 s and `qubes-sysinit` hangs. The PR works with both implementations of the ABI.

## Environment

- PR head tested: `50573168`, built as `qubes-libvchan-xen-4.2.8-1.fc44.l3pr49` and installed in a template clone. Stock: the official `qubes-libvchan-xen-4.2.8-1.fc44`. Both builds are described in [`BUILD.md`](BUILD.md).
- Bare-metal Qubes OS 4.3.2, Xen 4.19.6, qube kernel 6.18.64-1.qubes.fc41, template `fedora-44-xfce`. Date: 2026-12-12.

## Not covered

- The dom0 side (dom0 keeps libxenctrl by design).
- Stubdomains (`CONFIG_STUBDOM` build).
- An upstream kernel. The ioctl is a lab patch, not in any upstream kernel yet, and the PR needs a kernel that ships it or an equivalent.

## Files

- [`run.log`](run.log) and [`run-kernel-variant2.log`](run-kernel-variant2.log): the two runs.
- [`t49.sh`](t49.sh) and [`t49b.sh`](t49b.sh): the test scripts, run in dom0.
- `v49-*-console-excerpt.txt`: the console lines of the qubes that matter, such as the hanging boot of v49-2.
- [`kernel-module.txt`](kernel-module.txt), [`xen-evtchn-variant2-module-hunks.patch`](xen-evtchn-variant2-module-hunks.patch) and the two kernel patches: the module builds.
- [`BUILD.md`](BUILD.md), [`build-method/`](build-method/) and [`rpms.sha256`](rpms.sha256): the package builds.
- [`ci.txt`](ci.txt): the CI results on the PR head.
- [`traces.md`](traces.md), [`traces/`](traces/) and [`tested-paragraph.md`](tested-paragraph.md): the traces in folded blocks, the same traces as files, and the summary written for the pull request.

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
