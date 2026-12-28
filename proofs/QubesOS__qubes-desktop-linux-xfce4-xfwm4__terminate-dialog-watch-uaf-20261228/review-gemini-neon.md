# Independent Cross-Family Code & Removal-Only Shape Review: W7-1-02 (`QubesOS/qubes-desktop-linux-xfce4-xfwm4`)

- Reviewer model: Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, cross-family against Claude Sonnet 5.6 / 5.5 author)
- Date: 2026-12-28
- Scope: Read-only audit of `/tmp/deep-races-20261227/fix-w7-1-02-xfwm4-uaf/repo` (`origin/main..HEAD`) against `/tmp/deep-races-20261227/w7/triage-w7-1-neon.json`, `/root/.omo/agent/skills/qubes-code-quality/SKILL.md`, and `/root/.omo/agent/skills/qubes-code-quality/references/repos/qubes-desktop-linux-xfce4-xfwm4.md`
- **VERDICT: SHIP** (`shape: ship`, `overall: ship`)

## Reviewed Tree and Commit Metadata

| Field | Value |
|---|---|
| Repository | `/tmp/deep-races-20261227/fix-w7-1-02-xfwm4-uaf/repo` (clean working tree, unmodified) |
| Branch | `fix/terminate-dialog-watch-uaf` |
| Base (`origin/main`) | `4ff19c6e6061e5f4fcdc754cedd1512a5eaff76f` |
| Reviewed commit (`HEAD`) | `32d0ce06200cfe6044f962913f93312001370b4b` (1 commit on `origin/main`) |
| **Reviewed tree (`git rev-parse HEAD^{tree}`)** | **`8b43972d6e5e87b2c7e52519234405cfcf499d56`** |
| Author / Committer | `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` |
| Trailers (`Co-authored-by` / `Signed-off-by`) | None in outer commit or inner `.patch` header |
| OpenPGP signature | Unsigned (`N`), expected until judge signs at submission time (C5.4) |
| Packaging files touched | `0010-Fix-use-after-free-in-the-terminate-dialog-watch.patch` (+100), `xfwm4.spec.in` (+1), `series-debian.conf` (+1) |
| C diff size inside `0010-*.patch` | `src/client.c` (+2/-8), `src/client.h` (+1), `src/terminate.c` (+9/-4): 12 insertions, 12 deletions (24 changed non-test lines; C3.1 threshold 30) |
| Patch SHA256 (`repo/0010-*.patch`) | `0052878f38804badfe6894759b9e7870e70cd5beabe2efc65b893e6929e8aa9c` |
| Exported patch (`patches/0001-*.patch`) | `f22c845f444371521018a1a41562121dd7cde2c5a26f11a2e5b4159fc14c7cf5` (matches `git format-patch -1 --stdout HEAD` byte-for-byte) |

## 1. Line-by-Line Code and Packaging Audit

- **Packaging (`xfwm4.spec.in`, `series-debian.conf`, `version`/`rel`/changelogs):**
  - `xfwm4.spec.in` adds `Patch9: 0010-Fix-use-after-free-in-the-terminate-dialog-watch.patch` directly after `Patch8:` in the `%autosetup -p1` patch block, matching the repository guide.
  - `series-debian.conf` inserts `0010-Fix-use-after-free-in-the-terminate-dialog-watch.patch` directly after `0009-Keep-state-files-only-when-SaveOnExit-is-true.patch` and leaves the pre-existing stale `0009-XXX-Reduce-error-trap-leak.patch` line untouched, following the repository guide. Running `./debian-quilt` produces the exact 10-patch `series` ending in `0010-...` and preserves a trailing newline.
  - `version`, `rel`, `Epoch:`, `%changelog`, and `debian-pkg/debian/changelog` are untouched (C2.8).
  - The inner C patch applies with `--fuzz=0` and passes `git apply --check --whitespace=error` on `xfwm4-4.18.0` + `0001..0009` (and dry-runs cleanly with `--fuzz=0` on `xfwm4-4.20.0`).
