# Independent Cross-Family Code & Removal-Only Shape Review: W8-1-01 (`QubesOS/qubes-desktop-linux-xfce4-xfwm4`)

- **Reviewer model:** `ai-gateway/gemini/gemini-4-neon` (cross-family vs. writer `ai-gateway-anthropic/claude-sonnet-5-5`)
- **Review date:** 2026-12-28
- **Repository:** `/tmp/deep-races-20261227/fix-w8-1-01-xfwm4-alttab/repo` (branch `fix/tabwin-cycle-uaf`, read-only inspection)
- **Base (`origin/main`):** `4ff19c6e6061e5f4fcdc754cedd1512a5eaff76f`
- **Commit (`HEAD`):** `c435b1de821be13b4ec0bff69b2350dd38ee184b`
- **Reviewed tree (`git rev-parse HEAD^{tree}`):** `55f4f0307bab89cf917fbbfc229852f66d25edf0`
- **Removal-only shape verdict:** `ship` (`DELETE: none`)
- **Overall verdict:** `SHIP`

---

## 1. Commit, Metadata, Packaging & Patch Application Check

| Check | Result | Evidence |
|---|---|---|
| Branch state | PASS | Clean working tree (`git status --short --branch`: `## fix/tabwin-cycle-uaf`), 1 commit ahead of `origin/main` (`4ff19c6e6061e5f4fcdc754cedd1512a5eaff76f`), exact tree `55f4f0307bab89cf917fbbfc229852f66d25edf0`. |
| Author / Committer identity (C5.3) | PASS | Outer commit author & committer: `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. Inner `0010` patch `From:` matches identically. |
| Forbidden trailers (C5.3) | PASS | Zero `Co-authored-by` and zero `Signed-off-by` lines in both the outer commit message and `0010-Fix-use-after-free-in-Alt-Tab-window-cycling.patch`. |
| Files touched (C2.8, repo guide) | PASS | `0010-Fix-use-after-free-in-Alt-Tab-window-cycling.patch` (+90), `xfwm4.spec.in` (+1, `Patch9:`), `series-debian.conf` (+1, inserted after `0009-Keep-state-files-only-when-SaveOnExit-is-true.patch` and before the pre-existing stale `0009-XXX-Reduce-error-trap-leak.patch` entry, untouched per `qubes-desktop-linux-xfce4-xfwm4.md`). `version`, `rel`, and `debian-pkg/debian/changelog` are untouched. |
| Exported patch parity | PASS | `patches/0001-Fix-use-after-free-in-Alt-Tab-window-cycling.patch` is byte-for-byte identical to `git format-patch -1 --stdout origin/main..HEAD`. |
| Debian quilt series check | PASS | Running `./debian-quilt series-debian.conf <dst>` exits `0`, copies `0001..0010` in exact order, and writes a 10-entry `series` skipping the missing stale `0009-XXX-Reduce-error-trap-leak.patch`. |
| Upstream tarball verification | PASS | `work/xfwm4-4.18.0.tar.bz2` SHA512 (`1003bb1ca5254221a5d56ffcb51c12cdef1b17b9d252622c6b18f3d3fbcf9d6e0e66b5f61e0f6eae6601ea3e50a70be98320e60d6738b04e44879e6f4e6da34d`) matches `repo/xfwm4-4.18.0.tar.bz2.sha512`. |
| Clean application (`--fuzz=0` & `git apply`) | PASS | Fresh extract of `xfwm4-4.18.0.tar.bz2` + `0001..0009` (`--fuzz=0`, all rc=0) -> `0010` passes `patch -p1 --dry-run --fuzz=0` (rc=0, zero fuzz/offsets) AND `git apply --check --whitespace=error -p1` (rc=0, `src/cycle.c \| 7 +++++++`, `src/tabwin.c \| 9 +++++++++`). |
| Upstream 4.21/master status claim | PASS | Verified against `work/upstream/xfwm4-4.21.0-{tabwin,cycle}.c` and `master-{tabwin,cycle}.c`: upstream has only the `break;` (commit `ce9f6e11`); sub-defects #2 (`tabwin->selected`), #3 (`tabwin_widget->hovered`), and #4 (`clientCycle` raw `Client *` across `clientCycleFlushEventFilter`) remain unfixed upstream. |

### Line-by-Line Code Audit of `0010-Fix-use-after-free-in-Alt-Tab-window-cycling.patch`

1. **`src/tabwin.c` (`tabwinRemoveClient`, hunk 1, +4 lines):**
   ```c
   *tabwin->client_list = g_list_delete_link (*tabwin->client_list, client_list);
   if (!*tabwin->client_list)
   {
       tabwin->selected = NULL;
   }
   ```
   - When the last client is removed, `tabwinSelectNext (tabwin)` wraps back to `client_list`, which `g_list_delete_link()` immediately frees. Clearing `tabwin->selected = NULL` when `!*tabwin->client_list` prevents the subsequent `tabwinGetSelected (tabwin)` call at the end of `tabwinRemoveClient()` from dereferencing the freed `GList` node (upstream `xfce/xfwm4#902`).
   - When >= 2 clients exist and `client_list == tabwin->selected`, `tabwinSelectNext (tabwin)` advances `tabwin->selected` to a distinct live node (and updates `tabwin_widget->selected` on every monitor's `TabwinWidget` via `tabwinChange2Selected()` -> `tabwinSetSelected()`), so `tabwin->selected` remains valid and `*tabwin->client_list` is non-NULL.
   - Simpler than an 8-line pre-delete `if/else` while reaching the exact same final state and reusing the function's existing `if (!*tabwin->client_list)` idiom.

2. **`src/tabwin.c` (`tabwinRemoveClient`, hunk 2, +5 lines):**
   ```c
   if (tabwin_widget->hovered == icon)
   {
       tabwin_widget->hovered = NULL;
   }
   gtk_container_remove (GTK_CONTAINER (tabwin_widget->container), icon);
   tabwin_widget->widgets = g_list_delete_link (tabwin_widget->widgets, widgets);
   break;
   ```
   - Clearing `tabwin_widget->hovered` before `gtk_container_remove()` stops `tabwinSelectHovered()` (`src/tabwin.c:1304-1307`) from passing a destroyed `GtkWidget *` to `gtk_widget_grab_focus()` and `g_object_get_data()`.
   - Adding `break;` after `g_list_delete_link (tabwin_widget->widgets, widgets)` backports upstream `ce9f6e11` (4.20.0), preventing the `for` loop increment `widgets = g_list_next (widgets)` from reading offset `+8` of the just-freed `GList` node. Because `break;` exits only the inner `widgets` loop, multi-monitor `TabwinWidget` instances in the outer `tabwin->tabwin_list` loop are still updated cleanly.

3. **`src/cycle.c` (`clientCycle`, hunks 1–3, +7 lines):**
   ```c
   Window c_window;
   ...
   c = tabwinGetSelected (passdata.tabwin);
   c_window = (c ? c->window : None);
   tabwinDestroy (passdata.tabwin);
   g_free (passdata.tabwin);
   g_list_free (client_list);
   ...
   myScreenUngrabKeyboard (screen_info, myDisplayGetCurrentTime (display_info));

   /* The client may be gone by now, look it up again */
   if (c_window != None)
   {
       c = myScreenGetClientFromWindow (screen_info, c_window, SEARCH_WINDOW);
   }
   if (c)
   {
       clientCycleActivate (c);
   }
   ```
   - Audited all paths between `gtk_main()` exit (line 537) and `c_window = (c ? c->window : None)` (line 547): `wireframeDelete()` and `updateXserverTime()` (`XChangeProperty` only) neither spin the event loop nor call `clientUnframe()`/`clientFree()`, and any `DestroyNotify`/`UnmapNotify` queued in the same Xlib batch before `gtk_main()` returns is still intercepted by `clientCycleEventFilter()` -> `tabwinRemoveClient()`. Thus `c` is guaranteed live or `NULL` at line 547.
   - During `clientCycleFlushEventFilter()` (`gtk_main()` over empty root where `xroot` lacks `EnterWindowMask`), window removals pass through `EVENT_FILTER_CONTINUE` to `handleDestroyNotify()`/`handleUnmapNotify()` -> `clientUnframe()` -> `clientFree(c)` (the exact crash chain of `QubesOS/qubes-issues#6152`). Re-resolving `c_window` via `myScreenGetClientFromWindow (screen_info, c_window, SEARCH_WINDOW)` after `myScreenUngrabKeyboard()` returns `NULL` if the client was freed, eliminating the UAF.
   - `Window c_window;` is declared at block top (clean under `-Wdeclaration-after-statement` C90). The `if (c_window != None)` guard is strictly required because `myScreenGetClientFromWindow()` enforces `g_return_val_if_fail (w != None, NULL)` (`src/screen.c:592`).
   - Audited all `clientUnframe()`/`clientFree()` callers in `src/` (`events.c:1124` `handleDestroyNotify`, `events.c:1255,1271` `handleUnmapNotify`, `screen.c:322` `clientUnframeAll`; `handleReparentNotify` does not unframe): no other XEvent frees a `Client *` during `clientCycle()`.

4. **Check on the three triage-suggested items omitted by the fix:**
   - `tabwin->client_count` decrement: verified via full grep of `src/tabwin.c` that `client_count` is assigned once in `tabwinCreate()` (`tabwin.c:921`) and read only during creation (`createWindowlist`, `computeTabwinData`: lines 482, 653, 687, 707, 725). Decrementing it in `tabwinRemoveClient()` would be dead state maintenance. Correct omission.
   - `tabwin_widget->selected = NULL` in `tabwinRemoveClient()` and NULL guard in `cb_window_button_leave()`: verified by full grep of `->selected` in `src/tabwin.c` and empirically tested with two new adversarial ASan/UBSan probes (`single_last_hovered_unmap`, `hovered_selected_destroy`). With >= 2 clients, `tabwinSelectNext()` updates `tabwin_widget->selected` on every `TabwinWidget` to the next live button before `icon` is removed; with 1 client, `tabwin->selected` becomes `NULL`, `tabwin_widget->widgets` empties (no live button remains to deliver `enter`/`leave` callbacks), `clientCycleEventFilter()` exits immediately on line 261 if any further event arrives in the same batch, and `tabwinDestroy()` does not read `tabwin_widget->selected`. Correct omission under C0.1/C3.1/C5.5.

---

## 2. Independent Empirical Verification (Fedora 41 ASan/UBSan, Fresh RPM & Adversarial Probes)

All builds and tests below were executed independently from scratch inside fresh `localhost/w7-1-02-xfwm4-build:f41` containers (`glibc-2.40-28.fc41`, `glib2-2.82.5-1.fc41`, `gtk3-3.24.43-2.fc41`, `libX11-1.8.11-1.fc41`, `xorg-x11-server-Xvfb-21.1.21-1.fc41`, `gcc-14.3.1-4.fc41`, `rpm-build-4.20.1-1.fc41`) from read-only copies of `repo/` and the SHA512-verified `xfwm4-4.18.0.tar.bz2`.

### 2.1 Fresh ASan/UBSan & Fedora 41 RPM Build Verification

- **ASan/UBSan builds (`-O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer -DSHOW_POSITION`):**
  - `base` (`4.18.0` + `0001..0009`): built cleanly, 11 pre-existing warnings (all in Qubes patches).
  - `ub` (`4.18.0` + `0001..0009` + upstream 4.20.0 `break;` only): built cleanly, 11 warnings.
  - `patched` (`4.18.0` + `0001..0010` from `repo/`): built cleanly, 11 warnings (`diff -u` vs. `base` warnings empty: **0 new compiler warnings**).
- **Fresh Fedora 41 RPM build (`rpmbuild -bb` from `repo/xfwm4.spec.in`):**
  - Exited `0`, producing `xfwm4-4.18.0-4.fc41.x86_64.rpm`, `xfwm4-debuginfo-4.18.0-4.fc41.x86_64.rpm`, `xfwm4-debugsource-4.18.0-4.fc41.x86_64.rpm` with 11 pre-existing warnings (0 in `tabwin.c`/`cycle.c`).
  - Extracted `/usr/bin/xfwm4` compared against the lane's `xfwm4-patched-fc41` (`sha256: 34e9e2ec2f0f4fad6ce5df851ab29ea89a14c5d0c1c1ef26fffae546940c1308`):
    - `.text` SHA256: `d493d1325dad74bbea6c30323891abcb75164de657c446509d4b7963f9440b6f` (**bit-for-bit identical**)
    - `.rodata` SHA256: `0006170a09a197a3497ffcfd5cdca42385d419aee09a6566db1ea2a6e8c32b28` (**bit-for-bit identical**)
    - (Full ELF hash differs only in build-id / `_topdir` metadata.)

### 2.2 Standard 13-Scenario Matrix (Independent Rebuild & Lane Binary)

| Scenario | `rev-base-asan` (unpatched) | `rev-ub-asan` (4.20 `break` only) | `rev-patched-asan` | `rev-fresh-rpm` | `rev-lane-bin` (`xfwm4-patched-fc41`) |
|---|---|---|---|---|---|
| `multi_unmap` | **UAF** `tabwinRemoveClient` (`tabwin.c:996`) | clean | **clean** | **clean** | **clean** |
| `multi_destroy` | **UAF** `tabwinRemoveClient` (`tabwin.c:996`) | clean | **clean** | **clean** | **clean** |
| `multi_minimized` (`multi_minimized_unmap`) | **UAF** `tabwinRemoveClient` (`tabwin.c:996`) | clean | **clean** | **clean** | **clean** |
| `single_last_unmap` | **UAF** `tabwinRemoveClient` (`tabwin.c:996`) | **UAF** `tabwinGetSelected` (`tabwin.c:956`) | **clean** | **clean** | **clean** |
| `flush_over_root` | **UAF** `clientCycleActivate` (`cycle.c:202`) | **UAF** `clientCycleActivate` (`cycle.c:202`) | **clean** | **clean** | **clean** |
| `hovered_destroy` | **UAF** `tabwinRemoveClient` (`tabwin.c:996`) | **2 GTK/GLib criticals** (`gtk_widget_grab_focus`, `g_object_get_data`) | **clean** | **clean** | **clean** |
| `remove_other` | **UAF** `tabwinRemoveClient` (`tabwin.c:996`) | clean | **clean** | **clean** | **clean** |
| `remove_selected` | **UAF** `tabwinRemoveClient` (`tabwin.c:996`) | clean | **clean** | **clean** | **clean** |
| `switch` | clean | clean | **clean** | **clean** | **clean** |
| `switch_twice` | clean | clean | **clean** | **clean** | **clean** |
| `switch_reverse` | clean | clean | **clean** | **clean** | **clean** |
| `cancel` | clean | clean | **clean** | **clean** | **clean** |
| `click_icon` | clean | clean | **clean** | **clean** | **clean** |

All 3 patched arms (`rev-patched-asan`, `rev-fresh-rpm`, `rev-lane-bin`) passed **13/13** with `test=0`, `xfwm4=0`, `san=0`, `crit=0`, `uaf=0`.

### 2.3 Independent Adversarial Edge-Case Probe (5 Additional Scenarios)

Compiled with `gcc -Wall -Wextra -Werror -fsanitize=address,undefined` to probe corner cases not covered by `xfwm4_alttab_test.c`:

| Adversarial scenario | What it tests | `rev-adv-ub2` (break-only ASan) | `rev-adv-patched2` (patched ASan) | `rev-adv-lane-bin2` (`xfwm4-patched-fc41`) |
|---|---|---|---|---|
| `single_last_hovered_unmap` | Pointer hovers directly over sole icon (`hovered == selected == icon`) when last window withdraws, then opens window & exits flush loop | **UAF** `tabwinGetSelected` (`tabwin.c:956`) | **clean** | **clean** |
| `hovered_selected_destroy` | Pointer hovers directly over the **selected** icon of 2 windows (`hovered == selected == icon`), destroys it, moves to label, clicks | **2 GTK/GLib criticals** | **clean** | **clean** |
| `remove_all_sequential` | Destroys window 1 then withdraws window 2 while Alt+Tab remains open | **UAF** `tabwinGetSelected` (`tabwin.c:956`) | **clean** | **clean** |
| `flush_over_root_unmap` | Pointer over empty root under popup, Alt released, selected window withdrawn via `XWithdrawWindow`, pointer enters remaining window | **UAF** `clientCycleActivate` (`cycle.c:202`) | **clean** | **clean** |
| `flush_over_root_nested` | Pointer over empty root, Alt released into outer flush loop, selected window destroyed, second nested Alt+Tab opened & closed inside flush loop, pointer visits two windows to unwind both flush loops | **UAF** `clientCycleActivate` (`cycle.c:202`) | **clean** | **clean** |

All 5 adversarial scenarios reproduced their pre-fix defects on `rev-adv-ub2` and passed **5/5** cleanly (`test=0`, `xfwm4=0`, `san=0`, `crit=0`, `uaf=0`) on both `rev-adv-patched2` and `rev-adv-lane-bin2`.

---

## 3. Removal-Only Shape Review (C5.5 — Five Questions)

1. **What is the smallest change that fixes the symptom, and does the diff do only that?**
   The smallest complete fix for all four Alt+Tab UAFs on xfwm4 4.18.0 is 16 inserted C lines (0 deletions): `break;` in `tabwinRemoveClient()`'s widget loop (+1), `if (!*tabwin->client_list) { tabwin->selected = NULL; }` in `tabwinRemoveClient()`'s client loop (+4), `if (tabwin_widget->hovered == icon) { tabwin_widget->hovered = NULL; }` before `gtk_container_remove()` (+4), and saving `Window c_window` across `tabwinDestroy()`/`clientCycleFlushEventFilter()` with `myScreenGetClientFromWindow()` re-lookup before `clientCycleActivate()` (+7), wired into `xfwm4.spec.in` (+1) and `series-debian.conf` (+1). The diff does exactly that and nothing else (16 non-test C lines <= 30-line C3.1 ceiling; every hunk is necessary).

2. **Who is the owner of the state, and every place in the diff that computes, filters, or schedules the same thing (with file and line)?**
   - `tabwinRemoveClient()` (`src/tabwin.c:963-1017`) owns all removals of clients and icon widgets from `Tabwin`/`TabwinWidget`; all 9 `tabwin.c` lines (`988-991`, `1005-1008`, `1011`) live inside this owner.
   - `clientCycle()` (`src/cycle.c:462-572`) owns the lifetime of the post-cycle selected `Client *` across `tabwinDestroy()` and `clientCycleFlushEventFilter()`; all 7 `cycle.c` lines (`468`, `547`, `563-567`) live inside this owner.
   - Base-to-head expression counts verified on the applied C tree:
     - `myScreenGetClientFromWindow (` in `src/cycle.c`: 2 -> 3 (`cycle.c:409`, `421` in `clientCycleEventFilter` for XEvent lookup; new `566` in `clientCycle` to re-validate `c_window` after the flush loop).
     - `tabwin->selected =` in `src/tabwin.c`: 5 -> 6 (new `tabwin.c:990` clears `tabwin->selected` on empty list).
     - `!*tabwin->client_list` in `src/tabwin.c`: 1 -> 2 (`tabwin.c:973` pre-loop guard; new `988` post-delete check in the same function).
     - `hovered = NULL` in `src/tabwin.c`: 1 -> 2 (`tabwin.c:432` in `cb_window_button_leave`; new `1007` in `tabwinRemoveClient` when a hovered button is destroyed).
   - No duplicated logic or split ownership.

3. **What existing helper, constant, or fixture already does part of it, and what was searched?**
   Searched `src/cycle.c`, `src/tabwin.c`, `src/tabwin.h`, `src/screen.c`, `src/client.c`, `src/events.c`, `src/wireframe.c`, `src/hints.c`, and `references/repos/qubes-desktop-linux-xfce4-xfwm4.md`. The patch reuses `myScreenGetClientFromWindow(..., SEARCH_WINDOW)` (`src/screen.c:587`), X11 `None`, `g_list_delete_link()`, the existing `if (!*tabwin->client_list)` pattern, and the repository's `xfwm4.spec.in` + `series-debian.conf` (`debian-quilt`) patch plumbing. The repository has no upstream test fixtures.

4. **Which hunks, branches, and tests should be deleted?**
   **DELETE: none.** Every hunk is minimal, matches xfwm4's Allman-brace C90 style, and prevents a reproduced UAF, GTK/GLib critical, or `g_return_val_if_fail (w != None, NULL)` assertion failure. The three unnecessary triage suggestions (`client_count` decrement, `tabwin_widget->selected = NULL`, `cb_window_button_leave` NULL guard) were already cleanly excluded.

5. **Are there any changes beyond the bug?**
   **None.** No version/release/changelog edits, no cleanup of the pre-existing stale `series-debian.conf` line, no refactor of `tabwinSelectDelta()` or `handleSignal()`, and no change to `clientCycleFlushEventFilter()`'s wait behavior.

---

## 4. Independent `style-check` Output

1. **Outer repository commit message:**
   ```text
   $ /root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind commit-msg --repo QubesOS/qubes-desktop-linux-xfce4-xfwm4 commit-msg.txt
   INFO subject: 44 characters; QubesOS/qubes-desktop-linux-xfce4-xfwm4 subjects: median 28, p90 45
   INFO S3 agentless_passive: [low] line 3: "is shown" -> name the actor as subject: `qubesd removes the rule`
   result: 0 failures, 0 warnings
   ```

2. **Inner `0010` patch header message:**
   ```text
   $ /root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind commit-msg --repo QubesOS/qubes-desktop-linux-xfce4-xfwm4 inner-msg.txt
   INFO subject: 44 characters; QubesOS/qubes-desktop-linux-xfce4-xfwm4 subjects: median 28, p90 45
   result: 0 failures, 0 warnings
   ```

3. **Repository branch shape (`origin/main..HEAD`):**
   ```text
   $ /root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind shape --repo QubesOS/qubes-desktop-linux-xfce4-xfwm4 --git /tmp/deep-races-20261227/fix-w8-1-01-xfwm4-alttab/repo --base origin/main
   INFO tree: 55f4f0307bab89cf917fbbfc229852f66d25edf0 (record this hash with the shape review; push only this tree)
   INFO size: 0 changed non-test code lines (above 30 needs a written reason, C3.1)
   INFO test-ratio: 0 test code lines for 0 non-test lines
   INFO review-gap: no review to wait for (pass --last-review or --pr for a revision)
   result: 0 failures, 0 warnings
   ```

4. **Applied C tree shape (`4.18.0 + 0001..0009` vs. `+ 0010`):**
   ```text
   $ /root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind shape --repo QubesOS/qubes-desktop-linux-xfce4-xfwm4 --git <temp-applied-src> --base base-418
   INFO size: 16 changed non-test code lines (above 30 needs a written reason, C3.1)
   INFO test-ratio: 0 test code lines for 8 non-test lines
   INFO review-gap: no review to wait for (pass --last-review or --pr for a revision)
   result: 0 failures, 0 warnings
   ```

---

## 5. Non-Blocking Submission Notes for Judge

- **Tree hash to sign & push:** `55f4f0307bab89cf917fbbfc229852f66d25edf0` (commit is currently unsigned, to be OpenPGP-signed by the judge per C5.4).
- **Patch numbering:** `0010` / `Patch9:` shares its slot with open PR #26 and W7-1-02; if merged after either, renumbering (`0011` / `Patch10:`) creates a new tree hash requiring a fresh shape review.
- **Upstream first:** Per `qubes-desktop-linux-xfce4-xfwm4.md`, open an upstream MR at `gitlab.xfce.org/xfce/xfwm4` with the 15-line 4.20+ variant (omitting the already-upstreamed `break;`) and link it from the Qubes PR.
- **Live Qubes OS dom0 note:** Verified here on real Fedora 41 Xvfb + ASan/UBSan + installed Fedora 41 RPM (`xfwm4-4.18.0-4.fc41.x86_64.rpm`) with `_QUBES_VMNAME`/`_QUBES_LABEL` properties; full live Qubes OS 4.3 dom0 + `qubes-guid` verification and full-screen screenshot remain for the E2E/judge stage if required.

---

## Verdict

- **Shape verdict:** `ship`
- **Overall verdict:** `SHIP` (tree `55f4f0307bab89cf917fbbfc229852f66d25edf0`)
