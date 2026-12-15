# EXP-U35 summary: VirtIO-GPU device server (qubes-virtgpu-host) and what stands behind it

The new VirtIO-GPU stack is not shipped and its published pieces can't run together yet, so nothing here affects a Qubes user today, and no Qubes security claim is made. The audit found one memory-safety bug in the server's Xen path (shown live with two Xen domains), one unfixed host-memory over-unmap bug in upstream virglrenderer's amdgpu native context (`amdgpu_renderer_get_blob()` never checks `blob_size`, found by 4-hour fuzzing on `main`), three guest-triggerable hangs or panics in rutabaga_gfx's cross-domain code (one grows host memory without limit), one unfixed NULL dereference in virglrenderer's amdgpu native context (`update_heap_info_in_shmem()` before shmem exists), and a packaging note on virglrenderer 1.3.0. One additional amdgpu NULL dereference found by Target 2 (`actx == NULL` in `amdgpu_ccmd_cs_submit`) is a duplicate of open upstream MR `https://gitlab.freedesktop.org/virgl/virglrenderer/-/merge_requests/1651` and was dropped from our patches and reports.

Nothing was posted, pushed or mailed. Proof folders for the judge are listed at the end.

## Findings (most important first)

| # | Finding | Kind (suggested) | Component | Boundary | Default / opt-in | Evidence tier | PoC result | Upstream |
|---|---|---|---|---|---|---|---|---|
| 01 | Server hands rutabaga pointers to guest memory whose grant mapping is already gone; replies crash the server or land in unrelated host memory | bug (memory safety in unreleased code) | qubes-virtgpu-host b81683f `renderer.rs:119` | guest -> device server memory | Xen build only; no shipped config (the published frontend can't drive the server yet) | live nested Qubes 4.3.2, two real Xen domains + harness third arm | stock: SIGSEGV, or 256 written into an unrelated page; fixed: correct reply in the guest page; fix reverted: as stock | tracker-only |
| 07 | virglrenderer amdgpu native context: `amdgpu_renderer_get_blob()` never validates `blob_size` against the GEM BO size, letting a guest `munmap` adjacent host-process memory or over-report mapping size | bug (Qubes, unreleased/opt-in) / memory safety in upstream virglrenderer | virglrenderer main 9dd17211 and 1.3.0, `amdgpu_renderer.c:370-461` | guest -> VMM / renderer process memory | opt-in (`--capset drm` on AMD); not shipped in Qubes (server uses dmabuf export + `SHMEM_MAP`, not `resource_map`); affects upstream VMMs calling `resource_map`/`resource_unmap` | harness (real virglrenderer, ASan+UBSan, libdrm mocked) + `strace` + 4 h fuzzing | 1.3.0 & main: `mmap(4096)` then `munmap(65536)` -> SEGV; 157 B fuzzer input unmaps `drm_timeline` thread -> SEGV in `drm_timeline_fini`; fixed (`34984df1`): `-EINVAL`, fuzzer input 3 ms, controls pass; reverted: crashes | candidate GitLab MR on `virgl/virglrenderer` (judge decides channel) |
| 02 | rutabaga cross-domain: `cmd_size = 0` never advances; with `GET_IMAGE_REQUIREMENTS` the host process grows ~700 MB/s | bug (availability of the host process) | rutabaga_gfx 0.1.85 `context.rs:734`, still on main 5b1daf8 | guest -> device server (availability) | default capset | harness (server's real `Renderer`) + fuzzing | stock: spins, RSS 4.5 MB -> 3.7 GB in 5 s; fixed: `InvalidCommandSize(0)`; reverted: spins | candidate magma-gpu/rutabaga_gfx issue + patch (judge) |
| 05 | virglrenderer amdgpu native context: creating a GEM blob before shmem dereferences NULL `ctx->shmem` in `update_heap_info_in_shmem()` | bug:low | virglrenderer main 9dd17211 and 1.3.0, `amdgpu_renderer.c:356` | guest -> renderer process (availability) | opt-in (`--capset drm` on AMD) | harness (real virglrenderer, ASan+UBSan, libdrm mocked) + fuzzing | 1.3.0 and main: UBSan + ASan SEGV at 0x40; fixed (`ccf09486`): clean (4 ms); reverted: SEGV | tracker-only (or companion to 07 on GitLab) |
| 06 | rutabaga accepts virglrenderer >= 1.3.0, which lacks the 2026 DRM fixes (heap overflow in `submit_fence`, guest-chosen `munmap` length) | packaging note | build floor + virglrenderer 1.3.0 | guest -> renderer process (memory safety, 1.3.0 only) | opt-in (`--capset drm`), 1.3.0 builds only | harness + fuzzing | 1.3.0: heap-buffer-overflow; `munmap` of 1.5 MB after the shmem, then SIGSEGV; 1.3.0 + 9368c896: clean; main: clean | tracker-only (fixed upstream) |
| 04 | rutabaga cross-domain: a second `INIT` replaces a running channel; `CTX_DESTROY` then blocks forever | bug:low | rutabaga_gfx 0.1.85 `context.rs:139/806` | none (self-only) | default capset | harness + fuzzing | stock: destroy blocked > 5 s; fixed: second `INIT` rejected, destroy 2 ms; reverted: blocked | tracker-only (or with 02 as a series) |
| 03 | rutabaga cross-domain: a ring blob with no memory entries panics the server | bug:low | rutabaga_gfx 0.1.85 `common.rs:158` | none (self-only) | default capset | harness + fuzzing | stock: panic, exit 101; fixed: `InvalidIovec`; reverted: panic | tracker-only (or with 02 as a series) |

Details: `finding-NN/report.md` (with `poc/` and `patch/`), machine-readable list in `findings.json`. DoS-only results are not security issues under the Qubes threat model, and finding-01 makes no security claim because no shipped configuration runs that code.

## What was reviewed

- Trust map (`trust-map.md`): processes, sockets, privileges, shared memory and the host kernel calls a guest command can reach. Key facts: qubes-vhost-frontend is the only privileged Xen component and serves all guests from one process; qubes-virtgpu-host has no sandbox yet (no privilege drop, seccomp or namespaces); the default capset is cross-domain only, so virglrenderer and the GPU driver are reached only with `--capset drm`; the published frontend never offers the backend-request channel the server needs, and has no `SHMEM_MAP` handler, so the two published heads cannot run together and the talk's demo ran unpublished code.
- Line-by-line review of the five repositories at recorded heads (`files-read.md`, `evidence/heads-ls-remote*.txt`; re-checked with `git ls-remote` at 13:44 UTC (`evidence/heads-ls-remote-final.txt`): none moved), the rutabaga_gfx 0.1.85 cross-domain code and virglrenderer wrapper, vm-memory's Xen mapping, and virglrenderer's DRM native-context code in 1.3.0 and main.
- Upstream work that wires the device in, not merged (`not-merged.md`): qubes-gui-daemon#152 (draft), qubes-gui-agent-linux#232, qubes-gui-rust#2, our own QubesOS/rust-vmm#1 (draft), and the unmerged branches of qubes-vhost-frontend, vhost, rust-vmm-xen and rust-vmm.
- Clean or not-reportable candidates, each with the guard that stops it (`covered-clean.md`): 41 entries, including the server's decode limits, rutabaga's checked gralloc arithmetic and identifier limits, the frontend's register checks, virglrenderer main's shmem and chunk bounds, and the 1.3.0 legacy-ctx0 path into vrend, which the server leaves unreachable.

## Fuzzing (`fuzzing.md`)

Target 1 drives the server's real `handle_event()` (decode, dispatch, `Renderer`, rutabaga cross-domain) with ASan and overflow checks, with and without a fake Wayland compositor. Target 2 drives virglrenderer's DRM native context (amdgpu and i915) with ASan and UBSan, libdrm mocked. Across 11 campaigns (up to 8 cores in parallel on `aws2`), the fuzzers ran **27.7 core-hours** and **172,389,526 executions**.

| Stage | What | Result |
|---|---|---|
| A (stock) | target 1 on b81683f + rutabaga 0.1.85 2,720 artifacts from two parallel 6-minute runs, all triaged: the e4-covered server crashes (64 GiB allocations, `todo!`, `unwrap`), findings 02 and 03, and finding 04 seen as a hang |
| B (hardened) | target 1 with e4, finding-01 fix and rutabaga fixes | B1 found finding 04; B2 and B3 ran 3.52 h (17,357,100 execs, 2 cores) and 3.34 h (30,038,726 execs, 4 cores) with 0 target bugs (B3 had 1 zero-byte harness PID-reuse bind panic on startup, corpus replays clean) |
| C (virglrenderer) | target 2 on 1.3.0, main and main with the finding-05 guards | probes found findings 05 and 06 (plus the `actx` duplicate of MR `!1651`); C1 found finding 07 on main (`amdgpu_renderer_get_blob` missing `blob_size` validation); C1 and C2 ran 2.94 h amdgpu (6,457,106 execs; 21 artifacts: 15 finding-07 + 6 mock-memfd SIGBUS, 21/21 clean in 3-4 ms on main + finding-05 + MR `!1651` + finding-07 with 512 MiB sparse mock memfds) and 2.95 h i915 (116,528,388 execs; 0 artifacts) |

Ledger e4's patches cover every server-side crash class the fuzzer found; findings 02 to 07 are outside what e4 changes.

## Live part

- Preview packages: none in any Qubes development repository (R4.3 `current`/`current-testing`, `rdevel` host and VM for fc41 to fc45, Debian `rdevel`; there is no R4.4 tree), and none installed or cached on the EXP-U34 R4.4 development lab (dom0 `qubes-core-dom0-4.4.1`, Xen 4.22.0) or on the R4.3 lab used here (`evidence/preview-packages-check.log`). So no guest could be run against the device server on any Qubes lab.
- What ran: finding-01's sequence with the server's real `Renderer` on real Xen grants between two throwaway qubes on a nested Qubes OS 4.3.2 lab (Xen 4.19.6, dom0 boot_id `67a87fa9-1d40-4abe-a6a0-7488be1aa60a`, KSM on at L0), stock and fixed. Both qubes were removed by the script (`CLEAN: no e2e-exp-u35 qubes remain`), and a later check found no lane qubes left on that lab.
- Not covered: a run on a real GPU (no hardware), the published frontend and server together (they don't interoperate yet), a real Wayland compositor in dom0 or a GUI domain, and guest-handle blobs (still `todo!()` in the server; the kernel patches from the talk are not public on a Qubes branch).

## Duplicate checks

Tracker `docs/submissions.md` (head 3dd87dd), `advisories/`, `proofs/` and the JUDGE-QUEUE (items, claimed, done, held): no match for any finding. GitHub: no faycalbaklouti item on qubes-virtgpu-host, rutabaga or virglrenderer; QubesOS/qubes-virtgpu-host has only issue #1 (README license). magma-gpu/rutabaga_gfx and google/crosvm: no issue or PR about findings 02 to 04. GitLab virgl/virglrenderer: all 40 open merge requests inspected by diff (`!1651`, `!1645`, `!1656`, `!1744`, `!1708`, `!1711`, etc.): `actx == NULL` in `amdgpu_ccmd_cs_submit` is a **duplicate of `https://gitlab.freedesktop.org/virgl/virglrenderer/-/merge_requests/1651`** (dropped from our patches and reports); no open or closed issue or MR matches finding 05 (`update_heap_info_in_shmem` NULL `ctx->shmem`) or finding 07 (`amdgpu_renderer_get_blob` missing `blob_size` validation; merged MR `!1673` fixed a different NULL in `bo_va_op`). Finding 06's bugs are fixed upstream (375e6cb9, 9368c896 and others).

## For the orchestrator and the judge

Proof folders ready for publishing (lab host names removed, qube names mapped to role names, no IPs):

| Folder | Covers |
|---|---|
| `proof-for-publish/virtgpu-host-xen-grant-lifetime/` | finding 01: live two-domain run, harness, third arm, patch |
| `proof-for-publish/virglrenderer-amdgpu-blob-size-unmap/` | finding 07: standalone public-API PoC (`strace`), fuzzer 157 B input, third arm, patch |
| `proof-for-publish/rutabaga-cross-domain-guest-commands/` | findings 02 to 04: stock / fixed / reverted, fuzzer reproducers, three patches |
| `proof-for-publish/virglrenderer-amdgpu-nctx-null-deref/` | finding 05 (non-duplicate shmem guard only): 1.3.0 / main / fixed / reverted, harness source, patch |

Suggested next steps: a `gemini-neon` verifier lane should re-check the crash triage (`fuzzing.md`) and reproduce findings 02, 05, and 07 on unmodified code before anything is sent, as the brief asks (this lane cannot start subagents). Finding 07 (host-memory over-unmap in upstream `virglrenderer` `amdgpu_renderer_get_blob`, with optional companion finding 05) is the strongest upstream candidate on `gitlab.freedesktop.org/virgl/virglrenderer` (needs a GitLab channel; this lane has none). Finding 02 is the candidate for `magma-gpu/rutabaga_gfx` (`[bug:...]`, priority for the judge), with 03 and 04 as optional extra patches in the same series. Finding 01 is worth giving to the `qubes-virtgpu-host` developer when the Xen preview is published; until then it stays in the tracker, as do 03 to 06.

## Hosts and cleanup

| Host | Use | boot_id | KSM |
|---|---|---|---|
| aws2 (build host) | builds, fuzzing, harness runs | e8ad5338-df7d-4ce8-b79d-67546ebeb636 | on |
| aws4 nested lab dom0 | live two-domain run, package check | 67a87fa9-1d40-4abe-a6a0-7488be1aa60a | on at L0 |

All throwaway qubes on the `aws4` nested R4.3 lab were removed and verified absent (`qvm-ls`); the EXP-U34 R4.4 lab was queried read-only (`rpm -qa`, `dnf -C`); temporary git worktrees, `/tmp/exp-u35-fuzz-*` socket directories, and libFuzzer fork temp directories on `aws2` were cleaned up.
