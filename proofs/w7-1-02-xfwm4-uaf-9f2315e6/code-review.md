# Independent Cross-Family Code, Security, and Shape Review (`REV-PR27-UPSTREAM-CARBON-20261229`)

- **Target:** `QubesOS/qubes-desktop-linux-xfce4-xfwm4#27` (`QubesOS/qubes-issues#11505`, `[sec:low]`)
- **Repository checkout:** `/tmp/deep-races-20261227/fix-pr27-upstream/repo` (read-only verified)
- **Base commit (`origin/main`):** `4ff19c6e6061e5f4fcdc754cedd1512a5eaff76f`
- **Reviewed `HEAD`:** `92af8da8291626df697f034526015f6a64679524`
- **Reviewed `HEAD^{tree}`:** `1f151e5761b8d6e3b1abe2e0543f427d54d712de`
- **Writer models:** `ai-gateway-anthropic/claude-sonnet-5-6`, `ai-gateway-anthropic/claude-sonnet-5-5`
- **Reviewer model:** `ai-gateway/gemini/gemini-4-carbon`
- **Verdict:** `SHIP` (`shape_verdict`: `ship`, `blocking_findings`: `0`)
- **Repository guide read:** `qubes-code-quality/references/repos/qubes-desktop-linux-xfce4-xfwm4.md` and `references/families/desktop-ui.md` (`2026-12-29T11:57:00Z`)

## 1. Upstream 1:1 Backport, Packaging, and RPM Build Verification

1. **Verbatim upstream commit identity:**
   - `repo/0010-client-Fix-use-after-free-in-terminateCloseDialog.patch` (`3,972` bytes, SHA-256 `bedd270f721660aee3d6df00602463c467554863e2e96a42c9fdfea247537163`) is byte-for-byte identical to `/tmp/deep-races-20261227/fix-pr27-upstream/upstream-9f2315e6df34.mbox` and to `https://github.com/xfce-mirror/xfwm4/commit/9f2315e6df348a2c7a66f9231fb964cfaf2b9359.patch` (fetched live during this review).
   - Compared against `https://gitlab.xfce.org/xfce/xfwm4/-/commit/9f2315e6df348a2c7a66f9231fb964cfaf2b9359.patch` (`3,984` bytes): every header, commit message line, diffstat, file index, and diff hunk is identical; the only difference is GitLab's trailing `-- \nGitLab\n` mail signature.
   - Upstream authorship (`correctmost <11866-correctmost@users.noreply.gitlab.xfce.org>`, `Thu, 26 Jun 2025 08:26:14 -0400`) is preserved intact.
2. **Packaging lists (`xfwm4.spec.in` and `series-debian.conf`):**
   - `xfwm4.spec.in` adds `Patch9: 0010-client-Fix-use-after-free-in-terminateCloseDialog.patch` directly after `Patch8:`. `version` (`4.18.0`), `rel` (`4`), `Epoch:` (`1000`), and `%changelog` (`@CHANGELOG@`) are untouched (`C2.8`).
   - `series-debian.conf` adds `0010-client-Fix-use-after-free-in-terminateCloseDialog.patch` directly after `0009-Keep-state-files-only-when-SaveOnExit-is-true.patch` and before the pre-existing stale `0009-XXX-Reduce-error-trap-leak.patch` entry, matching commit `45fb594` and section 2 of the repository guide ("keep any cleanup in its own commit").
3. **Independent `rpmbuild -bp` (`--fuzz=0`) and `rpmbuild -bb` check:**
   - Verified `work/xfwm4-4.18.0.tar.bz2` against `repo/xfwm4-4.18.0.tar.bz2.sha512` (`1003bb1ca5254221a5d56ffcb51c12cd...`, exact match).
   - Ran an ephemeral Fedora 41 container (`localhost/w7-1-02-xfwm4-build:f41`) with `/tmp/deep-races-20261227/fix-pr27-upstream/repo` mounted `:ro`:
     - `patch -p1 --fuzz=0 --no-backup-if-mismatch --verbose` after `0001..0009`: `src/client.c` Hunk #1 succeeded at 1556 (offset 171 lines) and Hunk #2 at 1816 (offset 127 lines); `src/client.h` Hunk #1 succeeded at 338 (offset 2 lines); `src/terminate.c` Hunks #1 and #2 succeeded at 49 and 147 (offset 0). Zero fuzz on all 5 hunks.
     - `rpmbuild -bp` exited `0`, running `/usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f` cleanly across all 10 patches (`Patch0`..`Patch9`).
     - `rpmbuild -bb` exited `0` on both base (`4ff19c6e...`) and patched (`HEAD`), producing `xfwm4-4.18.0-4.fc41.x86_64.rpm`. Compiler warning count is `11` on base and `11` on patched, with identical normalized warning lines (`0` warnings in `terminate.c`, `0` new compiler warnings).

