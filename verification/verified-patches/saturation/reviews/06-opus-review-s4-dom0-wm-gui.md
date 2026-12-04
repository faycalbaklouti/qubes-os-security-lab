# Lane S4 — hostile cross-check of 11 findings and 22 patches

- **Reviewer:** `anthropic/claude-opus-5-5`. This is a direct Anthropic Opus review. It does **not** replace the required `claude-fable-5-2` + direct Gemini adversarial sign-off.
- **Date:** 2026-12-04
- **Scope:** `S4-01`..`S4-11` and all 22 files in `lane-s4/patches/`. `tracker/`, `repos/`, `lane-s4/` and dom0 were only read, never changed.
- **Workspace:** `/srv/qubes-lab/runs/saturation-20261204/verify-opus-s4/`. Logs are in `logs/`, scripts in `tests/`, stacked trees in `compose/trees/`, and fix patches in `compose/fix-*`.
- **Host:** `ssh aws` resolves to `<aws-ec2-id>` (`m8i.4xlarge`). `AGENTS.md` names a different lab host, `<aws-ec2-id>`. This is the host where `lane-s4/` lives, and it is not the forbidden `g7.2xlarge`.
- **Test environment:** Real components were built and run in Fedora 41 containers. These are the same distro builds that the live dom0 uses, including `xfce4-screensaver-4.18.4-5.fc41`, `glib2-2.82.5`, and `systemd 256`. The live Qubes 4.3.2 dom0 was used only for read-only `rpm -q` and `systemctl is-active` queries.

## Bottom line

1. **4 of the 11 patches would break things if shipped as they are.** Each one has a small fix below. Every fix was re-tested on the real component.
   - `S4-06` breaks the mouse in every Linux qube.
   - `S4-03` puts `[ERROR Reading VM name?!]` in front of the title of every dom0 window in the **default** window manager.
   - `S4-05` breaks the `qubes-guid` build.
   - `S4-04` paints dom0 windows red and labels them as errors until the first qube GUI starts.
2. **The decisive source lines refute 6 headline claims.** They are the `S4-01` heap over-read, the `S4-02` launch into another qube, the reachability of the `S4-05` use-after-free and locker exposure, the `S4-06` claim that grants are released too early, the `S4-07` systemctl check, and the `S4-11` crash.
3. **No finding can be triggered by a qube across the isolation boundary.** Only dom0's `qubes-guid` sets `_QUBES_LABEL`, `_QUBES_LABEL_COLOR` and `_QUBES_VMNAME`, from the admin-chosen label. All 11 findings stay non-QSB. Several are lower than the lane rated them.
4. **Series composition (task 2):** all 6 requested patches apply with `git am --whitespace=error` on top of the published series. No hunk conflicts. There are two hidden dependencies, described in the series composition section below.

## Verdict per item (most important first)

