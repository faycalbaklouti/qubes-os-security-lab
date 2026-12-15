# Proof results for the tree under review (EXP-U35-F07, round 3)

Commit 2ab81c407c6b142f398dbea2d6871891a8a1bf0a, tree ba2d71cae912d8849ac000b32333c896374c43f8, on virglrenderer main
9dd172116e7939ebb570b2b2f32633c968ca35e3. The harness tree "patched" (commit d26deb0aa706) has the same tree; only the
commit message changed after the run. The 1.3.0 arm is the same hunk cherry-picked onto 1.3.0 (tree acf27e55c49f).

Where and how: the project's CI image
registry.freedesktop.org/mesa/mesa/debian/x86_64_build:20260923-rust-cross--20261111-sccache--7415b871--aec7a6ce7bb38902c70641526f6611e27141784a
(clang 19.1.7) on an x86-64 build host, 14 Dec 2026 15:58-16:08 UTC. libvirglrenderer.a built with ASan and UBSan;
`verify_virgl.c` makes the calls a VMM makes; libdrm and libdrm_amdgpu are replaced by the mock in `fuzz_drm.c` (no
GPU). Full output: /srv/lanes/EXP-U35-F07-FABLE/work/proof/logs/harness-run.log and the folds in
/srv/lanes/EXP-U35-F07-FABLE/work/proof/traces.md.

| Case (GEM buffer, blob) | main, and the patch reverted | main + patch | 1.3.0 | 1.3.0 + patch |
|---|---|---|---|---|
| 4096, 65536, map + unmap | accepted; out_size=65536; `munmap(gem, 65536)` removed the next page (the shmem mapping) | -22 | accepted; same, then ASan SEGV | -22 |
| 65536, 4096, map_fixed | accepted; `mmap(slot, 65536, MAP_FIXED)`; canary past the slot overwritten | -22 | same as main | -22 |
| 4096, 4097, map + unmap | accepted; unmap removed the next page | -22 | accepted; ASan SEGV | -22 |
| 4096, 2^64-16 | accepted (`munmap` fails with EINVAL) | -22 | same | -22 |
| 4096, 65536, shareable | accepted | -22 | accepted | -22 |
| 4 GiB + 4096, 4096 | accepted | -22 | accepted | -22 |
| controls: 4096/4096, 256/4096, 65536/65536 map_fixed, 4096/4096 shareable, 4 GiB+4096 exact | accepted, map and unmap clean | same | same | same |
| the fuzzer's 157-byte input | runs clean | runs clean | ASan SEGV | runs clean |

Leak check (LeakSanitizer on): blobs the patch rejects leak nothing on main + patch and 1.3.0 + patch. The earlier
draft without the free (7d4a4a71) leaks the 40-byte `amdgpu_object` from `amdgpu_object_create()` for each rejected
blob ("SUMMARY: AddressSanitizer: 40 byte(s) leaked in 1 allocation(s)").

Builds in the CI image, main and main + patch, all exit 0: `debian/x86_64_build_amdgpu`; `mesa check meson` (9 Ok,
0 Fail); the amdgpu renderer with clang and `-Dwerror=true` plus `meson test` (9 Ok, 0 Fail); the amdgpu renderer
alone (`-Dvrend=false -Dtests=false`) with clang and `-Dwerror=true`. `clang-format-diff-19 -p1` with
`src/drm/.clang-format` on the patch prints nothing.

`style_check.py --kind commit-msg --repo virgl/virglrenderer` on the commit message: 0 failures, 0 warnings.
