# PX0 summary: end-to-end proof inventory of 106 open PRs (12 Dec 2026)

Only 4 of the 106 open PRs have end-to-end proof of their current head linked in the PR body. Another 16 have proof that matches the current head, but the body doesn't link it. The other 86 need a new end-to-end run. The plan in `PLAN.md` groups them into 8 test lanes.

Read-only lane: nothing was posted, pushed or edited. GitHub state comes from the API at about 08:40 UTC. Tracker commit is `72050c1`.

| Class | Count | PRs |
|---|---|---|
| FULL | 4 | qubes-core-qrexec#257, qubes-desktop-linux-manager#363, qubes-gui-agent-linux#280, qubes-gui-daemon#197 |
| PROVEN_NOT_LINKED | 16 | qubes-core-admin#1007, qubes-core-admin#1011, qubes-core-admin-addon-whonix#32, qubes-core-admin-client#540, qubes-core-admin-client#543, qubes-core-agent-linux#703, qubes-core-agent-linux#709, qubes-core-agent-linux#710, qubes-core-agent-linux#711, qubes-core-qrexec#259, qubes-desktop-linux-common#83, qubes-desktop-linux-manager#365, qubes-desktop-linux-manager#366, qubes-gui-daemon#193, qubes-gui-daemon#198, qubes-manager#484 |
| STALE | 18 | James333666999/qubes-core-wg#2, qubes-app-linux-split-gpg2#43, qubes-core-admin#1000, qubes-core-admin#1006, qubes-core-admin#1010, qubes-core-admin#1015, qubes-core-admin#1016, qubes-core-admin#999, qubes-core-admin-linux#251, qubes-core-agent-linux#704, qubes-core-agent-linux#705, qubes-core-qrexec#256, qubes-core-qubesdb#88, qubes-core-vchan-xen#49, qubes-desktop-linux-common#84, qubes-gui-daemon#191, qubes-gui-daemon#196, mirage/qubes-mirage-firewall#242 |
| PARTIAL | 12 | qubes-builder-archlinux#83, qubes-core-admin#997, qubes-core-admin-client#545, qubes-core-admin-linux#253, qubes-core-agent-linux#706, qubes-gui-daemon#195, qubes-mgmt-salt-dom0-virtual-machines#101, qubes-notification-proxy#24, qubes-vmm-xen#224, qubes-vmm-xen#226, Whonix/onion-grater#16, ben-grande/qusal#148 |
| NONE | 56 | BawdyAnarchist/quBSD#14, Gizooyx/qubes-os-helper#2, Kicksecure/open-link-confirmation#6, Kicksecure/privleap#12, Kicksecure/systemcheck#8, Kicksecure/tor-control-panel#7, qubes-antievilmaid#49, qubes-app-linux-usb-proxy#65, qubes-builder-gentoo#15, qubes-builder-rpm#161, qubes-builderv2#272, qubes-builderv2#273, qubes-core-admin#1005, qubes-core-admin#1014, qubes-core-admin#1017, qubes-core-admin#1018, qubes-core-admin-client#541, qubes-core-admin-client#542, qubes-core-admin-client#544, qubes-core-admin-linux#250, qubes-core-agent-linux#707, qubes-core-agent-linux#712, qubes-core-agent-windows#19, qubes-core-agent-windows#20, qubes-core-agent-windows#21, qubes-core-qrexec#261, qubes-core-qrexec#262, qubes-core-qubesdb#89, qubes-gentoo#41, qubes-gui-agent-wayland#1, qubes-gui-agent-windows#15, qubes-gui-agent-windows#16, qubes-gui-daemon#190, qubes-gui-daemon#199, qubes-gui-daemon#200, qubes-linux-utils#156, qubes-video-companion#48, qubes-video-companion#49, qubes-windows-utils#11, qvm-create-windows-qube#102, rust-vmm#1, Rudd-O/ansible-qubes#23, Whonix/Whonix-Installer#5, Whonix/anon-gw-anonymizer-config#11, Whonix/kloak#60, Whonix/qubes-whonix#11, Whonix/whonix-firewall#22, arkenoi/qubes-dispvm-fetch#2, arkenoi/qubes-win-idd-driver#11, freedomofpress/securedrop-workstation#2071, mirage/mirage-qubes#84, mirage/qubes-mirage-firewall#241, mirage/shared-memory-ring#46, palainp/qubes-mirage-dnshole#13, reynir/qubes-mirage-ssh-agent#20, robur-coop/qubes-miragevpn#25 |

## How the classes were decided