| ID | Verdict | Decisive evidence (tier) | Required action |
|---|---|---|---|
| `S4-06` gui-agent `xf86-input-mfndev` | **REGRESSION (critical, functional)** + DOWNGRADE | Real `qubes_drv.so` loaded in real Xorg 21.1.23: the gui-agent move to (1000,500) lands at **(58,16)**. Both branches. | Apply `fix-s4-06` (delete 1 line) |
| `S4-03` xfwm4 (default WM) | **REGRESSION** + DOWNGRADE | Real xfwm4 4.18.0 with Qubes patches 0001–0010, run under gdb: the dom0 window title becomes `[ERROR Reading VM name?!] dom0 Terminal` | Fold `fix-s4-03` into `0010` (main, r43, xfce-4.20) |
| `S4-05` gui-daemon | **REGRESSION (build break)** + DOWNGRADE | Real `qubes-guid` build with the package's own `-O2 -Wall -Wextra -Werror` fails with `-Werror=clobbered`. The lane hid this with `-Wno-clobbered`. | Apply `fix-s4-05` |
| `S4-04` awesome | **REGRESSION** (and the original collision is CONFIRMED) | Real awesome 4.3: dom0 windows get a red border and an ERROR title on a fresh X server | Apply `fix-s4-04` |
| `S4-01` i3 | **DOWNGRADE** (over-read refuted). Patch PASS. | Real libxcb + Xvfb + ASan: the reply is 36 bytes and the read stays in bounds. Real ASan-built i3: 0 reports. | Reword the commit message |
| `S4-02` i3-settings | **DOWNGRADE** (launch into another qube refuted). Patch PASS. | The lane's own pre-fix trace shows the target is `_QUBES_VMNAME(STRING) = "vault"`, which is not a qube name | Reword |
| `S4-07` input-proxy | **PARTIAL REFUTE.** Part #1 is false. Parts #2 and #3 PASS. | Host systemd 255 and live dom0 systemd 256: `is-active service X` returns 0 when X is active. Real `sudo -l` test matrix. `visudo -c` OK. | Drop or reword part #1 |
| `S4-08` desktop-linux-manager | **PASS** (with a composition note) | Real GTK/Pango: text is decoded once, no `&amp;amp;`. Upstream tests give identical results before and after. | none |
| `S4-10` qubes-manager | **PASS, with a dependency hazard** | PyQt6: all 3 dialogs are detected as rich text, so no double encoding | Ship only after the frontier patch |
| `S4-09` desktop-linux-menu | **PASS** | Upstream tests: 29/29 (main) and 27/27 (r43), before and after | none |
| `S4-11` video-companion | **DOWNGRADE** (dead code in the shipped package). Patch PASS. | Every caller and the packaging were checked | Reword |

---

## Regressions: reproducer and fix

### S4-06 — the patch breaks the pointer in every Linux qube

**Cause.** The patch adds `pQubes->axes = num_axes;` in `_qubes_init_axes()`. That makes the existing loop give the X and Y axes a `0..32767` range. The gui-agent sends **screen pixels**: `vmside.c:2096` calls `feed_xdriver(g, 'M', attr.x + key.x, attr.y + key.y)`. The X server rescales absolute valuators from the axis range to the screen. Upstream has always had `axes == 0`, which leaves the axes at "no limits" so coordinates map 1:1.

**Reproducer.** `tests/run_mfndev_pointer.sh`, using image `localhost/verify-opus-s4-fc41c`. It builds the real driver, loads it into real `Xorg :7x` with the dummy video driver, plays the gui-agent side of the driver socket, and asks X where the pointer is. Logs: `logs/s4-06-real-xorg-pointer-{regression,main,fixed}.log`.

```
=== [pre]  6b7879f pipewire: validate the playback buffer...      (1000,500)->(1000,500) OK
=== [post] 0bde604 xf86-input-mfndev: prevent grant-queue...     (1000,500)->(58,16) WRONG  (1900,1000)->(111,32) WRONG
=== [post+fix] cfa0821 keep valuator axes without limits          (1000,500)->(1000,500) OK  (main: same 3 results)
```

**Fix.** `compose/fix-s4-06-keep-axes-unlimited.patch` applies on top of S4-06 on main and on release4.3. The `atoms` leak fixes stay.

```diff
--- a/xf86-input-mfndev/src/qubes.c
+++ b/xf86-input-mfndev/src/qubes.c
@@ -355,7 +355,6 @@ static int _qubes_init_axes(DeviceIntPtr device)
     Atom *atoms;
 
     pQubes->num_vals = num_axes;
-    pQubes->axes = num_axes;
     atoms = malloc(pQubes->num_vals * sizeof(Atom));
     if (!atoms)
         return BadAlloc;
```

