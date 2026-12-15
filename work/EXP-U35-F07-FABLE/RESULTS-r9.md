# Final proof run r9 (15 Dec 2026)

Written by Claude Opus 5.5 at 14:30 UTC from the run logs in work/run-copy-r9. This is the run on the commit proposed for the merge request, after shape round 10 passed its tree.

## What ran

- Commit under test: ff1e0496d8c4d99d081c75479b01227925a0dec2 (tree 16a0432ce6a57363b9a2a393eabfedb1cbe25702) on main 00f0626ffb5f93f7b5afbb082f2cae5ac98f6c18. Upstream main was unchanged at 14:23 UTC (git ls-remote).
- Host: aws2 (qubes-lab-aws2), boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636, kernel 6.8.0-155-generic, KSM on (ksm_run=1). aws4 and aws3 both answered CAPACITY WAIT (private_labs 5/5) at 14:07 UTC, so run.sh used aws2 at nice 19, as the lane rules allow for small builds. No timing or memory is measured, so KSM has no effect on these results.
- Image: the project's CI image, registry.freedesktop.org/mesa/mesa/debian/x86_64_build:20260923-rust-cross--20261111-sccache--7415b871--aec7a6ce7bb38902c70641526f6611e27141784a, Podman 4.9.3 as root. Compiler: Debian clang 19.1.7.
- Inputs were checked by sha256 after staging (STAGED-OK). The patched tree's diff is byte-identical to `git diff origin/main ff1e0496` (cmp).
- Trees: main 00f0626f (tree 4ef0a657); patched ff1e0496 (tree 16a0432c); reverted 7b869275 (tree 4ef0a657, the same as main); 1.3.0 ca50e008 (tree f37621c2); 1.3.0-patched e6304f98 (tree acf27e55, the same tree as in r7); draft-no-free e75d2e55 (tree 1f5e6928, the same tree as in r7; harness only: the check without the free).
- Driver: work/run-r9/run.sh (prepare.sh staged the inputs at 13:56 UTC), run-all.sh, run-harness.sh and run-ci.sh byte-identical to r7.

## Results

Driver: harness exit=0; the 8 CI jobs and clang-format all exit 0; run-all exit=0. Times: 14:07:05-14:11:26 UTC.

| Case | main, reverted | 1.3.0 | patched, 1.3.0-patched |
|---|---|---|---|
| oversize-unmap (4 KiB buffer, 64 KiB blob) | rc=3: out_size=65536, adj_after=0 | rc=1: the same, then ASan SEGV | create_blob=-22 |
| undersize-map-fixed (64 KiB buffer, 4 KiB blob) | rc=4: canary overwritten | rc=4 | create_blob=-22, canary intact |
| unaligned-blob 4097, huge-blob 2^64-16, shareable-oversize, large-buffer-mismatch | accepted (unaligned: rc=3) | accepted (unaligned: SEGV) | create_blob=-22 |
| control-exact, control-page-rounded, control-map-fixed-exact, control-shareable-exact, control-large-buffer-exact | rc=0 | rc=0 | rc=0, unchanged |
| fuzzer-input-157B | rc=0 | rc=1, ASan SEGV | rc=0 |

LeakSanitizer: no leak on main, patched or 1.3.0-patched for the rejected blobs and the control. draft-no-free: "40 byte(s) leaked in 1 allocation(s)" with amdgpu_object_create in the leak stack, for both rejected blobs; its control is clean.

CI image jobs on main and patched (all exit 0): debian/x86_64_build_amdgpu; mesa check meson (Ok 9, Fail 0); amdgpu with -Werror and meson test (Ok 9, Fail 0); amdgpu with vrend and the tests off, with -Werror (venus stays on in that build). Meson-log warning lines are the same on both trees (2, 0, 0, 0). clang-format-diff-19 on the patch: 0 output lines.

Compared with r7 (compare_runs.py on the two harness-run.log files): 77 of 77 result lines compared, 4 differ, all of them the ASan fault addresses of the 1.3.0 SEGVs.

## Publish folder

work/pf-r9/virgl__virglrenderer__amdgpu-gem-blob-size: 132 files. The harness files are byte-identical to the ones that ran (cmp) and to pf-r7 (sha256). Logs are the scrubbed copies from make_traces.py: no host name, boot id, KSM state, kernel string, lab path or lane ID (grep over the folder).
