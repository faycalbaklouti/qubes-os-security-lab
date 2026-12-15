# Proof results for the shipping tree (EXP-U35-F07, round 5)

Commit 3e917e432994e574d2e19345cb61130eae45f021, tree 798e8e38ebae66c3985c215412445c2cccc4ee20, on virglrenderer main
8b5ac358b3cb84253f0b853c5dcf22c1633a5af2. This is the tree the round-5 shape review recorded. The 1.3.0 arms use the
same hunk cherry-picked onto 1.3.0 (tree acf27e55c49f, unchanged since round 3). The no-free draft is the round-1 draft
rebased onto the same main (commit 21d96c62, tree 75d496ce510b; same patch-id as 7d4a4a71). The revert arm is
b936971b, whose tree equals main's (11076d3f280e).

Where and how: the project's CI image
registry.freedesktop.org/mesa/mesa/debian/x86_64_build:20260923-rust-cross--20261111-sccache--7415b871--aec7a6ce7bb38902c70641526f6611e27141784a
(clang 19.1.7) on aws4 (boot_id f5499e3c-8777-430a-b19c-e05bdad32330, KSM on, kernel 7.0.0-1021-aws), 14 Dec 2026
18:14-18:18 UTC, started only after `lab-capacity.sh 8` answered CAPACITY OK (18:14:22Z, private_labs 4/5). Run dir
/srv/e2e/runs/EXP-U35-F07-FABLE-r5 (inputs staged from work/aws4-r5, sha256 checked); logs copied to work/run-copy-r5.
Same harness files as round 3 (sha256 identical: fuzz_drm.c 6a9b7c33, verify_virgl.c d7b0349a, run-harness.sh 5c29cbf3).

Compared with the round-3 run (`compare_runs.py run-copy/logs/harness-run.log run-copy-r5/logs/harness-run.log`): 77
case and leak-check lines on each side; the only differences are the fault addresses in four ASan SEGV reports on
1.3.0 (address-space layout), with the same exit codes and RESULT lines.

| Case (GEM buffer, blob) | main 8b5ac358, and the patch reverted | main + patch (798e8e38) | 1.3.0 | 1.3.0 + patch |
|---|---|---|---|---|
| 4096, 65536, map + unmap | rc=3: create_blob=0, out_size=65536, unmap removed the next page (adj_after=0) | create_blob=-22 | rc=1, then ASan SEGV | -22 |
| 65536, 4096, map_fixed | rc=4: canary past the slot overwritten (0x4141414141414141) | -22, canary intact | same as main | -22 |
| 4096, 4097, map + unmap | rc=3: unmap removed the next page | -22 | ASan SEGV | -22 |
| 4096, 2^64-16 | accepted (`munmap` fails with EINVAL) | -22 | same | -22 |
| 4096, 65536, shareable | accepted | -22 | accepted | -22 |
| 4 GiB + 4096, 4096 | accepted | -22 | accepted | -22 |
| controls: 4096/4096, 256/4096, 65536/65536 map_fixed, 4096/4096 shareable, 4 GiB+4096 exact | rc=0, map and unmap clean | same | same | same |
| the fuzzer's 157-byte input | rc=0 | rc=0 | ASan SEGV | rc=0 |

Leak check (LeakSanitizer on): no leak on main + patch or 1.3.0 + patch for the rejected blobs; the no-free draft
leaks the 40-byte `amdgpu_object` from `amdgpu_object_create()` for each rejected blob ("SUMMARY: AddressSanitizer:
40 byte(s) leaked in 1 allocation(s)", oversize-unmap and shareable-oversize); accepted blobs leak nothing anywhere.

CI image jobs, main and main + patch, all exit 0: `debian/x86_64_build_amdgpu` (143 ninja steps); `mesa check meson`
(meson test: 9 Ok, 0 Fail); amdgpu renderer with clang, `-Dwerror=true` and `meson test` (9 Ok, 0 Fail); amdgpu
renderer alone (`-Dvrend=false -Dtests=false`) with clang and `-Dwerror=true`. `clang-format-diff-19 -p1` with
`src/drm/.clang-format` on the patch: 0 output lines.

`style_check.py` on commit 3e917e43: `--kind commit-msg --repo virgl/virglrenderer` 0 failures, 0 warnings;
`--kind shape --base 8b5ac358` 0 failures, 0 warnings.

Cleanup: every container ran with `--rm` (none left: `podman ps -a` shows no virgl-blob-size container); the build and
ci directories of both aws4 run dirs were removed at 18:22Z.