**The other parts of S4-06.**
- **Grant queue: real, but the claimed effect is backwards.** `add_to_list()` before validation does queue an entry for a dump that is never sent. Entries are only ever removed oldest-first, so every later ACK releases the entry *before* the one that was acknowledged. Grants are released **one ACK late**, which is a small leak until reconnect. They are never released too early. This only happens inside the VM, for windows larger than the size limit. The hunk is fine.
- **Short read / EINTR:** theoretical. The agent writes each 12-byte command in one go on a blocking stream socket. The hunk is fine and the real-Xorg run exercised it.

### S4-03 — every dom0 window is titled `[ERROR Reading VM name?!]`

**Threat model first.** Only `qubes-guid` in dom0 sets these properties (`xside.c:421-435`, in `mkwindow()`, before the window is mapped). The values come from `-l vm.label.index` and `-c vm.label.color` in `qvm_start_daemon.common_guid_args()`. `admin.label.Create` only accepts a color of the form `0x` plus 6 hex digits, with index 9 or higher (`qubes/api/admin.py:917-930`).

So the following are **not reachable from a qube**: a label color above `0xFFFFFF`, the `0xFFFFFFFF` sentinel, `_QUBES_LABEL == 0`, and a guest window with no `_QUBES_VMNAME`. They are dom0 defense in depth only.

The `XFree` leak in `getQubesVmName()` is real: two small buffers per guest window. However, `getQubesLabel()` already frees its data, so the claim that it leaks is wrong.

**Regression.** `clientFrame()` builds the title through `clientCreateTitleName()`, which calls `getQubesVmName()` (around `client.c:1818`). This happens **before** `getQubesLabel()` runs (around `client.c:1825`). `c` comes from `g_new0`, so `qubes_label_color` is still `0` rather than `QUBES_LABEL_DOM0` (`0xFFFFFFFF`). The new `0010` branch "non-dom0 window missing `_QUBES_VMNAME`" therefore fires for every dom0 window, and the result is cached. The xfce-4.20 branch has the same ordering (`client.c:1843` vs `1850`).

**Reproducer.** `tests/run_xfwm4_title.sh` builds real xfwm4 4.18.0 with Qubes patches 0001..0009, 0001..0010, and 0001..0010 plus the fix. It runs each on Xvfb and prints `c->name` from gdb. Log: `logs/s4-03-real-xfwm4-title-regression.log`.

```
[pre]     "[dom0] dom0 Terminal"                       "[work] Firefox"
[post]    "[ERROR Reading VM name?!] dom0 Terminal"    "[work] Firefox"
[postfix] "[dom0] dom0 Terminal"                       "[work] Firefox"
          label but no vmname / empty vmname (nitems==0) -> "[ERROR Reading VM name?!] ..."  (intended fail-closed now works)
```

**Fix.** `compose/fix-s4-03-label-before-title.diff` is a source-level diff to fold into `0010`. It also applies to 4.20.0 with offset 4.

```diff
--- a/src/client.c
+++ b/src/client.c
@@ -1834,6 +1834,8 @@ clientFrame (DisplayInfo *display_info, Window w, gboolean recapture)
     c->dialog_pid = 0;
     c->dialog_fd = -1;
 
+    /* Qubes: the label must be known before the title prefix is computed */
+    getQubesLabel(c);
     getWindowName (display_info, c->window, &wm_name);
     getWindowHostname (display_info, c->window, &c->hostname);
     c->name = clientCreateTitleName (c, wm_name, c->hostname);
@@ -1843,7 +1845,6 @@ clientFrame (DisplayInfo *display_info, Window w, gboolean recapture)
     XChangeSaveSet(display_info->dpy, c->window, SetModeInsert);
 
     /* Qubes window decoration */
-    getQubesLabel(c);
     getQubesVmName(c);
     clientUpdateName(c);
```

**Lifecycle check of the new frees** (`g_free(decoration)`, the `colsym` frees, `g_hash_table_destroy`). With 5 windows in 4 label colors, 2 destroyed, 4 theme reloads and a SIGTERM shutdown under `MALLOC_CHECK_=3`, both pre and fixed exit with status 0 and print no allocator errors (`logs/s4-03-real-xfwm4-lifecycle.log`). This is a runtime smoke test, not an ASan proof.

