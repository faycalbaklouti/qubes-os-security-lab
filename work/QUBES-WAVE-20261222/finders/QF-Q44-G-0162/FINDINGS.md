## LEAD Q44-G-0162-01 | qubes-desktop-linux-common/qubesappmenus/receive.py:131 | Quadratic ReDoS and 4x UCS-4 RAM amplification in get_appmenus() allow any qube to starve CPUs and OOM dom0 via qubes.SyncAppMenus

- **Trust boundary & call chain:** `guest -> dom0` (and `guest -> GuiVM`).
  1. `qubes-core-admin/qubes-rpc-policy/90-default.policy:64`: `qubes.SyncAppMenus * @anyvm dom0 allow` (also `qubesappmenus/qubes.SyncAppMenus.policy:6`).
  2. Any unprivileged qube triggers `qubes.SyncAppMenus` in `dom0` (up to `MAX_FDS = 256` concurrent qrexec connections per VM in `qubes-core-qrexec/libqrexec/qrexec.h:34` and `daemon/qrexec-daemon.c:96,99`).
  3. `qubes-desktop-linux-common/qubesappmenus/qubes.SyncAppMenus:5,8` runs `/usr/bin/qvm-sync-appmenus` (`qubesappmenus/receive.py:392` `main()`) with no per-VM lock or rate limit.
  4. `receive.py:407-414` sets `use_stdin = True` (since `QREXEC_REMOTE_DOMAIN` is set) -> `retrieve_appmenus_templates(vm, use_stdin=True)` (`:387`) -> `get_appmenus(None)` (`:124-203`).

- **Attacker control, vulnerable code, and root cause:**
  The untrusted qube controls the entire `stdin` byte stream passed to `qubes.SyncAppMenus` and the number of concurrent `qubes.SyncAppMenus` invocations.

  Vulnerable code (`qubes-desktop-linux-common/qubesappmenus/receive.py:128-138` and `:161-170`):
  ```python
      appmenus_line_limit_left = appmenus_line_count
      untrusted_appmenulist = []
      if vm is None:
          while appmenus_line_limit_left > 0:
              untrusted_line = sys.stdin.readline(appmenus_line_size)
              if not untrusted_line:
                  break
              untrusted_appmenulist.append(untrusted_line.strip())
              appmenus_line_limit_left -= 1
          if appmenus_line_limit_left == 0:
              raise qubesadmin.exc.QubesException("Line count limit exceeded")
  ...
      line_rx = re.compile(
          r"([a-zA-Z0-9._-]+?)(?:\.desktop)?:"
          r"([a-zA-Z0-9-]+(?:\[[a-zA-Z@_]+\])?)\s*=\s*(.*)")
      ignore_rx = re.compile(r"\A.*([a-zA-Z0-9._-]+.desktop):(#.*|\s*)\Z")
      for untrusted_line in untrusted_appmenulist:
          # Ignore blank lines and comments
          if not untrusted_line or ignore_rx.match(untrusted_line):
              continue
          # use search instead of match to skip file path
          untrusted_m = line_rx.search(untrusted_line)
  ```

  Two flaws compound into severe `dom0` CPU and memory exhaustion:
  1. **Quadratic O(N^2) ReDoS in both `ignore_rx` and `line_rx`:** `ignore_rx` (`\A.*([a-zA-Z0-9._-]+.desktop):(#.*|\s*)\Z`) pairs greedy `.*` with overlapping `[a-zA-Z0-9._-]+`, and `line_rx.search()` runs an unanchored search starting with lazy `([a-zA-Z0-9._-]+?)(?:\.desktop)?:`. On a 1,017–1,023-character line containing repeated `.desktop` substrings (or plain alphanumeric characters) without `:`/`=`, CPython's backtracking engine performs O(N^2) steps per line: measured locally on AMD EPYC Genoa at **~2.6–3.8 ms** in `ignore_rx.match()` plus **~16.1–19.1 ms** in `line_rx.search()` = **~19.9–21.7 ms per line**. Across 99,999 lines (one call under `appmenus_line_count = 100000`), a single invocation burns **~1,993–2,167 seconds (~33–36 minutes) of 100% CPU** on one dom0 core (slower on laptop CPUs).
  2. **4x UCS-4 RAM amplification + full-input buffering on `sys.stdin`:** Unlike the `vm is not None` branch (`:142-151`), which reads raw bytes and enforces `'ascii'`, the `vm is None` (`qubes.SyncAppMenus`) branch reads text-mode UTF-8 via `sys.stdin.readline(1024)` (counting code points, not bytes) and buffers all 99,999 lines in `untrusted_appmenulist` before parsing. Prefixing a 1,017-char ASCII backtracking line with a single 4-byte UTF-8 code point (e.g. `U+1F600`, adding only 4 wire bytes) widens the entire CPython `str` object to `PyUnicode_4BYTE_KIND` (`sys.getsizeof` = 4,132 bytes per 1,021 wire bytes), holding **~394 MiB** (>400 MiB RSS with list/allocator overhead) in `dom0` RAM for the entire 33+ minute ReDoS execution.
  3. **No concurrency control:** Neither `qubes.SyncAppMenus` nor `receive.py` acquires a per-VM lock or rate-limits calls. Launching ~10–12 concurrent `qubes.SyncAppMenus` calls from a single untrusted AppVM or DispVM pins all dom0 vCPUs at 100% for half an hour and allocates ~4+ GiB of RAM in dom0 (which defaults to <=4 GiB RAM), triggering the dom0 OOM killer or freezing the host.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: **None beyond code execution in any running qube** (AppVM, DispVM, TemplateVM, `sys-net`, `sys-usb`). `qubes.SyncAppMenus * @anyvm dom0 allow` is enabled by default in `90-default.policy:64`.
  - Unverified assumptions: Exact wall-clock duration and RSS on a live Qubes dom0 kernel/Python build (microbenchmarked in Python on this x86_64 host; live behavior of `qrexec-client` keeping `qubes.SyncAppMenus` alive while the guest holds stdout open was verified by source inspection in `daemon/qrexec-daemon-common.c:553-590`, not executed live).