- **C fix (`src/client.h`, `src/terminate.c`, `src/client.c`):**
  - `src/client.h`: adds `guint dialog_watch_id;` beside `dialog_pid` and `dialog_fd`. `Client` is allocated in only one place in the entire codebase (`src/client.c:1795`, `g_new0 (Client, 1)`), so `dialog_watch_id` starts at `0` without a redundant zeroing line in `clientFrame()` (consistent with Qubes patch `0004-Don-t-reset-client-struct.patch`).
  - `src/terminate.c`: `terminateShowDialog()` stores the non-zero source ID returned by `g_io_add_watch_full()` in `c->dialog_watch_id`. Because `terminateShowDialog()` guards `if (c->dialog_pid > 0) return FALSE;` and sets `dialog_pid`, `dialog_fd`, and `dialog_watch_id` together while `terminateCloseDialog()` clears all three together, a second watch cannot overwrite an active one.
  - `terminateCloseDialog()` removes `c->dialog_watch_id` with `g_source_remove()` and clears it to `0` before killing `c->dialog_pid` and closing `c->dialog_fd`. Removing the watch before `close (c->dialog_fd)` detaches the `GPollFD` from the `GMainContext` before releasing the descriptor.
  - **GLib `GSource` self-removal safety (zero critical warnings):** When `terminateProcessIO()` runs on normal dialog output (`Keep Waiting` / `End Process`) or `G_IO_HUP`, `clientTerminate(c)` only sends `kill(c->pid, SIGKILL)` and `XKillClient()` inside `myDisplayErrorTrapPush`/`PopIgnored` (it never frees `c` synchronously or re-enters event dispatch). `terminateProcessIO()` then calls `terminateCloseDialog(c)` while its own `GSource` is dispatching. GLib keeps a dispatching source attached to the default `GMainContext` until dispatch returns, so `g_source_remove(c->dialog_watch_id)` finds the source cleanly, marks `SOURCE_DESTROYED`, unlinks it, and returns `TRUE` with zero warnings; when `terminateProcessIO()` returns `FALSE`, `g_main_dispatch()` checks `!SOURCE_DESTROYED(source)` and does not double-destroy. Setting `c->dialog_watch_id = 0` ensures a subsequent `clientFree(c) -> terminateCloseDialog(c)` is a clean no-op. This matches xfwm4's existing idiom in `src/xsync.c:168-199` (`clientXSyncTimeout` -> `clientXSyncClearTimeout`). Verified empirically with `G_DEBUG=fatal-criticals`.
  - `src/client.c`: adds `#include "terminate.h"` in alphabetical order and replaces the duplicated 8-line `kill`/`close` block in `clientFree()` with `terminateCloseDialog (c);`.
  - **Comparison with upstream Xfce commit `9f2315e6df34`:** Upstream fixed the same bug for 4.21 (issue 822 / MR 170; absent from 4.18.0 and 4.20.0) by keeping the duplicated `kill`/`close` in `clientFree()`, adding `g_source_remove()` in `clientFree()`, and only clearing `dialog_watch_id = 0` in `terminateCloseDialog()`. This patch is smaller in net lines (0 net C lines vs +10) and strictly cleaner because `terminateCloseDialog()` owns all three dialog resources on every call path and removes the watch before closing the pipe.

## 2. Removal-Only Shape Review (Five Questions, C5.5)

1. **Smallest change that fixes the symptom, and whether the diff does only that:**
   The smallest clean fix is storing the `g_io_add_watch_full()` source ID in `Client.dialog_watch_id`, removing it in `terminateCloseDialog()`, calling `terminateCloseDialog(c)` from `clientFree()`, and wiring the new `0010-*.patch` into `xfwm4.spec.in` and `series-debian.conf`. The diff does only that: 12 insertions and 12 deletions across `src/client.h`, `src/terminate.c`, and `src/client.c` (24 changed lines, net 0), plus 1 line each in `xfwm4.spec.in` and `series-debian.conf`.
2. **Owner of the state and every place in the diff that computes, filters, or schedules the same thing:**
   `src/terminate.c` (`terminateShowDialog()` / `terminateCloseDialog()`) owns `c->dialog_pid`, `c->dialog_fd`, and `c->dialog_watch_id`.
   - `kill (c->dialog_pid, SIGKILL)`: 2 places on base (`src/terminate.c:44`, `src/client.c:1553`) -> 1 place on head (`src/terminate.c:49`).
   - `close (c->dialog_fd)`: 2 places on base (`src/terminate.c:49`, `src/client.c:1557`) -> 1 place on head (`src/terminate.c:54`).
   - `g_source_remove (c->dialog_watch_id)`: 0 places on base -> 1 place on head (`src/terminate.c:44`).
   - `src/client.c:1552` delegates to `terminateCloseDialog (c)`. No duplicated logic remains.