**Side note, inherited from upstream.** `QUBES_LABEL_RED` is an enum index (`1`) that gets stored in an RGB field. "Fail closed to red" therefore actually paints `0x000001`, which is almost black. The sentinel window above shows `qubes_label_color=0x1`. It is still not dom0, which is the property that matters. An optional fix is to use `qubes_label_colors[QUBES_LABEL_RED]`.

### S4-05 — `qubes-guid` no longer builds

**Cause.** `fp` and `data` in `load_png()` were `static` because they must survive libpng's `longjmp`. As plain locals, GCC 14 at `-O2` reports them under `-Wextra`'s `-Wclobbered`. The package Makefile uses `-Werror`.

**Reproducer.** `compose/build_gd.sh` builds the real `qubes-guid` and `shmoverride.so` with Fedora 41's GCC 14.3.1 and the RPM `%{optflags}`. Summary: `logs/s4-05-real-build-matrix.summary.txt`.

```
r43  verified6 (baseline)       gcc qubes-guid rc=0
r43  verified6 + S4-05          gcc qubes-guid rc=2
     png.c:13:11: error: variable 'fp' might be clobbered by 'longjmp' or 'vfork' [-Werror=clobbered]
     png.c:18:15: error: variable 'data' might be clobbered by 'longjmp' or 'vfork' [-Werror=clobbered]
r43  S4-05 only / main verified6+S4-05 / main S4-05 only:  same failure
r43 + main  S4-05 + fix         gcc qubes-guid rc=0, shmoverride.so rc=0
```

The lane's harness passed `-Wno-clobbered` (`lane-s4/tests/run_wave2_tests.sh:75,94`). That warning suppression is forbidden by the workspace rules.

Clang note: the real component does not build with `clang -Werror` even before S4-05. Clang rejects `-pie` as an unused argument and reports asm-label errors in `shmoverride.c`. The lane's "clean under Clang" result only covered an extracted harness.

**Fix.** `compose/fix-s4-05-png-static.patch` keeps the statics and resets them on every call.

```diff
--- a/gui-daemon/png.c
+++ b/gui-daemon/png.c
@@ -10,17 +10,20 @@
 unsigned long *load_png(const char *fname, int *ret_size)
 {
-    FILE *fp = NULL;
+    /* static: must keep its value across the png_error() longjmp */
+    static FILE *fp;
     ...
-    uint32_t *data = NULL;
+    static uint32_t *data;
     ...
+    /* never free (on error) a buffer returned by a previous call */
+    data = NULL;
     fp = fopen(fname, "rb");
```

The fix still closes the latent bug. `tests/run_png_twice.sh` calls the real `png.c` twice (good PNG, then a truncated one). Upstream gives `heap-use-after-free`. S4-05 alone and S4-05 plus the fix both give exit 0 (`logs/s4-05-png-twice-asan.log`).

**Downgrades within S4-05.**
- **`load_png` use-after-free is unreachable in shipped code.** `qubes-guid` calls `load_png()` exactly once per process, at startup (`xside.c:743`).
- **Screen locker names.**
  - The live Qubes 4.3.2 dom0 really runs `xfce4-screensaver-4.18.4-5.fc41`, and `xscreensaver` is not installed. Real lock windows have WM_CLASS `("xfce4-screensaver","Xfce4-screensaver")` and are override-redirect, so the new name matches. The `i3lock` name was also checked.
  - However, xfce4-screensaver raises itself again on every foreign MapNotify and ConfigureNotify (`gs-window-x11.c:486-509`), and i3lock does the same.
  - Real lockers were tested with an emulation of the unpatched `handle_map()`. The VM popup is above the locker 300 out of 300 times in the same request burst, but **0 out of 300 times after 2 ms** (`logs/s4-05-screenlocker-race.log`). The locker holds the keyboard and pointer grabs, so the popup cannot receive input.
  - Impact: a flicker of up to 2 ms. This is hardening, not a lock-screen bypass. The hunk itself is fine, and `MAX_SCREENSAVER_NAMES` is 10.
