# Checks behind "Am I affected?" of the virglrenderer blob-size advisory

This folder holds the commands of the "Am I affected?" section of [advisory 11](../../advisories/04-community-projects/11-MEDIUM-virglrenderer-amdgpu-gem-blob-size.md), each run as written on 18 December 2026, and the check of the upstream fix state. The [blob-size proof folder](../virgl__virglrenderer__amdgpu-gem-blob-size/README.md) documents the bug and fix.

## 1. An AMD GPU on the host

```sh
cat /sys/class/drm/renderD*/device/uevent 2>/dev/null | grep -c '^DRIVER=amdgpu$'
```

It counts the render nodes that the amdgpu driver runs. It ran only on a build host without a GPU, where it printed `0` ([vmm-option-check.log](vmm-option-check.log)).

## 2. A virglrenderer library with the amdgpu map code

```sh
/sbin/ldconfig -p | awk '/libvirglrenderer\.so\.1/ {print $NF}' | xargs -r grep -c -H -a 'DRM_AMDGPU_GEM_MMAP failed'
```

It prints each virglrenderer library that the dynamic linker knows, with the number of times it contains the message `DRM_AMDGPU_GEM_MMAP failed`.

- Arch Linux, virglrenderer 1.3.0-2, in a container: `/usr/lib/libvirglrenderer.so.1:1`, exit status 0.
- Fedora 45, virglrenderer 1.3.0-2.fc45, in a container: `/lib64/libvirglrenderer.so.1:0`, exit status 123.
- Debian sid, libvirglrenderer1 1.3.0-1, in a container, as a non-root login user: `/usr/lib/x86_64-linux-gnu/libvirglrenderer.so.1:0`, exit status 123.
- Ubuntu 24.04, libvirglrenderer1 1.0.0-1ubuntu2, on the build host: `/lib/x86_64-linux-gnu/libvirglrenderer.so.1:0`, exit status 123.
- Fedora 45 without virglrenderer, in a container: no output, exit status 0.

[library-check-one-line.log](library-check-one-line.log) has every run. The exit status 123 comes from `xargs` when `grep` counts 0. The same log shows why the command calls `/sbin/ldconfig`: a normal user on Debian has no sbin folder in `PATH`, and the form with a bare `ldconfig` failed with `ldconfig: not found`.

Why that message tells the code apart ([map-function-origin.log](map-function-origin.log)):

- Commit 471447c8 ("drm/amdgpu: implement resource_map") added the message, and no earlier source has it. It is in `amdgpu_renderer_resource_map()`, the function that maps these blobs, in 1.3.0 and on main.
- 1.3.0 is the only release that contains that commit.
- The build compiles the file only with the amdgpu renderer, and the option that selects DRM renderers is empty by default.
- The message goes through `drm_err()`, which has no build switch around it, so a library with the function also has the text.

A count of 1 or more therefore means that the library is 1.3.0 or later, or carries that commit, and has the amdgpu renderer. The fix keeps the message, so the count can't detect it. On 18 December no release had the fix (below). The four distributions in [package-check.log](package-check.log) agree with the count: only the Arch library links `libdrm_amdgpu`.

- Arch Linux, virglrenderer 1.3.0-2: links `libdrm_amdgpu`, count 1.
- Fedora 45, virglrenderer 1.3.0-2.fc45: no link, count 0.
- Debian sid, libvirglrenderer1 1.3.0-1: no link, count 0.
- Debian 13, libvirglrenderer1 1.1.0-2: no link, count 0.

## 3. A VMM that offers the native context

```sh
ps -ww -eo args | grep -c '[d]rm_native_context'
```

It counts the running processes whose command line contains the QEMU option `drm_native_context`. Sleeping Python processes with the option on their command lines stood in for QEMU ([vmm-option-check.log](vmm-option-check.log)):

- With no stand-in, it printed 0.
- With one that has `-device virtio-gpu-gl,hostmem=4G,blob=true,drm_native_context=on`, it printed 1.
- With that one and a second one that has the same device in QEMU's JSON form, it printed 2.
- With both stopped, it printed 0.

A stand-in with a 3,115-byte command line and the option at its end was counted 0 by `ps -eo args` with `COLUMNS=80` exported, and 1 with `-ww`. The check sees only what `ps` shows, so it misses an option that QEMU reads from a `-readconfig` file. It counts the name alone. Check that the option is on.

## Fix state upstream

[upstream-fix-state.log](upstream-fix-state.log), 18 December 2026, 07:34 UTC:

- virglrenderer main is `b8fcefb946ad`, and the newest tag is 1.3.0. The check of the fix is in the msm and asahi renderers only.
- 11 merge requests were updated after 14 December. [mr-diff-check.log](mr-diff-check.log) reads their diffs and the diff of !1651, and prints each amdgpu file they change and each added line with `blob_size` or `ALIGN_POT`. Only !1651 changes an amdgpu file: 7 added lines in `amdgpu_renderer.c`, none of them about the blob size. !1708 adds a new ROCm renderer under `src/rocm/` with a size check of its own. A search for "blob size" over all merge requests finds none that adds the check to amdgpu.
- No issue was updated since 14 December.
- The virglrenderer-devel archive ends in September 2026.

## Files

Each log has the script that wrote it: `vmm-option-check.*`, `library-check-one-line.*`, `map-function-origin.*`, `package-check.log` with `run-package-check.sh` and `check-in-container.sh`, `upstream-fix-state.*` and `mr-diff-check.*`. The scripts need Podman, git, curl and network access. Nothing in these logs needed a replacement.

Models used: check scripts by Claude Fable 5.2 and Claude Opus 5.5, the runs of 18 December, the fix-state scripts and the text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
