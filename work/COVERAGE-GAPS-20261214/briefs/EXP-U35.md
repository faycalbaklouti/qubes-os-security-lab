# EXP-U35: VirtIO-GPU and the Wayland guest stack: the device server and what stands behind it

| Field | Value |
|---|---|
| Rank | 5 |
| Category | `architect` |
| Hosts | aws2 (build and fuzzing, 8 cores, 4 hours of fuzzing), aws4 (the EXP-U34 lab, for the live part) |
| Effort | 10 to 14 hours |
| Depends on | EXP-U34 for the live part only. The source review and the fuzzing can start now |
| Coverage table rows | 40 |

## Why it matters

The Summit talk "VirtIO-GPU is coming to Qubes OS" announces a beta preview with GPU-accelerated rendering through paravirtualization. Today a qube sends pixels and window metadata to dom0. With VirtIO-GPU a qube sends GPU command streams to a device server (`qubes-virtgpu-host`, a fork of `vhost-device-gpu`), which hands them to a renderer and, with native contexts, on to the host's kernel graphics driver.

The attacker is any qube that is given the device. The boundary is qube to device server, and through it to the renderer libraries and the GPU driver of dom0 or the GUI domain. It is the largest new guest-facing surface of the next release.

So far the audit has source reviews and unit harnesses: sub-a1 (11 Dec), N3-rust-vhost-fresh (12 Dec) and ledger e4, which patched a guest-triggerable 64 GiB allocation and several reply-size bugs in `qubes-virtgpu-host` at `b81683f`. The coverage ledger lists `qubes-vhost-frontend` as partial after its history was rewritten. Nothing was fuzzed, nothing ran with a guest, and the renderer side was never opened.

The directories `runs/virtgpu.9xi0drYu`, `runs/allgpu` and `runs/test-release-20261213` on the lab host belong to a separate feature project (AMD native context on its own machine). They are not audit coverage. Read them to see how a guest and a fake back end were wired. Don't change them, and don't use that project's machine: audit lanes never touch it.

## Already covered (read first, don't repeat)

- `runs/master-completion-20261211/sub-a1-rust-vmm-xen-vhost/REPORT.md` and `sub-v10-adversarial-a1-rust-vmm/REPORT.md`.
- `N3-rust-vhost-fresh/SUMMARY.md`, `N3v-verify/`: `qubes-vhost-frontend` `xenbus` at `890f069`, three availability-only bugs confirmed with a harness.
- Ledger e4 rows 5 and 6 (`qubes-gui-rust`, `qubes-virtgpu-host`), advisory 62, proofs `QubesOS__rust-vmm__1` (live two-domain grant mapping) and `rust-vmm__rust-vmm__issue-221`.
- EXP-U10 and EXP-U22 for today's GUI protocol.

## Scope

1. `QubesOS/qubes-virtgpu-host` `main` at `b81683f` (`vhost-device-gpu/src/{protocol,device,renderer,gpu_types,lib,main}.rs`, 4,122 lines); `QubesOS/qubes-vhost-frontend` `xenbus` at `890f0694` (`src/mmio.rs`, `xs.rs`, `xdm.rs`, `frontend.rs`); `QubesOS/vhost` `xen-frontend` (`479090d4`); `QubesOS/rust-vmm-xen` `virtio-pvh` (`96695ad2`); `QubesOS/rust-vmm` `os-handle` (`f811a5d`). These branches get force-pushed: fetch all heads first and record them.
2. What the device server links and calls: the renderer it selects (read `renderer.rs` and `Cargo.lock`), the capability sets it offers by default (virgl, venus, DRM native context, cross-domain), the process it runs in (dom0 or a GUI domain, which user) and any sandbox around it.
3. The guest-visible protocol: every `VIRTIO_GPU_CMD_*` the server accepts, the life of resources and blobs, attaching and detaching backing memory through Xen grants (who maps what, and for how long), fences, and the cross-domain channel for Wayland if it is enabled.
4. Upstream work in progress: open pull requests and branches in these repositories and in `qubes-core-admin`, `qubes-gui-daemon`, `qubes-gui-agent-linux` and `qubes-core-agent-linux` that wire the device to qubes. List them as "not merged". Review only what is merged or linked from the Summit talk.

## Method

1. A one-page trust map first: processes, sockets, who runs as root, which memory is shared, and which host kernel calls a guest command can lead to.
2. Line-by-line review of the server and the front end against a hostile guest: lengths, counts, resource ids, use after detach, grant lifetime when the guest revokes or dies, reply sizes, and blocking calls that let one qube stall others.
3. Fuzzing on aws2, which needs no GPU: one target on command decoding and the command loop with a stub renderer; a second with the real renderer on a software stack where it builds. ASan and UBSan on the C side. Report executions, coverage, every crash with a minimised input, and whether ledger e4's patches already cover it.
4. Live part, only as far as a lab can go: on the EXP-U34 lab, install the preview packages if the development repositories have them and run a guest with software rendering on the host side. Record what was possible. A run on a real GPU needs hardware this lane doesn't have. List it under "not covered"; don't simulate it.

## Expected proof

The trust map. The list of files read. Fuzzing statistics and the triage of every crash. For each finding, the stock and the fixed result under the harness, and live where the lab allows. The triage is worth a second look by a `gemini-neon` verifier lane before anything is sent.

## Standard lane rules

- Read `/srv/qubes-lab/runs/completion-20261212/EXP-RULES.md` and `/srv/qubes-lab/runs/completion-20261212/BRIEF.md` on `aws` (and `/home/user/AGENTS.md` on the workstation) before starting.
- Defensive audit under the Qubes OS threat model only. A security finding must name a realistic attacker, the affected setup (default or opt-in), and a demonstrated confidentiality, integrity, or isolation break. Frame reliability, functional, and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness/ASan/UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, KSM state (`KSM on at L0` for nested labs, `KSM off` on `perf2bm`/`perf3bm`), and exact package versions or commit SHAs in every log.
- Search `/srv/qubes-lab/tracker` (`advisories/`, `proofs/`, `docs/`) and upstream issues/PRs before writing up any finding. Link existing user reports (`existing-issue`); non-security bugs found only by code analysis stay `tracker-only` under the `qubes-devel` steer, while verified security findings are exempt.
- Never post, push, comment, send mail, edit `/srv/qubes-lab/tracker`, start subagents, or post on Matrix. Do not touch `amd2` or unrelated AWS instances.
- On shared hosts (`perf2bm`, `perf3bm`, `aws3`/`aws4` `lab1`), use throwaway qubes (`e2e-exp-u35-*`), take `flock /root/e2e/LOCK` and log to `/root/e2e/SWAP.log` for any dom0 package swap, and restore stock packages with `rpm -V` clean before releasing the lock. Destroy private nested labs and scratch clones when finished.
- Lane directory on `aws` (`ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws`): `/srv/qubes-lab/runs/completion-20261212/EXP-U35/`. Write `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}`, and a one-line `STATUS` (`done` or `blocked: <reason>`) last.