- **`trayicon.c` NULL check: robustness only.** The pixmap belongs to `qubes-guid`. `do_shm_update()` returns before the tray functions when `w <= 0 || h <= 0`. Only a dom0 client destroying the window could make `XGetImage()` fail.
- **`shmoverride` underflow: unreachable.** `handle_mfndump()` already rejects `off >= 4096` and `num_mfn*4096 < w*h*4+off` (`xside.c:3782-3814`). The `!xc_hnd` inversion is real: a handle leaks when init fails. Both hunks are fine.

### S4-04 — dom0 windows painted red with an ERROR title

**The original finding is confirmed** with real awesome 4.3-15.fc41 (`logs/s4-04-real-awesome.log`):
- dom0 and a black-labelled qube get the same colors (`#4c4c4c`/`#2d2d2d`).
- A guest window with an empty title gets no `[vm]` prefix.
- 11 Lua globals leak.

This is the non-default WM, and it is not something a qube can exploit: the label is an admin choice and the title prefix still differs.

**Regression.** The new dom0 detection requires `not found.` for all three atoms. Until some client interns them, xprop prints `_QUBES_VMNAME:  no such atom on any window.` instead. On a fresh X server, every dom0 window therefore takes the fail-closed path, and the result is cached per window. That is the situation after login before the first `qubes-guid` starts, or in a session where no qube is running.

```
[post/cold]    name="[ERROR Reading VM name?!] dom0 term"  focus=#cc0000 unfocus=#7a0000
[post/warm]    name="[dom0] dom0 term"                      focus=#dcdcdc unfocus=#a0a0a0
[postfix/cold] name="[dom0] dom0 term"                      focus=#dcdcdc unfocus=#a0a0a0   (vault/work/anon unchanged)
```

**Fix.** `compose/fix-s4-04-no-such-atom.patch` applies on top of S4-04 on main and on release4.3, which are identical.

```diff
-    local no_vmname = data ~= nil and string.find(data, '_QUBES_VMNAME:  not found.', 1, true) ~= nil
-    local no_label = data ~= nil and string.find(data, '_QUBES_LABEL:  not found.', 1, true) ~= nil
-    local no_color = data ~= nil and string.find(data, '_QUBES_LABEL_COLOR:  not found.', 1, true) ~= nil
+    -- xprop says 'no such atom on any window.' until some client (qubes-guid)
+    -- has interned the atom, and 'not found.' afterwards: both mean absent
+    local function absent(prop)
+        return data ~= nil and (
+            string.find(data, prop .. ':  not found.', 1, true) ~= nil or
+            string.find(data, prop .. ':  no such atom on any window.', 1, true) ~= nil)
+    end
+    local no_vmname = absent('_QUBES_VMNAME')
+    local no_label = absent('_QUBES_LABEL')
+    local no_color = absent('_QUBES_LABEL_COLOR')
```

---

## Refuted or downgraded claims (patch itself OK)

### S4-01 i3 — the "3-byte heap over-read" does not happen with real XCB

**Who sets the label.** `qubes-guid` (dom0) calls `XChangeProperty(_QUBES_LABEL, XA_CARDINAL, 8, &label_index, 1)` with `label_index` taken from `-l vm.label.index`. A qube cannot set any `_QUBES_*` property: the GUI protocol has no generic property message, and WM_CLASS is prefixed with the qube name. Custom labels with index 9 or higher require `admin.label.Create`, which is a dom0/admin action.

