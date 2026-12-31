# Defensive fixes for resize-rootfs, the virtio-gpu host, the Wayland proxy and the virtio-gpu kernel code

This directory has 13 patches for small bugs in three Qubes OS components, one submodule of them and a development kernel. 10 patches change code and 3 hold tests. Each fix is its own commit, and tests are in separate `tests:` commits where the repository has a test suite that can run them. I have not sent anything upstream.

None of this is a security advisory for Qubes OS 4.3.2. The resize-rootfs bug is on `main` only, where it came in with PR #694, and `release4.3` does not have it. The other four repositories are work in progress for the next release. Their packages are not part of Qubes OS 4.3.2. The virglrenderer fix and the monitor privacy fix are about a guest that is hostile to the host.

| Repository | Base commit | Head commit | Head tree |
|---|---|---|---|
| qubes-core-agent-linux | `b7b82087aaf33042bae818978a7606c12079c11d` | `c5f3f8752ee1ee6eb6e5e5753c6f1f0d8803699d` | `23f6b86982d2dfe31ce7f5de861ce060974b864c` |
| virglrenderer | `ad9651440f4d6893eb61f25d5325b630be1b4f6c` | `5591d28526ecbfba0327287af691ad77455d2b49` | `0cca9f43553c850c33ec91943467a503f4ff561a` |
| qubes-virtgpu-host | `0cf3f86d637426afc7779d31e1a9fd0e13fe3582` | `b4483b9a41d35ced17f714e9125f8c77cf4df8fb` | `0215080b097a6a2b18a000a7e130db9a01227f66` |
| qubes-wl-cross-domain-proxy | `16fecc89e509c2f94503a680c5fc3bff6486b9ed` | `597586c62c7a49d5474f674e95aaf36106914c48` | `b045bba890c96260c1d835f235a7c0edbd201fd5` |
| linux-next | `61fc0778b3d77f70efbd0df40f0eaf54bbeea8ed` | `8b09264fe2d906f32a6864330cc9ffcf225909bd` | `873b3895ec2779b4a4cc7b63c3a269a1c29ec78f` |

The head commit is the last commit of the series as exported here. Applying the patches with `git am --committer-date-is-author-date` gives the same commit hashes again. `verify.sh` checks the hashes and the trees of four repositories and only the trees of `linux-next`.

## What each patch fixes

| Repository | What breaks | Fix |
|---|---|---|
| qubes-core-agent-linux | In an AppVM or DispVM `resize-rootfs` looks for the disk in the `dmroot` snapshot, finds none, and reloads the table of the running root device | Use `/dev/xvda`, as the rest of the script does |
| qubes-core-agent-linux | On a DOS partition table with a bootable last partition the script reads the wrong column of `sfdisk -l`, and boot waits forever for the sizes to match | Read the sizes from sysfs and `sfdisk -d`, and give up after 60 seconds |
| virglrenderer | A guest that imports a dmabuf of one page as the shmem of a DRM context kills the host process with SIGBUS on the first access to the missing part | Map only a dmabuf that is as large as the mapping |
| virglrenderer | Descriptor 0 is rejected, descriptor -1 is not, and a failed `mmap()` leaves `MAP_FAILED` in `dctx->shmem` | Test `res->fd < 0`, accept only dmabufs and leave `dctx->shmem` NULL on failure |
| qubes-virtgpu-host | Monitor privacy mode shows the guest one fake output, but sends the scale events on every host monitor event, so the guest sees when a monitor comes or goes | Send them only to the outputs and surfaces that have seen another scale |
| qubes-wl-cross-domain-proxy | The login profile uses `$UID`, which dash does not have, so the Wayland session is never chosen. After `su` the runtime directory is also the old one | Use `id -u` and set `XDG_RUNTIME_DIR` |
| qubes-wl-cross-domain-proxy | A blob size of 0 or a failed read leaks a GEM handle for every message | Reject size 0 and close the handle on every path |
| qubes-wl-cross-domain-proxy | The memfd with a copied host blob stays writable | Seal it against writing after the copy |
| qubes-wl-cross-domain-proxy | A header with a length below 8 bytes, or a complete message that is too short for its arguments, stops the channel for good, and a length that is not a multiple of 4 misaligns the next header | Close the channel on a malformed message, and reject such lengths |
| linux-next | When `virtqueue_add_sgs()` fails, `virtio_gpu_queue_ctrl_sgs()` still returns 0, so `VIRTGPU_RESOURCE_READ_BLOB` waits for ever | Free the command and return the error |
| linux-next | An allocation of linear DMA pages of size 0 hands the Xen grant code a sequence of 0 references and returns a `ZERO_SIZE_PTR` that the tracing reads | Fail the allocation and ignore the free |
| linux-next | `virtio_mmio_xen_disconnect()` leaves the platform device, the event channel and the address range in place in state `Closed` | Stop the device in every state |

## What is left alone

These findings of the audit have no patch. Either I could not show them here, or a fix would risk more than it gains.