- Every head SHA and the force-push history (before/after SHAs) come from the GitHub API. For each push, the PR diff before and after was compared with hunk headers ignored, which shows whether the code changed or the push was only a rebase or message edit.
- A trace counts for the current head when it names the head SHA (Traces 57 and 66), or when it ran after the last push that changed code. Traces 52, 54 and 55 don't print the PR SHA and match only by timestamp: the PR was opened, or last pushed, right before or after the run with no later code change. These should be re-run once from a package so the SHA is pinned.
- Six PROVEN_NOT_LINKED PRs rest only on the PR body's own description of a live run, and no raw log turned up in the tracker or lane dirs: core-admin#1007, core-admin-client#540, desktop-linux-common#83, core-qrexec#259, core-agent-linux#703 and #709. Treat them as weak until the log is found or the run is repeated.
- FULL here only means "live run of the current head, with public proof linked in the body". None of the 106 PRs was tested by installing the patch the way it ships (RPM/DEB). Earlier runs used bind mounts, copied files or hand-built binaries. Under the 12 Dec rule, even FULL PRs need one rerun from a package. `PLAN.md` covers this.

## Notable findings

- core-admin#1016: Trace 66 tested `09163b4f`. The head is now `d70e16bf` (pushed 08:15), which adds the dom0-as-clockvm fix that Trace 66 found. That fix has only harness evidence so far.
- core-admin-client#545: Trace 66 tested a hand port onto 4.3.36, not the PR head on `main`. It needs a release4.3 backport branch or a dom0 that runs `main`.
- desktop-linux-manager#366: the body still shows screenshots from the previous head `3d1fd715`. The current head's screenshots are in Trace 66 (`screenshots/qui-devices-366/`).
- core-admin#1006: the bare-metal qmemman results are for `221dc04d`. The code changed in the 12-11 push to `8b194aea`, so the perf numbers are stale.
- split-gpg2#43: Trace 56 tested `58cda62`. The PR was force-pushed to `e1983c03` 40 minutes later, and the code is not proven identical.
- mirage-firewall#242 was cut down to 2 commits. The booted-unikernel Traces 51/61/65 cover the old, larger variant.
- No live evidence at all: all 9 Windows PRs (Wine only), all 7 Mirage PRs except the stale #242, and 8 of the 10 Whonix/Kicksecure PRs.

## Lanes (details and per-PR plans in PLAN.md)

| Order | Lane | Environment | PRs | Main blockers |
|---|---|---|---|---|
| 1 | L4 NetVM/firewall/VPN/USB | nested lab (real uplink) | 15 | agent RPM builds, veth hotspot, usbip gadget in sys-usb, WireGuard/UDP peer |
| 2 | L1 qubesd/Admin API/dom0 tools | perf2bm | 16 | dom0 RPM builds, main-vs-4.3 skew (#545), exclusive lock for #1006 |
| 3 | L2 dom0 GUI/audio/widgets | perf2bm :0 | 21 | screenshots, sys-gui(-vnc) for #101/#195/#199, v4l2loopback webcam |
| 4 | L3 qrexec/vchan/QubesDB/split-gpg2 | perf2bm + lab | 11 | qrexec/qubes-db/xen-libs RPMs, VM kernel with the evtchn ioctl (#49) |
| 5 | L5 Whonix/Tor/Kicksecure | lab sys-whonix clones | 10 | DEB builds, Tor bootstrap over the lab uplink, Wayland for kloak |
| 6 | L6 Mirage unikernels | lab/perf2bm Xen boot | 7 | opam builds, hostile netfront (#46), OpenVPN server (#25) |
| 7 | L8 builders/boot/Xen/other OS | AWS containers + throwaway nested Qubes VM + FreeBSD VM + swtpm | 17 | second nested Qubes for reboots, disk (95% full), multi-hour template/ISO builds, no DRTM in QEMU for AEM |
| 8 | L7 Windows (QWT) | Windows eval HVM on perf2bm | 9 | Windows eval ISO, building and installing QWT from source with test signing, RAM on perf2bm |

Likely drafts even after the blocker work, unless the environment comes together: antievilmaid#49 (DRTM can't be emulated), rust-vmm#1 (Qubes doesn't ship a Xen virtio-grant setup), builder-gentoo#15 and qubes-gentoo#41 (gentoo template build), and the L7 Windows PRs if QWT can't be built and installed.

## Files

- AWS `/srv/qubes-lab/runs/completion-20261212/PX0-proof-inventory/`: `inventory.json`, `PLAN.md`, `SUMMARY.md`, plus inputs `prs-meta.json` (bodies), `timeline.json`, `forcepush.json`, `evidence-grep.json`, `build_inventory.py`
- Local copy: `/tmp/opencode/completion-20261212/PX0/PLAN.md`