**The over-read is refuted.**
- libxcb allocates `32 + 4*length` bytes for a reply. A 1-byte value is padded to one 4-byte word, which the X server fills with zeros.
- With real libxcb 1.17, Xvfb and ASan, the reply is 36 bytes and the value sits at offset 32. `*(int*)` stays in bounds and returns the correct label for 1..8 (`logs/s4-01-real-xcb-label-read.log`).
- The real i3 (0001 only), built with ASan and UBSan and driven with windows set up the way `qubes-guid` sets them up, reports 0 problems (`logs/s4-01-real-i3.log`).
- The lane's ASan hit came from a hand-made 33-byte buffer (`lane-s4/tests/test_i3_qubes.c:103`) that libxcb never produces.
- What remains is a type confusion: the read uses padding bytes and would be wrong on big-endian. The explicit format-8 parsing is a good cleanup, not a memory-safety fix.

**Real, and fixed by `0002`.** The upstream Qubes `i3.config` has 9 `client.background <label> <color>` lines. The current package rejects them: `[libi3] ERROR: Could not parse color: dom0` appears 9 times. With `0002` there are 0 errors (`logs/s4-01-upstream-i3config-errors-pre.log`).

**Minor points.**
- A qube *can* make one of its windows unnamed by sending an empty title before mapping. The window then shows no title text at all and keeps its label-colored border, so this cannot be used to impersonate another qube.
- The `qubes_vmname` leak is real and tiny.

**No regression found.** Under ASan/UBSan with named, unnamed, dom0 and custom-label windows there were 0 reports, and all legacy and per-label `client.*` config forms parse.

### S4-02 i3-settings — the shortcut cannot open a terminal in another qube

**What a qube controls.** `qubes-guid` copies a guest's title into `WM_NAME` and `_NET_WM_NAME` after replacing non-printable bytes. Printable ASCII is kept, so the text `_QUBES_VMNAME(STRING) = "vault"` survives. It does not prefix titles: `prefix_titles` is only set with `-T`, which is KDE only.

**Why the attack does not work.** The script's extraction (`${vm#*\"}` / `${vm%\"*}` over every grep match) never yields a bare qube name:
- For a guest window, the real `_QUBES_VMNAME` line is always matched as well, so the result spans 2 lines.
- For a dom0 window, the result is the whole title, pattern included.

The lane's own pre-fix trace (re-run in `logs/s4-02-rerun.log`) shows `qrexec-client -e -d _QUBES_VMNAME(STRING) = "vault" -- ...`. `qrexec-client` then connects to `/var/run/qubes/qrexec.<that string>` (`qrexec-daemon-common.c:255`), which does not exist, so it fails. No terminal opens in vault or in dom0. The real effect is that the shortcut fails on a window whose title contains that literal text.

**Other parts.** The i3status `TypeError` when qubesd is unreachable is real, and the fix is correct. Patch re-run: 3 failed before, 4 passed after. The qube-name regex accepts `.`, which matches Qubes naming rules.

### S4-07 input-proxy — the `systemctl is-active` bug does not exist

1. **Part #1 is refuted.** `systemctl is-active` succeeds if **any** listed unit is active, so the extra `service` argument is harmless.
   - Host (systemd 255): `is-active --quiet service ssh.service` returns 0.
   - Live Qubes 4.3.2 dom0 (systemd `256.17-1.fc41`): `is-active --quiet service qubesd.service` returns 0, and an inactive unit returns 3.
   - So remove-actions already stop units today. Dropping the argument is cosmetic.
2. **The sudoers change is real but narrow, and correct.**
   - It only matters on the non-root autostart path, in qubes without passwordless sudo. udev runs the trigger as root.
   - With real sudo 1.9.17, `event3`, `event12` and `event123` are allowed, while `event1234`, spaces, letters and extra arguments are denied (`logs/s4-07-sudoers-matrix.log`).
   - `visudo -c` is OK before and after.
3. **The `common.c` change is hygiene.** The code before the patch already builds cleanly with the upstream flags under both GCC and Clang. The lane's failure came from `-Wpedantic`, which upstream does not use. `write()` returning 0 on a socket is practically unreachable. No regression.

### S4-11 video-companion — the crash path is dead code in the shipped package