3. **Existing helper, constant, or fixture that already does part of it, and what was searched:**
   Searched all of `xfwm4-4.18.0/src/` for `dialog_pid`, `dialog_fd`, `dialog_watch`, `terminateCloseDialog`, `terminateShowDialog`, `terminateProcessIO`, `g_io_add_watch`, `g_source_remove`, `clientFree`, and `g_new0 (Client`. The existing helper is `terminateCloseDialog (Client *)` (`src/terminate.h:32`, `src/terminate.c:38`), which the diff reuses from `clientFree()` instead of duplicating teardown. `g_new0 (Client, 1)` at `src/client.c:1795` handles initial zeroing of `dialog_watch_id`. The packaging repository has no unit-test fixtures.
4. **Hunks, branches, and tests to delete:**
   None. Every hunk in `src/client.h`, `src/terminate.c`, `src/client.c`, `xfwm4.spec.in`, and `series-debian.conf` is necessary, and no extra helper, defensive branch, or stray test file was added to the repository.
5. **Changes beyond the bug:**
   None. No version/changelog edits, no unrelated cleanup of the stale `0009-XXX-Reduce-error-trap-leak.patch` entry in `series-debian.conf`, and no behavioral changes to `clientReceiveNetWMPong` or other components.

## 3. Independent Verification (Fedora 41 ASan/UBSan, Regression, `G_DEBUG=fatal-criticals`, RPM Build Hash)

Executed independently inside an ephemeral Fedora 41 container (`localhost/w7-1-02-xfwm4-build:f41`: `glib2-2.82.5-1.fc41`, `gtk3-3.24.43-2.fc41`, `gcc-14.3.1-4.fc41`, `xorg-x11-server-Xvfb-21.1.21-1.fc41`) with `/tmp/deep-races-20261227/fix-w7-1-02-xfwm4-uaf` mounted read-only (`/orig:ro`):

- **Source tarball integrity:** `sha512sum /orig/work/xfwm4-4.18.0.tar.bz2` matches `repo/xfwm4-4.18.0.tar.bz2.sha512` (`1003bb1ca525...e6da34d`).
- **Fresh `rpmbuild -bb` from `origin/main` and `HEAD` `xfwm4.spec.in`:**
  - Patched `%prep` applied `0010-Fix-use-after-free-in-the-terminate-dialog-watch.patch` cleanly via `rpmuncompress` / `%autosetup -p1`.
  - Compiler warnings: 11 pre-existing warnings in base, 11 identical pre-existing warnings in patched (only +1 line-number shift in `client.c` from `#include "terminate.h"`; 0 warnings in `terminate.c`, `client.h`, or `clientFree`).
  - Extracted `usr/bin/xfwm4` binary SHA256 (base): `1e00d3e22b632cbd0135c01d0ba6c8eef192431ea129cc7d17e865808dea7d97` (bit-for-bit match with `/orig/xfwm4-base-fc41`).
  - **Extracted `usr/bin/xfwm4` binary SHA256 (patched):** `e6db67f866639a27909e789567d44496fc1f6483924172f312ce41f47203fdb6` (**bit-for-bit match** with `/orig/xfwm4-patched-fc41`).