- **Decisive observation for verification:**
  From an unprivileged AppVM on default Qubes OS, invoke `qubes.SyncAppMenus` feeding 99,999 lines each consisting of one 4-byte UTF-8 character followed by 113 copies of `a.desktop` (1,018 characters, ~102 MB total) and measure the resulting dom0 `qvm-sync-appmenus` process RSS (expected ~400+ MiB, ~4x wire bytes) and CPU time (expected tens of minutes on a single core before returning); after fixing (reading binary ASCII lines, streaming line-by-line instead of buffering all lines, replacing backtracking regexes with linear-time `split`/`rpartition` or anchored non-overlapping patterns, lowering `appmenus_line_count`, and serializing per-VM syncs with a lock), the same input should finish in under 1 second with negligible (<20 MiB) RSS.

- **Duplicate check:**
  **New.** Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `DOM0-BOM-07` (`ref/tracker/audit/tcb/dom0-bom-remaining-tcb.md:40,207`) and `AUDIT:entry-points-2026-12-17` (`ref/tracker/docs/audits/entry-points-2026-12-17.md:196-217`) only cover the icon disk-exhaustion bug in `process_appmenus_templates()` (Lead 02 below).
  - `EXP-U7/covered-clean.md:29` explicitly treated `receive.py` parsing as clean except for the line-count/icon-disk note. Neither the O(N^2) ReDoS in `ignore_rx`/`line_rx` nor the 4x UCS-4 RAM amplification via UTF-8 `sys.stdin.readline()` was previously reported or fixed.