- `webcam_formats.py` is installed only as `sender/webcam_formats.py` (`Makefile:71` and both spec files).
- The udev handler runs it with `publish`, which only calls `__init__` and `publish_formats_info()`.
- `find_best_format()`, where `KeyError: 0` happens, is reached only through `configure_webcam_best_format()`. That is only called from `scripts/webcam-formats/main.py`, which is not installed.
- Each udev run creates one instance, so the shared class-level dict does not matter either.
- The fix is correct and harmless. Its change from `KeyError` to `ValueError` on empty formats is also unreachable.

## PASS items

- **S4-08.** Checked with real GTK 3.24.43, Pango and GLib 2.82.5, the live dom0 version (`logs/s4-08-pango-double-encoding-check.log`).
  - **Escaping:** text is decoded exactly once, there is no `&amp;amp;`, and markup cannot be injected.
  - **Notification body:** GLib's freedesktop backend passes the body unescaped in both 2.82.5 and main, and xfce4-notifyd renders body markup. Escaping is therefore right, not double.
  - **Device fields:** core-admin already validates port IDs and device classes, so escaping them is defense in depth. Escaping exception text in `show_error()` is a real robustness fix.
  - **Updater:** the `__lt__` fix is correct, because the old comparator was inconsistent. Adding `RemoteVM` is unreachable, since updater rows only exist for `updateable` qubes, but harmless.
  - **Upstream tests** (`actionable_widgets`, `device_attachments`, `domains`, `updater`): main shows 146 passed before and after. r43 shows 119 passed plus 5 environment failures that already happen before the patch, with identical results after.
- **S4-09.** A correct one-word fix. Menu tests: 29/29 on main and 27/27 on r43, before and after.
- **S4-10.** There is no double encoding: all 3 messages contain a tag before the first line break, so `QMessageBox` treats them as rich text. This was checked with PyQt6 6.8.1, using an error text containing `'`, `<img>`, `&` and a newline (`logs/s4-10-richtext-double-encoding-check.log`).

## Task 2 — series composition (`git am --whitespace=error`, no `-3`)

| Repo / S4 patch | Published base it was stacked on | main | release4.3 | Hunk overlap |
|---|---|---|---|---|
| gui-daemon `S4-05` | `verified/` 11316, h03, 11330a, 11330c, 11326e, w2-5-05 | OK | OK | Only `xside.c` is shared. The S4 hunk (`parse_cmdline` defaults) is at least 210 lines from any published hunk. |
| gui-daemon `S4-05` | top-level `qubes-gui-daemon.patch` / `fourth-pass/26` / `third-pass/02` / `backports/v4.3.19` | OK / OK / OK / n.a. | n.a. / OK / n.a. / OK | None. "n.a." means the published patch itself does not apply on that branch. That already happens before S4-05, and the top-level patch conflicts with the `verified/` six. |
| gui-agent `S4-06` | `verified/` 11330b + frontiers pipewire (9 commits); top-level `qubes-gui-agent-linux.patch` | OK; OK | OK; n.a. | None. No shared files. |
| input-proxy `S4-07` | `verified/frontiers/...-main.patch` (10 commits) | OK | (main only) | None |
| desktop-linux-manager `S4-08` | top-level `qubes-desktop-linux-manager.patch` | OK | n.a. | `AssignmentWrapper.device_description()`, line 748, is adjacent to the published `long_name` escape (see note 1) |
| qubes-manager `S4-10` | `verified/frontiers/qubes-manager-{main,r43}.patch` | OK | OK | `utils.py` is shared. Hunks are 101 lines apart. Runtime dependency: see note 2. |
| video-companion `S4-11` | `verified/frontiers/qubes-video-companion-main.patch` (7 commits) | OK | n.a. | None. The frontier series is main only and fails on r43 at commit 7/7, which already happens before S4-11. S4-11 touches a different file. |

