# QubesOS/qubes-core-vchan-xen#49 on top of #48: end-to-end record

With privcmd restricted, a qube using libvchan from upstream main doesn't boot. With this branch it boots, its agents hold no privcmd descriptor, and a call into a killed peer still ends after 10-11 s. Reverting the commit brings the boot hang back. In dom0 the three builds behave the same.

## What was tested

Commit `aa5f0b995a500e71bbca8b0e97816d30bfe5c960` (tree `704a43ed811b252cc4f20a131aaf523795635ff2`), one commit on upstream main `866285adb87896e3e25d97c5865e3fef1ec73689` (#48 merged). The commit pushed to the PR is the same tree, signed.

Three builds of the library, each built as RPMs the way the package ships (`rpm_spec/libvchan.spec` in Fedora 41 and Fedora 44 containers with the Qubes repositories, `build-method/`):

| Build | Source | dom0 package | Template package |
|---|---|---|---|
| main | `866285adb878` | `qubes-libvchan-xen-4.2.8-1.fc41.v49base` | `qubes-libvchan-xen-4.2.8-1.fc44.v49base` |
| this branch | `aa5f0b995a50` | `qubes-libvchan-xen-4.2.8-1.fc41.v49pr` | `qubes-libvchan-xen-4.2.8-1.fc44.v49pr` |
| reverted | `fdcaab59fa8e`, this branch plus `git revert` of its commit (tree `3008bfa87ab5`, identical to main) | `qubes-libvchan-xen-4.2.8-1.fc41.v49rev` | `qubes-libvchan-xen-4.2.8-1.fc44.v49rev` |

RPM hashes: `rpms.sha256`. The library hash of each run is printed at the top of every log.

## Environment

- Qubes OS 4.3.2 (R4.3) running nested in KVM. dom0 kernel `6.18.64-1.qubes.fc41`, `xen-4.19.6-7.fc41`, `qubes-core-dom0-4.3.53`, `qubes-core-qrexec-dom0-4.3.15`, `qubes-gui-daemon-4.3.20`, `qubes-db-dom0-4.3.3`, stock `qubes-libvchan-xen-4.2.8-1.fc41` (restored after the runs, `rpm -V` clean). Full list: `raw/versions.txt`.
- All runs share one dom0 boot (`boot_id 8c4341f8-ad21-4097-9129-f8a63e40e6ca`) and one boot of the KVM host (`b09c74d7-8e85-44e6-8f77-eae7f8c6831a`). Every test qube prints its own boot_id in `raw/vm-*.log`.
- KSM was on on the KVM host (`ksm_run=1`, QEMU `mem-merge=on`) and off in dom0 (`dom0_ksm=0`). The results are boot yes or no, descriptor counts, waits in whole seconds and CPU ticks of idle daemons, and KSM doesn't bear on them.
- Package freshness: dom0 and the templates are those of the lab image of 12 Dec 2026. They were not checked against current-testing again for this run, because the lab had no network qube running.
- Test templates: three clones of `fedora-44-xfce` in which only `qubes-libvchan-xen` was replaced (`rpm -Uvh --oldpackage`, `rpm -V` clean, `raw/mktemplates.log`). They also carry `vchan-wait-test` (`scripts/vchan-wait-test.c`), linked against the template's libvchan.
- Peer qube: based on the stock `fedora-44-xfce` (stock `qubes-libvchan-xen-4.2.8-1.fc44`), with two test services: `test.V49Hold` sleeps 40 s and `test.V49Count` runs `wc -c`.
- VM kernels. All use the same `vmlinuz` of `6.18.64-1.qubes.fc41`; hashes and kernel options are in `raw/versions.txt`:

| Name in the raw logs | Name in the PR traces | xen-evtchn module | privcmd |
|---|---|---|---|
| `6.18.64-1.fc41` | same | stock | unrestricted (Qubes default, `xen_privcmd.unrestricted`) |
| `6.18.64-1.fc41-v49evtchn` | `6.18.64-1.fc41-ioctl` | with `IOCTL_EVTCHN_STATUS` | unrestricted |
| `6.18.64-1.fc41-v49evtchn-r` | `6.18.64-1.fc41-ioctl-r` | with `IOCTL_EVTCHN_STATUS` | restricted (`xen_privcmd.unrestricted` removed) |
| `6.18.64-1.fc41-v49stock-r` | `6.18.64-1.fc41-r` | stock | restricted |

The module with the ioctl was built from `kernel-devel-6.18.64-1.qubes.fc41` with the `drivers/xen/evtchn.c` hunks of the RFC sent to xen-devel on 11 Dec 2026 (https://lore.kernel.org/all/179702185684.2145175.6463388890604751600@proton.me/): patch 2/2 (the ioctl) and the `evtchn.c` part of patch 1/2 (`CAP_SYS_ADMIN` for `IOCTL_EVTCHN_BIND_STATIC`). See `kernel/xen-evtchn-rfc-module-hunks.patch`; the module hash is in `kernel/kernel-module.txt`. The `events_base.c` part of patch 1/2 is in the core kernel and was not in the test kernel. Nobody had replied to the RFC by 14 Dec, so the library uses the ioctl exactly as sent.

## Results

### Qubes based on the test templates

Each row is a fresh qube. "Waiting" is `vchan-wait-test`: a vchan server waits for a client from the peer, and the peer is killed after 4 s. "Connected" is a call from the test qube to `test.V49Hold` in the peer, and the peer is killed after 6 s.

| Row | Build | VM kernel, privcmd | Boots | `/dev/xen` descriptors of qrexec-agent, qubesdb-daemon, qubes-gui | Waiting: after the peer is killed | Connected: caller after the peer is killed | Log |
|---|---|---|---|---|---|---|---|
| 1 | main | stock, unrestricted | yes | evtchn, gntalloc or gntdev, 2 hypercall, 4 privcmd | `libvchan_wait` returns -1 after 10 s | exits after 10 s | `raw/vm-base.log` |
| 2 | main | with ioctl, restricted | no: qrexec-agent not reachable in 150 s, boot stalls in `qubes-mount-dirs.service` | - | - | - | `raw/vm-base.log` |
| 3 | this branch | with ioctl, restricted | yes | evtchn, gntalloc or gntdev only | -1 after 10 s | exits after 11 s | `raw/vm-pr.log` |
| 4 | this branch | stock, restricted | yes | evtchn, gntalloc or gntdev, plus 2 hypercall and 3 privcmd opened at the first check | still waiting at 25 s (timeout) | still waiting at 60 s | `raw/vm-pr.log` |
| 5 | this branch | stock, unrestricted | yes | evtchn, gntalloc or gntdev, plus 2 hypercall and 4 privcmd opened at the first check | -1 after 10 s | exits after 11 s | `raw/vm-pr.log` |
| 6 | this branch | with ioctl, unrestricted | yes | evtchn, gntalloc or gntdev only | -1 after 10 s | exits after 10 s | `raw/vm-pr.log` |
| 1 again | reverted | stock, unrestricted | yes | as row 1 | -1 after 10 s | exits after 10 s | `raw/vm-rev.log` |
| 2 again | reverted | with ioctl, restricted | no: qrexec-agent not reachable in 150 s, boot stalls in `qubes-sysinit.service` | - | - | - | `raw/vm-rev.log` |

On this branch `vchan-wait-test` holds no privcmd descriptor 2 s after it starts (rows 3 to 6); on main and with the revert it holds 2 hypercall and 4 privcmd descriptors from the start (row 1). In row 4 it holds 2 hypercall and 3 privcmd descriptors at 14 s, after its first check fell back to libxenctrl. In every qube that booted, the agents held no epoll and no xenbus descriptor, so #48's death watch is not set up in a qube with any of the three builds.

Row 4 is the known limit: without the ioctl and with restricted privcmd, libxenctrl can be opened but its hypercalls fail, so the library relies on the ring flags only and doesn't notice a killed peer. Such a qube boots, but restricting privcmd needs the kernel change first.

### dom0

The same checks ran with each build installed in dom0 (`raw/dom0-base.log`, `raw/dom0-pr.log`, `raw/dom0-rev.log`). Three AppVMs (`work`, `personal`, `untrusted` in the PR traces) were started after the package swap, so their daemons loaded the swapped library: their `maps` show `/usr/lib64/libvchan-xen.so.1` without `(deleted)`.

| Check | main | this branch | reverted |
|---|---|---|---|
| `/proc/xen/capabilities` | `control_d` | `control_d` | `control_d` |
| Descriptors of qrexec-daemon, qubesdb-daemon and qubes-guid (qubes-guid runs as `user`) | 1 epoll (the death watch from #48), evtchn, gntdev or gntalloc, 2 hypercall, 4 privcmd | same | same |
| `qubes.WaitForSession`, then 50 MB with `qvm-run` each way, sha256 compared | ok, match | ok, match | ok, match |
| `qvm-copy-to-vm` from one qube to another (4 MB), sha256 compared | ok, match | ok, match | ok, match |
| Terminal window from a qube through qubes-guid | shown | shown | shown |
| CPU ticks (100 per second) of every qrexec-daemon, qubesdb-daemon and qubes-guid in the 9 s after another qube shut down | 0 or 1 | 0 | 0 or 1 |
| Qube paused for 5 s, then unpaused | daemons alive, 0 ticks while paused, `qvm-run` works after | same | same |
| `qrexec-client -w 5` to a qube whose qrexec-agent is stopped | exit 125 after 5 s | same | same |
| 25 calls fill the control vchan until the qube's qrexec-daemon blocks; another qube is killed | blocked daemon alive, 0 ticks in 5 s | same | same |
| Then the qube itself is killed | qrexec-daemon, qubes-guid, qubesdb-daemon and the domain gone at the first check after `qvm-kill` returned, 1624 ms after the kill started | 1735 ms | 1800 ms |
| A shut-down qube is started again | ok | ok | ok |
| `top` in dom0 at the end | idle | idle | idle |

So the dom0 test by `/proc/xen/capabilities` works for root and for `user`, and #48's watch is set up in dom0 with this branch exactly as on main.

### What must keep working, checked with every build

- dom0 to qube calls: 50 MB with `qvm-run` each way, sha256 compared; five `qvm-run` calls into each test qube.
- Qube to qube calls with 3 MB in both roles: the test qube calls the peer, and the peer calls the test qube (so the test qube is the vchan client), in every qube that booted.
- `qvm-copy` between qubes: `work` to `personal` in dom0's checks, test qube to peer in the template checks, sha256 compared.
- `qubesdb-read /name` and the GUI agent: a window from each test qube appears in dom0 (`screenshots/`).
- A normal call after the killed peer was restarted.
- Shutting down every test qube, and starting a shut-down qube again.
- dom0 daemons: no CPU use after another qube's shutdown or while their qube is paused, and no early exit.
- Builds: gcc and clang with the repository's `-Wall -Wextra -Werror`, also with `-DHAVE_RELEASE_DOMAIN_DOMID_WATCH` and with ASan/UBSan, a `-DCONFIG_STUBDOM` syntax check, Xen 4.22 headers, Debian 13 (`build-logs/`). The branch exports one more private symbol, `libvchan__use_xc_at_init` (18 instead of 17 `libvchan_` symbols).

All of them passed with all three builds.

## Not covered

- Stubdomains (HVM qubes), a GUI domain (sys-gui) and qubes with network were not run.
- This run is nested in KVM, not on real hardware. The earlier record for the head before #48 ran on bare metal: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a3e3307eaedb68a7a227324f3006bb2247a4a323/proofs/QubesOS__qubes-core-vchan-xen__49/README.md
- The ASan/UBSan unit harness (`build-logs/asan-harness.c`, 10 of 10 checks pass on this branch) replaces Xen with mocks and was not run against main. It supports the runs above but doesn't replace them.
- Package freshness, as noted above.

## How the runs were made

1. `scripts/mktemplates.sh` created the three test templates and the peer. The third template was rebuilt with `scripts/mktemplates-resume2.sh` after an interrupted first attempt (`raw/mktemplates.log`).
2. `scripts/run-all.sh`, on the KVM host, runs `scripts/run-arm.sh` for main, this branch and the revert, in that order (the scripts call them `base`, `pr` and `rev`). Each run swaps the dom0 package under the lab's lock (`rpm -Uvh --oldpackage --replacepkgs --noscripts --notriggers`, then `rpm -V`), runs `scripts/run-dom0-arm.sh` (dom0 checks) and `scripts/run-vm-arm.sh` (template checks), and takes a full-screen capture of the dom0 display through QEMU's screendump while a test window is open. At the end it restores the stock dom0 package. Everything it printed is in `raw/run-all.out`.
3. Two earlier attempts of the first run stopped on script errors and were discarded: a trailing `&` that `qvm-run` turned into a syntax error, and a bare `wait` that also waited for the log's `tee`. The run was then restarted from the start. Their results agree with the final run as far as they got.

The scripts and `raw/run-all.out` use `LAB` for the lab's directory and VM name and `pr49-test` for the internal job label; nothing else in the files was changed.

## Names in the PR traces

`traces.md` holds the folded traces for the PR description. They are `raw/dom0-*.log` and `raw/vm-*.log` with the qube, template and kernel names replaced as follows, and with the internal labels for the three runs replaced by `main`, `pr49` and `reverted`:

| Raw logs | PR traces |
|---|---|
| `e2e-v49-d1`, `e2e-v49-d2`, `e2e-v49-d3` (`d1`, `d2`, `d3`) | `work`, `personal`, `untrusted` |
| `e2e-v49-peer` | `peer` |
| `e2e-v49-b1`, `e2e-v49-p3`, `e2e-v49-r1` | `test-default` |
| `e2e-v49-b2`, `e2e-v49-p1`, `e2e-v49-r2` | `test-ioctl-restricted` |
| `e2e-v49-p2` | `test-restricted` |
| `e2e-v49-p4` | `test-ioctl` |
| `e2e-v49-tbase`, `e2e-v49-tpr`, `e2e-v49-trev` | `fedora-44-main`, `fedora-44-pr49`, `fedora-44-reverted` |
| `.v49base`, `.v49pr`, `.v49rev` in package names | `.main`, `.pr49`, `.reverted` |
| `arm=base`, `arm=pr`, `arm=rev` | `run=main`, `run=pr49`, `run=reverted` |

The screenshots show the original names in the window titles.

## Screenshots

Full-screen captures of the dom0 display while a test window was open:

- `screenshots/gui-base-dom0.png`, `gui-pr-dom0.png`, `gui-rev-dom0.png`: a terminal from `work` (`e2e-v49-d1`) printing `V49_GUI_OK_ARM_<build>`.
- `screenshots/gui-base-vm-b1.png`, `gui-pr-vm-p1.png` to `gui-pr-vm-p4.png`, `gui-rev-vm-r1.png`: an xterm from each test qube that booted (rows 1, 3, 4, 5, 6 and 1 again).

## Files

- `0001-vchan-use-IOCTL_EVTCHN_STATUS-for-peer-checks-in-VMs.patch`, `source-head.txt`: the commit tested.
- `raw/`: the logs of the runs, the template setup and the versions.
- `traces.md`: the folded traces for the PR description.
- `tested-paragraph.md`: the verification paragraph for the PR description.
- `screenshots/`, `scripts/`, `kernel/`, `build-method/`, `build-logs/`, `rpms.sha256`.