- **Status in `r43`:**
  Identical (`diff -u trees/r43/qubes-desktop-linux-common/qubesappmenus/receive.py trees/r44/qubes-desktop-linux-common/qubesappmenus/receive.py` is empty).

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-desktop-linux-common/qubesappmenus/receive.py:get_appmenus`: top hits were within `qubes-desktop-linux-common/qubesappmenus/` (`retrieve_appmenus_templates`, `main`, `Appmenus.get_whitelist`, `Appmenus.get_available`, `process_appmenus_templates`).
  - `qubesidx.py query 'readline untrusted regex search parse lines from stdin or vm service' --tree r44`: checked top hits `qubes-core-qrexec/qrexec/policy/parser.py:Rule.from_line_service` (uses `line.split()`, no regex backtracking), `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:GpgServer.read_one_line_from_client` (reads binary bytes with `MAX_LINE_LENGTH`, no backtracking regex), and grepped all `re.compile` calls containing `.*`/`+?`/`*?` across `r44/*.py`: only `qubes-core-admin/qubes/utils.py:486` (`\A(?P<segment>[0-9a-f]{4})[_:](?P<rest>.*)\Z`, anchored fixed-length prefix, linear) and `qubes-core-admin/qubes/dochelpers.py:346` (doc builder only) matched; no other vulnerable untrusted-input ReDoS variant found.

- **Confidence:** `high` — default `@anyvm -> dom0 allow` reachability is confirmed in `90-default.policy:64`, exact O(N^2) runtime (~20 ms/line, ~33–36 min per 99,999 lines) and ~394 MiB UCS-4 memory footprint were directly measured in Python against the verbatim regexes and string layout.

---

## LEAD Q44-G-0162-02 | qubes-desktop-linux-common/qubesappmenus/receive.py:332 | Unbounded dom0 disk exhaustion via uncapped qubes.SyncAppMenus icon writes and leaked apps.tempicons PNGs

- **Trust boundary & call chain:** `guest -> dom0` (and `guest -> GuiVM`).
  1. `qubes-core-admin/qubes-rpc-policy/90-default.policy:64`: `qubes.SyncAppMenus * @anyvm dom0 allow`.
  2. Any unprivileged qube (including an auto-cleanup DispVM, since `receive.py:main()` does not skip `vm.klass == 'DispVM' and vm.auto_cleanup`) invokes `qubes.SyncAppMenus` with synthetic `<appmenu_name>:Icon=x` lines.
  3. `qubes.SyncAppMenus` -> `receive.py:392` `main()` -> `retrieve_appmenus_templates()` (`:414`) -> `get_appmenus(None)` (`:124`) -> `process_appmenus_templates()` (`:421`, lines `285-373`).
  4. For each entry, `process_appmenus_templates()` calls `qubesimgconverter.Image.get_xdg_icon_from_vm(vm, ...)` (`:338-340`) -> `vm.run_service('qubes.GetImageRGBA')` (up to `2048x2048` RGBA = 16 MiB) -> `icon.save(icondest)` (`:346`) writing a PNG (~16.8 MB for random pixels) to `~/.local/share/qubes-appmenus/<vm>/apps.tempicons/<appmenu_name>.png`, followed by `create_template()` (`:356`) and `appmenusext.appmenus_update(vm)` (`:422`).

- **Attacker control, vulnerable code, and root cause:**
  The untrusted qube controls the number of distinct `appmenu_name` entries (up to 99,999 per call and unlimited across repeated calls) and returns arbitrary `2048x2048` RGBA pixel payloads via its own `qubes.GetImageRGBA` service.

  Vulnerable code (`qubes-desktop-linux-common/qubesappmenus/receive.py:322-371`):
  ```python
      for appmenu_name in appmenus.keys():
          appmenu_path = os.path.join(
              templates_dir,
              appmenu_name) + '.desktop'
          if os.path.exists(appmenu_path):
              vm.log.info("Updating {0}".format(appmenu_name))
          else:
              vm.log.info("Creating {0}".format(appmenu_name))

          if 'Icon' in appmenus[appmenu_name]:
              # the following line is used for time comparison
              icondest = os.path.join(template_icons_dir,
                                      appmenu_name + '.png')

              try:
                  icon = qubesimgconverter.Image. \
                      get_xdg_icon_from_vm(vm, appmenus[appmenu_name]['Icon'])
                  if os.path.exists(icondest):
                      old_icon = qubesimgconverter.Image.load_from_file(icondest)
                  else:
                      old_icon = None
                  if old_icon is None or icon != old_icon:
                      icon.save(icondest)
              except Exception as e:  # pylint: disable=broad-except
                  ...

          create_template(appmenu_path, appmenu_name,
              appmenus[appmenu_name], legacy_appmenus)

      # Delete appmenus of removed applications
      for appmenu_file in os.listdir(templates_dir):
          if not appmenu_file.endswith('.desktop'):
              continue
          if has_qubes_start and appmenu_file == 'qubes-start.desktop':
              continue
          if appmenu_file[:-len('.desktop')] not in appmenus:
              vm.log.info("Removing {0}".format(appmenu_file))
              os.unlink(os.path.join(templates_dir,
                  appmenu_file))
  ```

  Four design/implementation gaps combine to permit unbounded persistent disk exhaustion of dom0's `/` filesystem:
  1. **No cap on entry count or total icon bytes per qube:** up to 99,999 distinct `appmenu_name` entries per call, each writing up to ~16.8 MB PNG to `apps.tempicons/`.
  2. **Icons fetched and written before entry validation:** `icon.save(icondest)` (`:346`) executes before `create_template()` (`:356`) checks required fields (`Name`), so icon-only lines (`a1:Icon=x`) still write 16.8 MB PNGs even though no `.desktop` template is created.
  3. **Stale icons are never deleted:** Lines 360-371 delete removed `.desktop` files from `templates_dir` (`apps.templates`), but never delete stale `.png` files from `template_icons_dir` (`apps.tempicons`). Repeated calls with fresh names accumulate PNGs permanently until dom0's root filesystem is full (and without `menu-items` set, `appicons_create()` in `qubesappmenus/__init__.py:567-576` additionally tints and duplicates every icon into `apps.icons`).
  4. **Auto-cleanup DispVMs are not skipped in `main()` (`:418-421`):** Although `appmenus_create`/`appicons_create` return early for `vm.klass == 'DispVM' and vm.auto_cleanup`, `receive.py` still runs `process_appmenus_templates()` for them, allowing even a short-lived disposable to fill dom0 disk while running (until removed on shutdown).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: Code execution in any running qube able to serve `qubes.GetImageRGBA` and call `qubes.SyncAppMenus` (`@anyvm -> dom0 allow` by default).
  - Unverified assumptions: None (this exact behavior was already reproduced on bare-metal Qubes OS 4.3.2 in `ref/tracker/docs/audits/entry-points-2026-12-17.md:196-217`, storing 100.8 MB across two 3-entry calls with stale icons surviving).

- **Decisive observation for verification:**
  Call `qubes.SyncAppMenus` from a test qube twice with distinct entry names (including an entry without `Name=`), serving `2048x2048` random RGBA bytes from `qubes.GetImageRGBA`; verify that all PNGs accumulate in `~/.local/share/qubes-appmenus/<vm>/apps.tempicons/` without deletion and without a byte/count cap. After fixing (validating required fields before icon fetch, bounding entry count and icon dimensions/bytes per qube, deleting stale PNGs in `template_icons_dir`, and skipping auto-cleanup DispVMs), verify stale icons are removed and storage stays strictly bounded.

- **Duplicate check:**
  **Already documented in internal tracker (no upstream issue/PR filed yet).** Recorded in `/srv/lanes/qubeswave/history.tsv:255` (`AUDIT:entry-points-2026-12-17`), `/srv/lanes/qubeswave/ref/tracker/docs/audits/entry-points-2026-12-17.md:196-217` ("Any qube can make dom0 store icons without limit"), and `/srv/lanes/qubeswave/ref/tracker/audit/tcb/dom0-bom-remaining-tcb.md:40,207` (`DOM0-BOM-07`). No matching open issue or PR exists in `/srv/lanes/qubeswave/ref/tracker/docs/submissions.md`.

- **Status in `r43`:**
  Identical (`diff -u` empty between `trees/r43` and `trees/r44`).

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-desktop-linux-common/qubesappmenus/receive.py:process_appmenus_templates`: checked `qubesappmenus/__init__.py:Appmenus.appicons_create` (lines 534-583 — DOES unlink icons not in `expected_icons`, but mirrors all icons in `apps.tempicons` into `apps.icons` when no `menu-items` whitelist is set, doubling disk usage).
  - `qubesidx.py query 'get_xdg_icon_from_vm or GetImageRGBA save icon file from untrusted vm' --tree r44`: checked `qubes-gui-daemon/window-icon-updater/icon-receiver:IconReceiver.retrieve_icon_for_window` (lines 303-322 — stores icons in X11 `_NET_WM_ICON` properties in memory per window rather than persisting unbounded files to dom0 disk) and `qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:Image.get_xdg_icon_from_vm` (`ICON_MAXSIZE = 2048`, single-image helper).

- **Confidence:** `high` — confirmed by direct source inspection and previously reproduced end-to-end on bare-metal Qubes OS 4.3.2 in `entry-points-2026-12-17.md`.

---

## LEAD Q44-G-0162-03 | qubes-desktop-linux-common/qubesappmenus/receive.py:140 | Pipe deadlock in get_appmenus() pull path (p.wait() before p.stdout.close() and unread p.stderr) allows an untrusted VM to hang dom0 qvm-sync-appmenus

- **Trust boundary & call chain:** `guest -> dom0` (and `guest -> GuiVM`).
  1. Triggered whenever `dom0` pulls appmenus from a VM (`use_stdin = False`):
     - `qubes-desktop-linux-common/qubesappmenusext/__init__.py:273-275`: `@qubes.ext.handler('template-postinstall') async def on_template_postinstall(self, vm, event): await self.run_as_user(['qvm-sync-appmenus', vm.name])` (fired by `qubes-core-admin/qubes/ext/core_features.py:232` when a TemplateVM/StandaloneVM first advertises `qrexec=1`).
     - Manual `qvm-sync-appmenus <vm>` or `qvm-sync-appmenus --force-rpc <vm>` invoked by dom0 user/tools.
  2. `receive.py:392` `main()` (`env_vmname is None` or `args.force_rpc`) sets `use_stdin = False` (`:408`) -> `retrieve_appmenus_templates(vm, use_stdin=False)` (`:414`) -> `get_appmenus(vm)` (`:387`, lines `140-158`).
  3. `vm.run_service('qubes.GetAppmenus')` (`qubesadmin/app.py:986-995`) spawns `qrexec-client` with `stdin=subprocess.PIPE`, `stdout=subprocess.PIPE`, `stderr=subprocess.PIPE`.

- **Attacker control, vulnerable code, and root cause:**
  The untrusted VM controls the `qubes.GetAppmenus` stdout and stderr streams.

  Vulnerable code (`qubes-desktop-linux-common/qubesappmenus/receive.py:140-158`):
  ```python
      else:
          p = vm.run_service('qubes.GetAppmenus')
          while appmenus_line_limit_left > 0:
              untrusted_line = p.stdout.readline(appmenus_line_size)
              if not untrusted_line:
                  break
              try:
                  untrusted_line = untrusted_line.decode('ascii')
                  untrusted_appmenulist.append(untrusted_line.strip())
              except UnicodeDecodeError:
                  # simply ignore non-ASCII lines
                  pass
              appmenus_line_limit_left -= 1
          p.wait()
          p.stdout.close()
          if p.returncode != 0:
              raise qubesadmin.exc.QubesException(
                  "Error getting application list")
          if appmenus_line_limit_left == 0:
              raise qubesadmin.exc.QubesException("Line count limit exceeded")
  ```

  Three pipe-handling flaws allow the untrusted guest to hang `qvm-sync-appmenus` indefinitely in `dom0` (defeating the `appmenus_line_count` guard):
  1. **`p.wait()` before `p.stdout.close()` (`:152-153`):** Once the VM emits `appmenus_line_count` (100,000) lines and continues writing (>64 KiB pipe buffer), `get_appmenus()` breaks out of the `while` loop without closing `p.stdout` and blocks forever in `p.wait()`, while `qrexec-client` blocks writing to the full `p.stdout` pipe. Thus the intended `"Line count limit exceeded"` check at line 157 is unreachable whenever output exceeds the pipe buffer.
  2. **Unread `p.stderr` pipe:** `QubesLocal.run_service` defaults `stderr=subprocess.PIPE` (`qubesadmin/app.py:988`), which `get_appmenus()` never drains or redirects (`stderr=subprocess.DEVNULL`). Writing >64 KiB to stderr from `qubes.GetAppmenus` blocks `qrexec-client` on `p.stderr` while `receive.py` blocks on `p.stdout.readline()`.
  3. **Unclosed `p.stdin` and missing termination/timeout:** `p.stdin` (`subprocess.PIPE`) is never closed, and `p.wait()` / `readline()` have no timeout or `p.terminate()` when `appmenus_line_limit_left == 0`.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: `dom0` invokes `qvm-sync-appmenus <vm>` (e.g. during `template-postinstall` for a newly installed/compromised StandaloneVM or TemplateVM, or when an admin runs `qvm-sync-appmenus <vm>` against an untrusted VM).
  - Scope caveat: Because `qubes.GetAppmenus` has no timeout in `receive.py` anyway, a malicious VM can already stall a dom0-initiated `qvm-sync-appmenus <vm>` call by sleeping in `qubes.GetAppmenus`; additionally, `on_template_postinstall` runs asynchronously inside `qubesd` so a hung child does not block the `qubesd` event loop for other qubes. However, the pipe-buffer deadlock defeats `appmenus_line_count` even for non-sleeping / overly verbose VMs and leaves wedged `qvm-sync-appmenus` + `qrexec-client` processes in dom0.

- **Decisive observation for verification:**
  Run `qvm-sync-appmenus <vm>` (or unit-test `get_appmenus(vm)` with a real `subprocess.Popen` pipe) where `qubes.GetAppmenus` outputs either 100,500 lines to stdout or 128 KiB to stderr before writing stdout; observe `get_appmenus()` hanging indefinitely in `p.wait()` / `p.stdout.readline()` instead of closing `p.stdout`, terminating `p`, and raising `QubesException("Line count limit exceeded")`.

- **Duplicate check:**
  **New.** Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`; no prior advisory, audit, or PR reports this pipe deadlock in `receive.py:140-158`.

- **Status in `r43`:**
  Identical (`diff -u` empty between `trees/r43` and `trees/r44`).

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-desktop-linux-common/qubesappmenus/receive.py:get_appmenus` and `qubesidx.py query 'run_service stdout readline wait close pipe deadlock' --tree r44`:
    - Checked `qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:274-288` (`Image.get_from_vm`): properly closes `p.stdin` (`:279`) and closes `p.stdout` in `finally:` (`:284`) before `p.wait()` (`:285`), though it likewise inherits `stderr=subprocess.PIPE` unread from `QubesLocal.run_service` (a sibling unread-stderr pipe deadlock if a VM writes >64 KiB to stderr in `qubes.GetImageRGBA`).
    - Checked `qubes-core-admin/qubes/vm/qubesvm.py:run_service_for_stdio` and `adminvm.py:run_service_for_stdio`: use `communicate()`, avoiding the pipe deadlock.

- **Confidence:** `medium` — the deadlock mechanism in `receive.py:140-158` is 100% certain by code inspection (`QubesLocal.run_service` defaults all three stdio streams to `subprocess.PIPE`), rated `medium` rather than `high` because security impact is limited to hanging a dom0-initiated pull (`qvm-sync-appmenus <vm>` / `template-postinstall`), where a malicious guest could already stall by sleeping due to the absence of timeouts.