## 2. C Lifecycle and Security Analysis

- **Vulnerability mechanism on `xfwm4-4.18.0`:** When `_NET_WM_PING` times out after a close request (`netwm.c:1481`), `terminateShowDialog(Client *c)` spawns `helper-dialog`, wraps `c->dialog_fd` in a `GIOChannel`, attaches `terminateProcessIO` with `user_data = c` via `g_io_add_watch_full` (`G_IO_IN | G_IO_HUP | G_IO_ERR | G_IO_NVAL`), and drops the returned `guint` source ID. If the client window unmaps or is destroyed while the dialog is open, `clientUnframe` -> `clientFree(c)` kills `c->dialog_pid`, closes `c->dialog_fd`, and calls `g_free(c)` without detaching the `GSource`. On the next main-loop dispatch, GLib wakes with `G_IO_NVAL` on the closed descriptor (or monitors a reused descriptor) and invokes `terminateProcessIO` -> `terminateCloseDialog(c)` on freed heap memory (`1704` bytes), reading `c->dialog_pid` and `c->dialog_fd`, writing `0` and `-1` into the freed chunk, killing `dialog_pid` a second time, and closing `dialog_fd` a second time.
- **Correctness of `9f2315e6df34` on `4.18.0` + Qubes patches `0001..0009`:**
  - `terminateShowDialog` (`src/terminate.c:119`) rejects re-entry when `c->dialog_pid > 0`, so `c->dialog_watch_id` cannot be overwritten while a dialog watch is live.
  - `terminateCloseDialog` (`src/terminate.c:38-56`) has a single caller across the entire source tree: `terminateProcessIO` (`src/terminate.c:95`), right before `return FALSE;`. Zeroing `c->dialog_watch_id = 0` without calling `g_source_remove` there is sound because returning `FALSE` (`G_SOURCE_REMOVE`) removes the dispatching `GSource`; if the user clicked "Yes" ("End Process"), `clientTerminate` -> `clientKill` issues an asynchronous `XKillClient` (`src/client.c:2861`), and `clientFree` runs later on `UnmapNotify`/`DestroyNotify` with `dialog_watch_id == 0`, avoiding removal of a stale/reused source ID.
  - When `clientFree` runs while the dialog is still open (`src/client.c:1551-1564`), `g_source_remove(c->dialog_watch_id)` destroys the `GSource` and unrefs the `GIOChannel` before `g_free(c)`. Because `g_io_channel_unix_new` sets `close_on_unref = FALSE`, unreffing the channel after `close(c->dialog_fd)` does not double-close `c->dialog_fd`.

## 3. ASan and Installed-RPM `strace` Verification

- Verified all six SHA-256 artifact hashes in `/tmp/deep-races-20261227/fix-pr27-upstream/` (`xfwm4-patched-fc41`, `xfwm4-base-fc41`, patched/base RPMs, patched/base ASan `xfwm4` binaries) against `summary.md` and audited the 5-scenario logs (`destroy`, `unmap`, `dialog-actions`, `responsive`, `churn`) in `out/`.
- Independently re-ran `destroy` and `responsive` in a clean ephemeral Fedora 41 container (`/work` mounted `:ro`):
  - `rev-base-asan`: `destroy` exited with `AddressSanitizer: heap-use-after-free` (`READ of size 4` at `src/terminate.c:42` in `terminateCloseDialog`, `1620` bytes inside `1704`-byte `Client` freed by `clientFree` at `src/client.c:1560`); `responsive` passed cleanly (`0` sanitizer reports, `0` GLib criticals).
  - `rev-patched-asan`: `destroy` and `responsive` both passed (`test=0`, `xfwm4=0`, `sanitizer=0`, `glib=0`, no leaked fds or `helper-dialog` processes).
  - `rev-base-rpm` (installed RPM under `strace -f -e trace=kill,close`): `destroy` recorded two `kill(447, SIGKILL) = 0` calls and `close(12) = -1 EBADF`; `responsive` passed cleanly.
  - `rev-patched-rpm` (installed RPM under `strace -f -e trace=kill,close`): `destroy` recorded a single `kill(650, SIGKILL) = 0` and zero failing `close()` calls; `responsive` passed cleanly.
- Audited `live-qube-stall-4.3.2.log`: confirms a qube stalling a split `libvchan_send` window-name payload for 7 seconds causes `qubes-guid` to miss `_NET_WM_PING` on stock Qubes OS 4.3.2 (`xfwm4-4.18.0-4.fc41.x86_64`), spawning `helper-dialog` in dom0 when the window is closed. Both `summary.md` and `prose/*` accurately separate the live stock trigger from the container ASan reproduction.

