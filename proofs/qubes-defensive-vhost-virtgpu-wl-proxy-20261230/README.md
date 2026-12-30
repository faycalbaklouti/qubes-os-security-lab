# Defensive fixes for qubes-vhost-frontend, qubes-virtgpu-host and qubes-wl-cross-domain-proxy

This series makes the virtio-gpu stack that ships as a technical preview harder to crash or misuse from a guest. It has 20 patches in three repositories. Each fix is its own commit, and where a test could run offline, the test is a separate commit after it.

None of these components is enabled in Qubes OS 4.3.2. The items are hardening and reliability fixes, not security advisories, and none of them is claimed as a demonstrated security issue. Every commit is by `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` with no trailers.

## What is in the series

| Patch | Repository | What it changes |
|---|---|---|
| 01a, 01b | qubes-vhost-frontend | Rejects a guest-chosen MMIO base whose 0x200-byte range wraps around the address space or overlaps another device of the guest. If `setup_ioreq()` fails later, the device is closed and dropped instead of staying half set up. |
| 02a, 02b | qubes-vhost-frontend | Leaves an access to `QUEUE_NOTIFY` to the kernel only when the ioeventfd takes it: a 4-byte write whose low 16 bits are a valid queue index, the same match as `ioeventfd_interrupt()` in the Linux privcmd driver. Reads and other widths used to stay unanswered and blocked the VCPU. |
| 03a | qubes-vhost-frontend | No more `unwrap()` on event fd creation and `XenInterrupt::new()` while the global guest list is locked. The ioeventfds are removed again when setup fails, including when creating an event fd fails in `XenMmio::new()` after some queues were registered. `setup()` removes them from the device it owns without duplicating the event fds, `clone_kicks()` returns an error instead of panicking when the fd table is full, and `clear_ioeventfds()` tries every queue before returning the first error. |
| 04a | qubes-virtgpu-host | `xxx-start-virtgpu` used `ulimit -f` (maximum file size) where the open file limit `-n` was meant. |
| 05a, 05b | qubes-virtgpu-host | Without `--gpu-device` the sandbox gave read, write and ioctl access to the whole `/dev/dri`. Now the directory is only listed and file access goes to `renderD*` nodes. |
| 06a | qubes-virtgpu-host | A `QUBES_BLOB_READ` returns at most 4 MiB, and only from blobs that are readable shared memory. |
| 07a, 07b | qubes-virtgpu-host | `CMD_SUBMIT_3D` counts the in-fence ids in its size check and refuses command buffers over 16 MiB before allocating. |
| 08a, 08b | qubes-virtgpu-host | An `OkCapset` response that does not fit the descriptors now fails instead of reporting bytes that were never written. |
| 09a | qubes-virtgpu-host | wl-secproxy no longer lets a cursor surface become a drag icon, which raised its size limit from 64 to 256 pixels. |
| 10a | qubes-virtgpu-host | wl-secproxy keeps only the latest `set_anchor_rect` and `set_parent_size` of a positioner instead of queueing all of them. |
| 11a, 11b | qubes-wl-cross-domain-proxy | A message whose header says it is complete, but whose arguments need more bytes, is now malformed. Before, the parser asked for more data and parsed it again, taking another file descriptor from the queue on each pass. |
| 12a, 12b | qubes-wl-cross-domain-proxy | `write_to_buffers()` fails for a message over 65535 bytes instead of cutting its size field to 16 bits. |
| 13a | qubes-wl-cross-domain-proxy | `import_memfd_via_udmabuf()` closes the GEM handle when `get_resource_info()` fails. |

The patches apply with `git am` in file order per repository: the vhost-frontend patches are 01 to 03, virtgpu-host 04 to 10, and wl-cross-domain-proxy 11 to 13.

## What was run

`verify.sh` clones each repository at its base commit, applies the patches one by one and checks every commit. The full output is in `verification.log` and ends with `RESULT: all checks passed`. Per commit it checks:

* the tree equals the one recorded in `trees.json`
* author and committer are the identity above and there is no `Co-authored-by` or `Signed-off-by`
* `cargo check --all-targets` adds no warning
* `cargo fmt --all -- --check` is clean
* `cargo test` passes

