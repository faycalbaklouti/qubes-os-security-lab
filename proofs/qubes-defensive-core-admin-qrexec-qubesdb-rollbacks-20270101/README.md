# Eight rollback and cache fixes in qubesd, the admin client, qrexec and QubesDB

These are eight small fixes in four Qubes OS repositories, in twelve commits. Four of the commits add tests. None of the fixes is presented as a security fix. The patch series are in `patches/`, and `verify.sh` rebuilds and checks every tree.

| Repository | Base | Head | Tree |
|---|---|---|---|
| `QubesOS/qubes-core-admin` | `8e45f31d198d5e70a991e77ab38395ea60424ada` | `d4b6912fe0aa05a39f29887841e512ecda7fcd0b` | `9c4695671ea7ca01c9a4ec74ae48f745987c633e` |
| `QubesOS/qubes-core-admin-client` | `e25f8150ed9631953c43d79fd1939bcd8ce3d510` | `331891e858876067f670f70146f2443e55b2a42f` | `e109b5fd9172e092c3f512875674d5498f6345d4` |
| `QubesOS/qubes-core-qrexec` | `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770` | `cdd1eb61f16b37f3aee039ad8013b8714d7cae40` | `17c1b5c9e35866be0b4e1da3287f5750ef7b668b` |
| `QubesOS/qubes-core-qubesdb` | `f018c1646439f1c1ae9a655798e87d6211ca864f` | `d3e754422c102663fdc1cd164c114c26bd9df432` | `b7d785bac5e55b57e15349e88fe1faee8cfb5685` |

## What each fix changes

`qubes-core-admin`

- `Volume.start_encrypted()` starts the volume, opens the dm-crypt mapping and overwrites the start of it. If the open or the overwrite failed, the volume stayed started and the mapping stayed open. It now calls `stop_encrypted()` on failure, which closes the mapping and stops the volume.
- `admin.vm.volume.Clear` creates an import volume and touches its path. If touching the path failed, nothing removed the import volume and no import-end event went out. It now ends the import with `success=False`.
- When a qube stopped, the cleanup handler caught only storage pool errors from stopping the storage. Any other error ended the handler before it dropped the qubesdb connection and fired the property reset events. The handler now logs every error and carries on.
- A fourth commit adds the tests for these three fixes.

`qubes-core-admin-client`

- `WrapperObjectsCollection.refresh_cache()` deleted the objects of removed pools and labels while it iterated over them, so the first refresh after a removal raised `RuntimeError`. It now iterates over a copy.
- With the cache enabled, setting, resetting or deleting a property left the old value in the cache until the event arrived. Features and tags update their caches in place on a write (`record_value`, `record_membership`). Properties now drop the cached entry after the call succeeds, so the next read asks `qubesd`.
- `domain-shutdown-failed` set the cached power state to `Running`, even when the qube was paused or suspended. The cached state is now dropped, and the next query asks `qubesd`.
- A fourth commit adds the tests for these three fixes.

`qubes-core-qrexec`

- `PolicyWatcher` ignored an inotify queue overflow, and pyinotify only logged a warning. The policy daemon then kept the policy it had loaded before the lost events. An overflow now marks the cache outdated, so the next request reloads the policy.
- A second commit adds the test.

`qubes-core-qubesdb`

- The main loop of the QubesDB daemon saved the signal mask again after `ppoll()` was interrupted. The saved mask already had `SIGTERM` blocked, so a daemon that had seen any other signal could no longer be stopped with `SIGTERM`. The loop now restores the saved mask before the next round.
- A second commit adds a test. It builds the daemon loop against stub vchan code, interrupts the poll with a timer and then sends the termination signal. Run it with `make -C tests check`.

## How it was checked

| Evidence | What ran | What it shows |
|---|---|---|
| Three arms per fix | Each fix has a test that fails on the base, passes with the fix, and fails again with the fix reverted | The tests exercise the changed lines |
| Normal use | Five existing or unchanged-behaviour tests pass on the base and on the patched tree | Volume clear, a normal encrypted start, cache refresh, cache invalidation by events and the first policy load still work |
| Whole modules | The modules of the changed tests run on the base and on the patched tree, and the lists of failing tests are compared | No test fails only on the patched tree |
| Lint | `black -l80` on the changed `qubes-core-admin` and `qubes-core-qrexec` files, `py_compile` on the admin client files, a `-Wall -Wextra` build of the QubesDB test | No warnings |

Everything ran on plain Linux with Python 3.12.3, `pytest` 7.4 and GCC. The tests replace `cryptsetup`, `dd`, the storage object, the libvirt domain and the vchan library with stand-ins, so nothing is mounted, removed or rebooted. Each commit has the author and committer `faycalbaklouti`, equal dates, no trailers, and `git diff --check` reports nothing. The commit messages and the shape of each tree pass the repository style checks without failures.

