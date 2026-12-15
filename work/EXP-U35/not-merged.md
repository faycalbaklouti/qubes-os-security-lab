# Upstream work that wires the VirtIO-GPU device into Qubes: not merged

Checked 14 Dec 2026 10:20 UTC through the GitHub REST API (open PRs and branches of each repository, plus an org-wide search) and the Qubes yum repositories. Only items related to the device are listed. Nothing in this list was reviewed in depth beyond what is merged or linked from the Summit talk, as the lane brief asked.

## Open pull requests

| Repository | PR | Author | State | What it is |
|---|---|---|---|---|
| QubesOS/qubes-gui-daemon | #152 "Extend shmoverride init config" | marmarek | draft, branch `xwayland-wrap-wip` | GUI daemon side of the Wayland/Xwayland work |
| QubesOS/qubes-gui-agent-linux | #232 "Disable auto-add GPU by default" | marmarek | open, branch `gui-agent-gpu` | agent-side GPU handling |
| QubesOS/qubes-gui-agent-wayland | #1 "clipboard: advance wl_array size only after read succeeds" | faycalbaklouti (ours) | open | earlier audit PR, not about the device server |
| QubesOS/rust-vmm | #1 "vm-memory: fix lazy Xen grant pointer, slice, and array UB" | faycalbaklouti (ours) | draft | earlier audit PR (ledger e4 / advisory 62); fixes vm-memory, not the server's dropped guard |
| QubesOS/qubes-gui-rust | #2 "The whole content, as a place for review comments" | marmarek | open | review vehicle for the Rust GUI protocol crate |

No open PRs exist on QubesOS/qubes-virtgpu-host, QubesOS/qubes-vhost-frontend, QubesOS/vhost, QubesOS/rust-vmm-xen, QubesOS/qubes-core-admin or QubesOS/qubes-core-agent-linux that touch the device.

## Unmerged branches

| Repository | Branch | Head | Note |
|---|---|---|---|
| QubesOS/qubes-vhost-frontend | xenbus (default) | 890f0694 | history rewritten on 12 Dec ("Make the fork official"); no `main` |
| QubesOS/vhost | xen-frontend | 479090d4 | 6 commits over `main` 2a8b867a, frontend robustness |
| QubesOS/rust-vmm-xen | virtio-pvh (default) | 96695ad2 | `IOCTL_EVTCHN_EVENTFD` wrapper marked "[XXX] ... Not upstream yet!!"; `main` is 46cbbcdb |
| QubesOS/rust-vmm | os-handle | f811a5d0 | 3 commits by Val Packett over merge base 9f7250b: `get_os_handle` on Xen (gntdev dmabuf), udmabuf on KVM, release eventfd for Xen dmabufs. `main` is 5ea92a21 |

## Upstream issues that frame the design (open)

QubesOS/qubes-issues#8552 (opt-in GPU acceleration via virtio-GPU native contexts), #8969 (ensure non-native virtio-GPU contexts are disabled), #8554 (llvmpipe-based fake virtio-GPU for integration tests), #8974 (rewrite the host part of virglrenderer in Rust), #8984 (guests must not reach GPU media engines), #8990 (decide which Wayland protocols to expose to guests).

## Out-of-tree pieces named in the talk, not on any Qubes branch

- Linux virtio-gpu driver changes for guest-handle blobs and the gntdev-dmabuf release eventfd (talk: "a new feature flag"; "a person from AMD" reviewed the eventfd patch). Not in the Qubes VM kernel 6.18.66-2 we inspected.
- A virtio-gpu specification change to restore guest-handle blobs (talk: "proposing a change to the virtual GPU spec, which I still need to revise").
- rutabaga_gfx changes for guest buffers: upstream magma-gpu/rutabaga_gfx#81 "Support for guest blobs with handles (CREATE_GUEST_HANDLE)" by valpackett is closed; the published server still has `todo!("GUEST_HANDLE unimplemented")`.
- wl-cross-domain-proxy (codeberg.org/drakulix/wl-cross-domain-proxy) with Qubes changes.

## Preview packages

None found. `yum.qubes-os.org` has no `r4.4` tree; `r4.3/{current,current-testing}`, `rdevel/{current,current-testing,security-testing}` (host fc41 and VM fc41 to fc45) and the Debian `rdevel` repos (bookworm, trixie, forky, testing) contain no `qubes-virtgpu-host`, `qubes-vhost-frontend`, `virglrenderer`, `rutabaga` or `vhost` packages (VM repos only carry `qubes-desktop-linux-common-wayland`). The EXP-U34 R4.4 development lab (dom0 `qubes-core-dom0-4.4.1-1.96`, Xen 4.22.0, updated from `rdevel/current-testing` at 10:38 UTC) has none installed and none in its cached repo metadata. Commands and counts: `evidence/preview-packages-check.log`.