## 4. `style-check` Verification

- `style-check --kind shape --git /tmp/deep-races-20261227/fix-pr27-upstream/repo --base 4ff19c6e6061e5f4fcdc754cedd1512a5eaff76f`:
  - `INFO tree: 1f151e5761b8d6e3b1abe2e0543f427d54d712de`
  - `result: 0 failures, 0 warnings` (exit `0`)
- `style-check --kind commit-msg --repo QubesOS/qubes-desktop-linux-xfce4-xfwm4` on `HEAD` commit message:
  - `INFO subject: 57 characters`
  - `result: 0 failures, 0 warnings` (exit `0`)

## 5. Removal-Only Shape Review (`C5.5`) on Tree `1f151e5761b8d6e3b1abe2e0543f427d54d712de`

1. **Smallest change that fixes the symptom, and whether the diff does only that:**
   In an upstream-tarball wrapper repository (`qubes-desktop-linux-xfce4-xfwm4.md` section 2), the smallest maintainable change is backporting Xfce's merged commit `9f2315e6df348a2c7a66f9231fb964cfaf2b9359` unchanged as `0010-client-Fix-use-after-free-in-terminateCloseDialog.patch` (+109 lines; +14/-4 C lines inside the patch) and registering it in `xfwm4.spec.in` (+1 line) and `series-debian.conf` (+1 line). The diff does only that (`3 files changed, 111 insertions(+)`).
2. **Owner of the state and every place in the diff that computes, filters or schedules the same thing, with file and line:**
   `struct _Client` (`src/client.h:341`) owns `dialog_watch_id`. `clientFrame` (`src/client.c:1819`) initializes `c->dialog_watch_id = 0`; `terminateShowDialog` (`src/terminate.c:150-153`) stores the `g_io_add_watch_full` source ID; `terminateCloseDialog` (`src/terminate.c:52-55`, called only from `terminateProcessIO` at `src/terminate.c:95` right before `return FALSE`) resets `c->dialog_watch_id = 0`; and `clientFree` (`src/client.c:1559-1562`) removes the active watch via `g_source_remove(c->dialog_watch_id)` before `g_free(c)`. Duplication counts across `src/`: `g_source_remove`: `16` on base, `17` on patched (+1 in `clientFree`); `g_io_add_watch_full`: `1` on base, `1` on patched; `terminateCloseDialog`: `3` on base, `3` on patched. At the packaging layer, the patch file is listed once in `xfwm4.spec.in:23` (`Patch9:`) and once in `series-debian.conf:10`, as required by `.qubesbuilder` for RPM and Debian quilt builds.
3. **Existing helper, constant or fixture that already does part of it, and what was searched:**
   Searched `src/client.c`, `src/client.h`, `src/terminate.c`, `src/netwm.c`, `xfwm4.spec.in`, and `series-debian.conf`. The upstream patch reuses GLib's `g_source_remove()` and follows the exact per-`Client` `guint *_id` removal pattern already present in `clientFree` (`src/client.c:1483-1507` for `blink_timeout_id`, `icon_timeout_id`, `frame_timeout_id`, and `xsync_timeout_id`). Packaging reuses `%autosetup -p1` (`xfwm4.spec.in:44`) and `debian-quilt` (`series-debian.conf`). The repository has no test fixtures.
4. **Hunks, branches and tests to delete:**
   None. No test files or harness scripts were added to the repository tree, and altering any hunk of `0010-client-Fix-use-after-free-in-terminateCloseDialog.patch` would diverge from upstream commit `9f2315e6df348a2c7a66f9231fb964cfaf2b9359`.
5. **Changes beyond the bug:**
   None. `version`, `rel`, `Epoch:`, `%changelog`, `debian-pkg/debian/changelog`, and the pre-existing stale `0009-XXX-Reduce-error-trap-leak.patch` line in `series-debian.conf` are untouched.

- **Shape verdict:** `ship`

## 6. Non-Blocking Notes for the Judge

- **Patch number collision with open PRs `#26` and `#28`:** `QubesOS/qubes-desktop-linux-xfce4-xfwm4#26`, `#27`, and `#28` all allocate `0010-*.patch` / `Patch9:`. Whichever PR merges after the first will need a patch rename (`0011` / `Patch10:`, `0012` / `Patch11:`) and a new shape review for its updated tree hash (`C5.4`).
- **Pre-push checklist:** Commit the proof folder and substitute `PROOF_COMMIT_SHA` in `prose/pr27-body.md` and `prose/issue-11505-body.md`, OpenPGP-sign `HEAD` while confirming `git rev-parse HEAD^{tree}` remains `1f151e5761b8d6e3b1abe2e0543f427d54d712de`, and list `Gemini 4 Carbon` in the proof-page model table and PR disclosure sentence.