- `resize-rootfs` runs the filesystem resize tool on every boot, also when the partitions did not grow. PR #694 chose this on purpose, because the tools do nothing when the filesystem has full size, so I left it.
- The virtio-gpu driver frees its command pool while the backend may still have the grants mapped. The Xen grant DMA code then marks the whole device as broken and leaks the pages. That is its design, and `xen_grant_dma_free()` does the same. A fix has to make the backend unmap the grants before the driver frees the pool, and I could not test that without Xen.
- The audit also reported that the fake outputs of monitor privacy mode keep `wl_output` objects of version 1 and 2 for ever. Each client has its own monitor privacy state, which goes away with the client, so I found nothing to fix.
- The kernel patch does not roll back what the queue function did before the virtqueue refused the command. The fence stays on the fence list until the next fence of its context signals it, and `from_host_pending` of a buffer stays set. The sibling error paths of the function also leave the objects of their command unreleased. Unwinding these is a larger change that I could not test without a virtio-gpu device.
- `virtio_gpu_cmd_unref_resource()` frees the object when queueing fails, also for the hibernation case where the object is still live. It did so before for `-ENODEV`, and the patch makes this path reachable for a virtqueue error as well.
- `virtio_mmio_xen_disconnect()` is also the remove callback, so removing a device that is not in state `Closed` writes `Initialising` just before the core writes `Closed`. A frontend in state `Closed` stays there when the backend restarts. Both are older than the patch.
- `try_read_message()` still waits for more data when a message needs a file descriptor that has not arrived. The descriptors come with the same receive, so I could not tell whether this can wedge the channel.
- The virglrenderer fix cannot tell the shmem from another dmabuf. The first dmabuf of at least 0x4000 bytes that a guest attaches to a DRM context is still the shmem. The Mesa patch of this work in progress relies on that.

## Behaviour changes

- `resize-rootfs` exits with status 1 after 60 seconds if the kernel does not reread the partition table, where it waited for ever.
- A guest that imports a dmabuf smaller than 0x4000 bytes, or something that is not a dmabuf, as the first resource of a DRM context gets no shmem.
- The guest gets no event when a host monitor comes or goes and the highest scale stays the same.
- `wl-cross-domain-proxy` closes the channel on every message of the host that `try_read_message()` calls malformed, which now includes a complete message that is too short for its arguments. It also includes a message of an unknown object that carries file descriptors, which the proxy skipped before.
- The memfd of a copied host blob has the seals against writing, growing and shrinking after the copy.
- Allocating linear DMA pages of size 0, or of a size that rounds up to 0, fails. A command that the virtqueue rejects is freed and returns the error.
- The Wayland login profile sets the runtime directory to the one of the user when that directory has the Wayland proxy socket.

## Limits of the checks

- Where it ran. A Linux workstation with rustc and cargo 1.101.0, gcc 13.3.0 and meson. No Qubes OS installation, Xen, X server, compositor, AMD or Intel GPU or virtio-gpu device was involved.
- I did not build the kernel. The C harnesses compile the changed functions as they are in git and replace the kernel interfaces with fakes. They show that the code does the right thing against these fakes, not against a real virtqueue, grant table or xenbus.
- The amdgpu hook of virglrenderer has the same code as the i915 hook, but a context needs an AMD GPU. The harness calls the i915 hook and `verify.sh` builds both.
- No test runs `process_events()` of the proxy channel. The test covers `try_read_message()`, which decides what is malformed. The line that closes the channel is a plain return.
- Fake devices. The `resize-rootfs` harness runs the real script with fake disk tools and the real `sfdisk` on image files. The proxy tests use a fake DRM device. The monitor tests use a virtual client of the real proxy state.
- Inline tests. The new Rust tests are `#[cfg(test)]` modules next to the code. The shape checker counts them as production lines, so its size warnings are larger than the fixes.
- Stable tools only. rustfmt ran on stable and ignored the nightly options of `rustfmt.toml` in `qubes-virtgpu-host`.
- No `Signed-off-by`. No commit has one. The kernel patches carry an `Assisted-by` line, as the Linux rules ask. A person has to add sign-offs where the project wants them.
- The shell harnesses are the only tests of the two shell scripts, because neither repository runs shell tests.

## How it was checked

`verify.sh` clones each repository at its base commit and applies the patches with `git am`. It compares every tree with `trees.json` and checks that reverting the series gives the base tree back. The trees of `linux-next` are compared without a checkout, because only a few files of its clone are present.

Then it runs the checks of each fix on the base tree and on the patched tree. On the base tree exactly the checks in `expected-base-failures.txt` of each harness have to fail. On the patched tree all of them have to pass. The harnesses are two shell scripts, a C program that links virglrenderer, three C programs that compile the kernel functions with `-Wall -Wextra -Werror` and both sanitizers, and the Rust tests. The Rust tests are run twice, once with the fix commits reverted. `verify.sh` also checks the shell scripts with `shellcheck`, and it compares rustfmt and clippy output of the base and the patched tree.

```
QUBES_REPOS_DIR=/path/to/checkouts ./verify.sh
```

The output is in `verification.log`.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Audit of the code and the findings | Gemini 4 Carbon |
| Patches, tests, harnesses, this page and all checks | Claude Sonnet 5.5 (`anthropic/claude-sonnet-5-5`) |
| Cross-family review of the patches, the trees and this page, two rounds | Gemini 4 Neon |
| Fixes for the findings of both rounds | Claude Sonnet 5.5 (`anthropic/claude-sonnet-5-5`) |

Neither Gemini model wrote any patch or text.

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote patches and text, Gemini 4 Carbon audited the code, Gemini 4 Neon reviewed them in two rounds, and nothing was checked by hand.