For each tests patch, the script also applies it on the tree before its fix and expects `cargo test` to fail. Three of them (01b, 02b, 05b) fail to compile there, because they call the helper the fix adds. The other four (07b, 08b, 11b, 12b) compile and fail an assertion on the old behavior.

`wl-cross-domain-proxy` already has one dead-code warning on its base commit, which the series does not change. Clippy already reports errors on the base commits of the vhost frontend and of one helper crate in virtgpu-host, so the script does not use it as a gate. For the vhost frontend the number of clippy findings is 20 before and after the series. Shellcheck reports the same four findings on `xxx-start-virtgpu` before and after 04a.

The last run set `MIN_FREE_GIB=10`, because the workstation had 14 GiB free and the script's default guard asks for 15. The script keeps its scratch clones and build output in a directory of its own, which it deletes on exit.

## What was not tested

All runs happened on a plain Linux workstation with Rust 1.101. There was no Xen, no DRM render node and no Wayland compositor, so none of the fixes was exercised end to end.

| Patch | How far it was checked |
|---|---|
| 01a | The range check has unit tests. The rollback after a failed `setup_ioreq()` compiles but was not run. |
| 02a | The predicate has unit tests, including data with the upper 16 bits set. It copies the match of `ioeventfd_interrupt()` in `drivers/xen/privcmd.c` as in current Linux mainline, which was read for this revision. The kernel that runs in a Qubes OS dom0 was not compared. |
| 03a | Compiles only. It needs `/dev/xen` and a guest to fail on purpose, and the full file descriptor table case needs a guest at the limit. There is no test commit for it. |
| 04a | `bash -n` and shellcheck only. |
| 05a | Listing of render nodes has unit tests. The Landlock rule itself was not applied, and startup on an i915 GPU was not tried. |
| 06a | Compiles only. It needs a live rutabaga resource. Blobs that the host maps write-only, or that are not shared memory, are now refused, which could matter for a setup the audit did not cover. |
| 09a, 10a | Compile only. They need a live connection to the proxy. |
| 13a | Compiles only. It needs `/dev/udmabuf` and a virtio-gpu DRM device. |

Some points from the audit notes are not changed here. These are the `/sys` read access in the sandbox, the missing Landlock scopes for signals, abstract sockets and network, and the retained host Wayland socket. The others are the alignment check of the base address, the `O_NOFOLLOW` handling of the backend socket, the popup decoration update when a toplevel moves, and the privcmd range check in the Linux kernel. Each needs a design decision or a change outside these three repositories.

Each fix commit changes between 2 and 101 lines (insertions plus deletions). The largest is 03a, which touches four files because four failure paths needed the same cleanup. Next comes 10a with 46 lines, which replaces a queue with two `Option` fields.

## Style check notes

The style checker reports no failure for any commit message or for the three series, and `style-check-r2.log` has the full output. The remaining warnings are these.

The size warnings add up the independent fix commits of one repository, which change 2 to 101 lines each. The repeated-statement and copy warnings all point into new unit tests. Those repeat the setup lines of the existing tests next to them, for example the mock queue in `protocol.rs`. The same goes for the list of similar asserts in the `mmio.rs` test. The repeated `return Err(ErrInvalidParameter)` in `renderer.rs` are the two separate refusals in 06a, one for the access mode and one for the handle type.

## Files

* `01a-*.patch` to `13a-*.patch`: the series, each file one commit as made by `git format-patch`
* `series.txt`: order, kind and resulting tree of each patch
* `trees.json`: base commit and tree, plus fix and test commit and tree for each item
* `verify.sh`: the check described above, with `REPOS` pointing at read-only clones of the three repositories
* `verification.log`: output of the last run
* `style-check-r2.log`: output of the style checker for every commit message and every series

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding the issues in the audit | Gemini 4 Neon |
| First review round of the code and shape of the series | Gemini 4 Neon |
| Patches, tests, commit messages and this text, including the second round of fixes to 01a, 02a, 02b and 03a | Claude Sonnet 5.5 |
| Second review round of the revised vhost-frontend patches | Gemini 4 Carbon |
| Build, test and style checks | scripts, run by Claude Sonnet 5.5 |

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patches and text, Gemini 4 Neon found the issues and reviewed the first round, and Gemini 4 Carbon reviews the second.