- **Fresh ASan/UBSan builds (`-O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer -DSHOW_POSITION`):**
  - Base ASan binary (`a41af11052a7b20d79eab497e0a0aa04e437a481137ce702097426ab3380ce0a`, 11 warnings):
    - `destroy`: deterministic `AddressSanitizer: heap-use-after-free` (`READ of size 4` at offset 1620 inside 1704-byte `Client`, `#0 terminateCloseDialog src/terminate.c:42 <- #1 terminateProcessIO src/terminate.c:91`, freed by `clientFree src/client.c:1560`), `test=1 xfwm4=1 san=2 glib=0`.
    - `unmap`: same deterministic `AddressSanitizer: heap-use-after-free` at `src/terminate.c:42`, `test=1 xfwm4=1 san=2 glib=0`.
    - `dialog-actions`, `responsive`, `churn`: `0 / 0 / 0 / 0` (clean).
  - Patched ASan binary (`229688f969dce2f64001056d6fe6a5904953b8cc24ca3e0df525e05948a0eced`, 11 identical warnings), run with **`G_DEBUG=fatal-criticals`**:
    - `destroy`: `test=0 xfwm4=0 san=0 glib=0` (clean).
    - `unmap`: `test=0 xfwm4=0 san=0 glib=0` (clean).
    - `dialog-actions` (`Keep Waiting` preserves app/window, second close opens a new `helper-dialog`, `End Process` ends app via `SIGKILL`, FDs unchanged): 21/21 checks passed, `test=0 xfwm4=0 san=0 glib=0` (clean).
    - `responsive`: `test=0 xfwm4=0 san=0 glib=0` (clean).
    - `churn`: `test=0 xfwm4=0 san=0 glib=0` (clean).
  - Installed patched Fedora 41 RPM (`/usr/bin/xfwm4`, SHA256 `e6db67f8...fdb6`, `helper-dialog` SHA256 `cd6cc2f3...72e`), run with **`G_DEBUG=fatal-criticals`**:
    - All 5 scenarios (`destroy`, `unmap`, `dialog-actions`, `responsive`, `churn`): `test=0 xfwm4=0 san=0 glib=0` (clean).
    - `strace -e trace=kill,close` on `destroy` and `unmap`: single `kill(<helper_pid>, SIGKILL) = 0` per scenario and zero `close(...) = -1 EBADF`.
  - Extra `G_IO_HUP`-only edge test (external `SIGKILL` of `helper-dialog` while open, re-arming a second dialog on the same window, then destroying the window) on patched ASan/UBSan + `G_DEBUG=fatal-criticals`: `test_rc=0`, `wm_rc=0`, `san=0`, `crit=0`, probe window framed cleanly.

## 4. `style-check` Verification

Command root: `/root/.omo/agent/skills/qubes-description-quality/tools/style-check`

1. Outer git commit message (`--kind commit-msg --repo QubesOS/qubes-desktop-linux-xfce4-xfwm4`):
   - `INFO subject: 48 characters; QubesOS/qubes-desktop-linux-xfce4-xfwm4 subjects: median 28, p90 45`
   - `result: 0 failures, 0 warnings` (exit 0)
2. Inner `.patch` commit message (`--kind commit-msg --repo QubesOS/qubes-desktop-linux-xfce4-xfwm4`):
   - `INFO subject: 48 characters; QubesOS/qubes-desktop-linux-xfce4-xfwm4 subjects: median 28, p90 45`
   - `result: 0 failures, 0 warnings` (exit 0)
3. Repository branch shape (`--kind shape --repo QubesOS/qubes-desktop-linux-xfce4-xfwm4 --git .../repo --base origin/main`):
   - `INFO tree: 8b43972d6e5e87b2c7e52519234405cfcf499d56`
   - `result: 0 failures, 0 warnings` (exit 0)
4. Applied C diff shape (`--kind shape --repo QubesOS/qubes-desktop-linux-xfce4-xfwm4` on `xfwm4-4.18.0` + `0001..0009` vs `+0010`):
   - `INFO size: 24 changed non-test code lines (above 30 needs a written reason, C3.1)`
   - `result: 0 failures, 0 warnings` (exit 0)

## Non-Blocking Notes for Judge / Submission

1. **Slot coordination with open PR #26:** Both this branch and open PR #26 (`0010-Keep-VM-window-frames-on-screen.patch`) claim `0010` / `Patch9:` on `origin/main`. The two C patches are independent (disjoint hunks), but whichever merges second will need a trivial rebase to `0011` / `Patch10:` and a fresh shape review on the new tree hash (C5.4/C5.5).
2. **Triage timeout detail:** `triage-w7-1-neon.json` cites a 5000 ms ping timeout, whereas `CLIENT_PING_TIMEOUT` in `xfwm4` `src/client.h:109` is `3000` ms (confirmed by live dialog open latency ~3080 ms). The commit message and patch do not repeat the 5000 ms figure; keep `3000 ms` in any public issue or PR text.
3. **Upstream tracking:** Xfce already merged commit `9f2315e6df34` (issue 822 / MR 170) for 4.21, with no 4.18 or 4.20 maintenance branch. The commit message documents this accurately so maintainers know to drop the patch upon rebasing to 4.21+.

## Verdict

- `VERDICT: SHIP`
- Tree approved for signing and push: `8b43972d6e5e87b2c7e52519234405cfcf499d56`