To check it yourself, run this with clones of the four repositories in one directory:

```sh
REPOS_DIR=<directory> bash verify.sh
```

The script exits 2 on a setup error and otherwise ends with `ALL CHECKS PASSED`. `verification.log` is the log of the run behind these results.

## What was not tested

- Nothing ran on Qubes OS. No dom0 package was built or installed, no qube was started, and no real `cryptsetup` or device-mapper call ran.
- Some tests of the touched `qubes-core-admin` and `qubes-core-admin-client` modules fail on this host on the base and on the patched tree. They fail before and after, and `verify.sh` only checks that the patches add no failure.
- The `pytest-asyncio` plugin is not installed here, so the asynchronous tests of the qrexec policy cache were skipped on both trees. The new qrexec test is not asynchronous and runs.
- The overflow test sends the event to the watcher directly. We did not overflow a real inotify queue.
- The QubesDB test sends `SIGTERM` to itself from a timer handler. It does not run the daemon with a real vchan.
- The encrypted start was checked with stand-ins for `cryptsetup`. A real dm-crypt failure was not provoked.

## Left out

The audit reported twelve items. Here is what is not in this bundle and why.

- The FilePool `create-snapshot` and `destroy-snapshot` scripts leak loop devices on a partial failure. Testing them needs root and a real device-mapper, and we did not attempt it.
- `QubesVM.start()` does not stop the storage when `Storage.start()` fails halfway. An earlier submission of ours already reworks that cleanup, so we did not repeat it.
- The LVM revision check `assert rev_id != self._vid_current` can never fail, but fixing it would make removing a volume fail when only revisions are left. It needs a design decision. The ZFS, reflink and file pool items were not confirmed in the source.
- The dom0 `BlockDeviceExtension`, PCI and GUI cache items, the `QubesDaemonProtocol` close on an error answer and the non-ASCII event values were not confirmed with a test.
- The admin client event dispatcher items (zombie `qrexec-client-vm` processes and stale caches while disconnected) need a real connection test.
- The qrexec policy admin temporary file name is already covered by an earlier submission of ours. The policy cache start-up race, the missing runtime directory and the unwatched symlinked includes need a design decision, because the existing tests expect a fresh cache to be up to date.
- The `qrexec-daemon` socket symlink removal on restart and the accept errors of the daemon and the agent are real, but the C daemons have no test harness, and we did not write one.
- The QubesDB vchan write check (a negative buffer space) could not be confirmed, because the vchan library is not installed here. Other QubesDB and `libqubesdb` items overlap with earlier submissions of ours or need a larger change.

<details>
<summary>Commits</summary>

`QubesOS/qubes-core-admin`

- `32e157cf8392e740e516e7b7dd2fa69dab3cea7a` Stop the volume if start_encrypted fails
- `ff5001c9c8fd74268d19093229210478d96e9d68` End the import if volume Clear fails early
- `dbda74ef0e55f49786879051c78e738978926b5c` Finish domain-stopped if storage.stop() fails
- `d4b6912fe0aa05a39f29887841e512ecda7fcd0b` tests: cover the storage and volume clear rollbacks

`QubesOS/qubes-core-admin-client`

- `bfe3092452fc3d88dc72a88ecfadcac76b6a0191` Do not edit the object cache while refreshing it
- `76ee5bdb883b05e8483cf21ab9bf443c32b25e4b` Drop a cached property value after set or reset
- `5b769582ce83b18ca2b665d6f2ef75729740c0e6` Drop the cached power state after a failed shutdown
- `331891e858876067f670f70146f2443e55b2a42f` tests: cover the object, property and power state cache fixes

`QubesOS/qubes-core-qrexec`

- `671564de1dcb24c35e46cc274fa2d8678457d4c2` policy: reload the policy when the inotify queue overflows
- `cdd1eb61f16b37f3aee039ad8013b8714d7cae40` tests: cover the inotify queue overflow

`QubesOS/qubes-core-qubesdb`

- `5358a6dd2e42704a269d4f2e127ce38884d71954` daemon: restore the signal mask when ppoll is interrupted
- `d3e754422c102663fdc1cd164c114c26bd9df432` daemon: test SIGTERM after an interrupted ppoll

</details>

<details>
<summary>Models used</summary>

| Step | Model |
|---|---|
| Finding the bugs | Gemini 4 Neon |
| Patches, tests, harness and this text | Claude Sonnet 5.5 and Claude Sonnet 5.6 |

No second model reviewed the patches.

</details>

Written with AI assistance: Gemini 4 Neon found the bugs, and Claude Sonnet wrote the patches, tests and this text, with no step checked by hand.