Notes:
1. `S4-08-main` **does not apply** on plain upstream main, because it needs the published patch first. That is fine, but it must be stated. The published patch does not apply to r43 at all. `S4-08-r43` therefore makes the `long_name` escape itself, which means any later r43 backport of the published patch will conflict in `device_description()`.
2. `S4-10` **does apply** on plain upstream, but it calls `escape_for_rich_text()`, which only the frontier patch defines. On plain upstream `grep -c "def escape_for_rich_text"` returns 0, so those error paths would raise `NameError` or `AttributeError`. It must be sent in the same series, after the frontier patch.
3. Applicability check of all 22 lane patches on plain upstream: 21 OK. `qubes-desktop-linux-manager-main` FAILS, as expected from note 1 (`logs/compose-all22-pristine.log`).

## Problems in the lane's evidence

- **A compiler warning was suppressed** (`-Wno-clobbered`), which hid a real `-Werror` build break.
- **"Real" tests were extracted harnesses.** S4-01, S4-03, S4-04, S4-05 and S4-06 used copied functions or synthetic buffers instead of building and running the real component. A 33-byte XCB reply, for example, cannot occur. That is why four regressions were missed and one memory-safety finding was invented.
- **The "Clang -Werror clean" results apply only to the harnesses.**
- **The S4-07 pre-fix failure relied on a mock** with the wrong `systemctl` semantics.
- **Missing trailer.** The inner patches (i3 `0002`, xfwm4 `0010`) have no `Co-authored-by` trailer. The outer commits do.

## Freshness and live state

- **Upstream:** re-fetched today. The main and release4.3 SHAs of all 11 repos match the lane ledger.
- **Live dom0:** Qubes 4.3.2, read-only queries only. Installed versions match the upstream release4.3 version files:

  | Package | Installed version |
  |---|---|
  | `qubes-gui-daemon` | 4.3.18 |
  | `xfwm4` | 4.18.0-4 |
  | `xfce4-screensaver` | 4.18.4-5 |
  | `qubes-desktop-linux-manager` | 4.3.26 |
  | `qubes-manager` | 4.3.25 |
  | `qubes-input-proxy` | 1.0.47 |

  `xscreensaver`, `i3` and `awesome` are not installed. Freshness against the security-testing repository metadata was not re-checked, because no dom0 changes were allowed.
- **No live test inside Qubes is claimed.** Every regression and fix was shown on the real upstream component in Fedora 41 containers.

## How to re-run

All commands run on `aws`. Set `V=/srv/qubes-lab/runs/saturation-20261204/verify-opus-s4` and `TB=/srv/qubes-lab/runs/saturation-20261204/lane-s4/work/tarballs`.

```sh
podman run --rm --network=none -v $V:/v:Z localhost/verify-opus-s4-fc41c bash /v/tests/run_mfndev_pointer.sh            # S4-06
podman run --rm --network=none -e VARIANTS="pre post postfix" -v $V:/v:Z -v $TB:/srv-tarballs:ro,Z \
       localhost/verify-opus-s4-fc41c bash /v/tests/run_xfwm4_title.sh                                               # S4-03
cd $V/compose && ./build_gd.sh r43-S4-05 $V/compose/trees/qubes-gui-daemon-verified6-r43 HEAD [$V/compose/fix-s4-05-png-static.patch]   # S4-05
podman run --rm --network=none -v $V:/v:Z localhost/verify-opus-s4-fc41c bash /v/tests/run_awesome_real.sh           # S4-04
podman run --rm --network=none -v $V:/v:Z -v $TB:/srv-tarballs:ro,Z localhost/verify-opus-s4-fc41c bash /v/tests/run_i3_real.sh   # S4-01
podman run --rm --network=none -v $V/tests:/t:Z localhost/verify-opus-s4-fc41 bash /t/run_ss_race.sh                 # S4-05 locker race
cd $V/compose && ./stack.sh <repo> <branch> <label> <patch>...                                                          # task 2
```
