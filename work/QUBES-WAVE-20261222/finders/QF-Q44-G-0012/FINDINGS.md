# Security Audit Findings: Q44-G-0012

Chunk: `Q44-G-0012` (`r44`, `qubes-gui-daemon/gui-daemon/xside.c:4275-5173`).

## LEAD Q44-G-0012-01 | qubes-gui-daemon/gui-daemon/xside.c:4294 | Unbounded MSG_CREATE window creation (windows_count_limit unimplemented) allows cross-qube dom0/GuiVM Xorg and gntdev resource exhaustion

- **Trust boundary & call chain:** `guest -> GuiVM` (compromised AppVM/DispVM GUI agent -> dom0/GuiVM `qubes-guid` -> shared dom0 Xorg server, `xfwm4`, `icon-receiver`, and dom0 `/dev/xen/gntdev`).
  - `main()` (`qubes-gui-daemon/gui-daemon/xside.c:5431-5432`) -> `handle_message()` (`xside.c:4277-4380`, specifically lines `4294-4321` for `MSG_CREATE` and `4368-4372` for `MSG_WINDOW_DUMP`) -> `handle_create()` (`xside.c:3249-3307`) -> `mkwindow()` (`xside.c:358-461`) -> `XCreateWindow()` / `XChangeProperty()` on the shared dom0 Xorg server; and `handle_window_dump()` (`xside.c:4218-4267`) -> `qubes_xcb_send_xen_fd()` (`xside.c:3980-4050`) -> `ioctl(IOCTL_GNTDEV_MAP_GRANT_REF)` + `xcb_shm_attach_fd_checked()` -> `shmoverride/shmoverride.c:mmap()` inside the shared dom0 Xorg process.
  - Meanwhile `gui-daemon/guid.conf:65-67` documents `# windows_count_limit = 500;`, but `parse_vm_config()` (`xside.c:5008-5115`) never parses it and `xside.h` / `xside.c` define no window-count limit field or check.
- **Attacker control, vulnerable code, and failure mode:** An untrusted guest controls the stream of `struct msg_hdr` and `struct msg_create` messages over its GUI vchan (36 bytes per `MSG_CREATE`) and chooses arbitrary unique 32-bit `untrusted_hdr.window` IDs, plus optional `MSG_WINDOW_DUMP` (with 1 to `MAX_GRANT_REFS_COUNT` = 98,304 grant refs per window, even reusing the same guest grant ref) and `MSG_MAP`.
  ```c
  // qubes-gui-daemon/gui-daemon/xside.c:4294-4321
      l = list_lookup(g->remote2local, untrusted_hdr.window);
      if (untrusted_type == MSG_CREATE) {
          if (l) {
              fprintf(stderr,
                  "CREATE for already existing window id 0x%x?\n",
                  untrusted_hdr.window);
              exit(1);
          }
          window = untrusted_hdr.window;
      } else {
  ...
      switch (untrusted_type) {
      case MSG_CREATE:
          CHECK_LEN(sizeof(struct msg_create), CREATE);
          handle_create(g, window);
          break;
  ```
  Because no cap on open windows per qube is enforced in `handle_message()` or `handle_create()`:
  1. Each `MSG_CREATE` allocates a `struct windowdata` and two `struct genlist` nodes (turning `list_lookup` into O(N) per message / O(N^2) CPU) and creates a real X11 window with 8+ properties (including `_NET_WM_ICON` copying `g->icon_data` when loaded) inside the **single shared dom0/GuiVM Xorg server** (and notifies dom0's global `icon-receiver` via `CreateNotifyEvent`, growing `remote2local_window_map` / `local2remote_window_map` in `window-icon-updater/icon-receiver:244-246`).
  2. Pairing `MSG_CREATE` with `MSG_WINDOW_DUMP` (`xside.c:4368-4372`) attaches one persistent `XShmAttachFd` `/dev/xen/gntdev` `mmap` VMA inside the **shared dom0 Xorg process** per window (up to ~65,000 windows to saturate Linux's default `vm.max_map_count = 65530` in Xorg even with 1-page windows, or far fewer windows mapping large grant-ref counts against dom0's shared Xen grant maptrack table / Xorg memory). By stopping just below the threshold where its own `qubes-guid` hits `ENOMEM`/`BadAlloc` and staying connected, one compromised qube can persistently starve dom0's shared Xorg server and `/dev/xen/gntdev` so other qubes' `qubes-guid` instances fail `IOCTL_GNTDEV_MAP_GRANT_REF` (`err(1)`) or `xcb_shm_attach_fd_checked` (`qubes_xcb_handler -> exit(1)`), or trigger OOM of dom0 Xorg/`xfwm4`.
- **Preconditions under Qubes OS defaults & unverified assumptions:** Any default GUI-enabled AppVM or DispVM can trigger this with zero user interaction. Unverified at runtime: exact dom0 `vm.max_map_count`, `gnttab_max_maptrack_frames`, and `xen-gntdev` limit values in stock Qubes OS 4.3/4.4 dom0 (and whether `qubes-guid` hits Xorg per-client XID limit `2^20`-`2^21` vs `vm.max_map_count = 65530` vs Xen maptrack limit vs Xorg OOM first; note Qubes historically treats pure availability DoS as outside QSB scope, though it matches the audit's cross-boundary persistent DoS threat-model impact).
- **Decisive observation for verification:** From a single throwaway guest, measure dom0 Xorg RSS, Xorg `/proc/<xorg_pid>/maps` VMA count, and another healthy qube's ability to create/map a new window before and after sending a bounded burst (e.g., 1,000–65,000) of `MSG_CREATE` (+ 1-page `MSG_WINDOW_DUMP`) messages; verify whether `qubes-guid` rejects window creation past a cap (currently it accepts all of them until Xorg/gntdev/OOM fails, breaking window attachment for a sibling qube).
- **Duplicate check:** **New** — not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/` (`audit/phase1/gui-daemon.md` and `advisories/` cover `MSG_CLIPBOARD_DATA` leak F1, `icon-receiver` 2048x2048 icon size, and `qubesdb`/`qmemman` DoS in `ADV:06`, but not unbounded `MSG_CREATE` / unimplemented `windows_count_limit`).
- **Presence in `r43`:** **Yes** — identical code in `/srv/lanes/qubeswave/trees/r43/qubes-gui-daemon/gui-daemon/xside.c:4023-4122` (`handle_message`) and `4734-4826` (`parse_vm_config`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-gui-daemon/gui-daemon/xside.c:handle_message`: checked `handle_create` (`xside.c:3249-3307`), `handle_window_dump` (`xside.c:4218-4267`), `handle_mfndump` (`xside.c:4092-4162`), `handle_destroy` (`xside.c:3332-3361`), `handle_map` (`xside.c:3836-3894`). None enforce a per-qube window count or aggregate mapped-grant-page budget.
  - `qubesidx.py query --tree r44 "unbounded window creation list_insert without count limit XCreateWindow"`: checked `handle_create` (`xside.c:3249-3307`), `mkwindow` (`xside.c:358-461`), `map_vm_window` (`xside.c:2089-2096`), `restack_windows` (`xside.c:3780-3831`), `check_window_references` (`xside.c:3313-3328`), and additionally inspected `qubes-gui-daemon/window-icon-updater/icon-receiver:230-289`, which maintains unbounded `remote2local_window_map` / `local2remote_window_map` dicts fed by dom0 X11 `CreateNotifyEvent`s from `qubes-guid`.
- **Confidence:** `medium` — the missing `windows_count_limit` enforcement, O(N) list growth, and unbounded `XCreateWindow` / `xcb_shm_attach_fd_checked` VMA creation in shared dom0 Xorg are directly verified in source, while the exact cross-qube failure threshold on live dom0 (`vm.max_map_count` vs Xen maptrack vs Xorg OOM) depends on runtime dom0 limits and has not been run live here.

## LEAD Q44-G-0012-02 | qubes-gui-daemon/gui-daemon/xside.c:4694 | LP64 2x heap buffer overflow and empty-token assert abort in parse_cmdline_prop() while running setuid-root (EUID 0)

- **Trust boundary & call chain:** `local dom0/GuiVM qubes-group user -> root (EUID 0)` inside setuid-root `/usr/bin/qubes-guid` (`%attr(4750,root,qubes)` in `qubes-gui-daemon/rpm_spec/gui-daemon.spec.in:173`, `chmod 4750` in `debian/qubes-gui-daemon.postinst:10`). Not reachable from an untrusted guest under Qubes defaults.
  - `main()` (`xside.c:5216`) -> `parse_cmdline()` (`xside.c:5236` -> `4856-4862`, stores `-p` `optarg` in `g->extra_props[i].raw_option`) -> `mkghandles()` (`xside.c:5352` -> `729`, **before** privilege drop at `xside.c:5363-5370`) -> `parse_cmdline_prop()` (`xside.c:4645-4722`, specifically lines `4684-4715`).
- **Attacker control, vulnerable code, and failure mode:** A local caller in group `qubes` supplies `-p PROP=c:v1,v2,...,vN` on `qubes-guid`'s command line. On 64-bit Linux (`LP64`), `sizeof(long) == 8`, but `parse_cmdline_prop()` allocates only `nelements * 4` bytes and then writes `nelements` 8-byte `long` values via `strtoul`, overflowing the heap allocation by `4 * nelements` bytes of caller-controlled 64-bit integers while `EUID == 0`:
  ```c
  // qubes-gui-daemon/gui-daemon/xside.c:4684-4711
          } else if (strcmp(type, "c") == 0) {
              char *value_tok;
              long *value_c;
              int nelements, i;

              nelements = 1;
              for (i = 0; value[i] != '\0'; i++)
                  if (value[i] == ',')
                      nelements++;

              value_c = malloc(nelements * 4);
              if (!value_c) {
                  fprintf(stderr, "Out of memory\n");
                  exit(1);
              }
              i = 0;
              while ((value_tok = strtok(value, ","))) {
                  errno = 0;
                  value_c[i] = strtoul(value_tok, NULL, 0);
                  if (errno) {
                      perror("strtoul");
                      exit(1);
                  }
                  i++;
                  value = NULL;
              }
              assert(i == nelements);
  ```
  Additionally, consecutive, leading, or trailing commas (e.g., `c:1,,2`) make `strtok` yield fewer tokens than `nelements`, aborting at `assert(i == nelements)` (`4710`); and `strdup(value)` (`4670`) and `malloc(sizeof(Atom))` (`4676`) are not checked for NULL.
- **Preconditions under Qubes OS defaults & unverified assumptions:** Requires local execution of `/usr/bin/qubes-guid` as a member of group `qubes` in dom0 or a GuiVM (`sys-gui*`). In default dom0, `%qubes` already has passwordless `sudo` (so this does not cross a guest->dom0 boundary and does not escalate privileges on a stock dom0); it is only a local privilege-escalation surface on hardened dom0 or `sys-gui*` setups where `qubes` group members are unprivileged. Verified via `qubes-core-admin/qubes/ext/core_features.py` and tracker records that untrusted guests cannot inject `-p` arguments.
- **Decisive observation for verification:** Running `parse_cmdline_prop()` (or `qubes-guid -p TEST_PROP=c:1,2,3,4`) under AddressSanitizer on x86-64 triggers `heap-buffer-overflow WRITE of size 8` past the `4 * nelements`-byte allocation; passing `c:1,,2` aborts on `assert(i == nelements)`.
- **Duplicate check:** **Already reported** — tracked in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md` (`QubesOS/qubes-issues#11330`, open PR `QubesOS/qubes-gui-daemon#191`; also F6 in `audit/phase1/gui-daemon.md`), still unpatched in `r44`.
- **Presence in `r43`:** **Yes** — identical `value_c = malloc(nelements * 4);` at `/srv/lanes/qubeswave/trees/r43/qubes-gui-daemon/gui-daemon/xside.c:4433`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-gui-daemon/gui-daemon/xside.c:parse_cmdline_prop`: checked `parse_cmdline` (`xside.c:4772-4930`), `parse_cmdline_config_path` (`xside.c:4620-4643`), `qubes-app-linux-input-proxy/src/input-proxy-receiver.c:parse_options` (`472-566`), `shmoverride.c:parse_display_name` (`313-358`), `qubes_get_all_atom_properties` (`xside.c:640-665`). None share the `malloc(nelements * 4)` pattern.
  - `qubesidx.py query --tree r44 "malloc nelements 4 long XChangeProperty format 32 buffer overflow"` plus grep for `XChangeProperty(..., 32, ...)` across `r44`: checked `mkwindow` (`xside.c:386-453`), which passes 4-byte `&g->pid` (`pid_t`, line `400`) and `&g->label_color_rgb` (`uint32_t`, line `429`) to `XChangeProperty(..., format=32, ..., nelements=1)` where Xlib reads an 8-byte `long` on LP64 (adjacent intra-struct read of 4 bytes on little-endian x86-64, outside this chunk; no other `malloc(n * 4)` heap write overflow found).
- **Confidence:** `low` (for cross-boundary Qubes default security impact, because it is local-only and `%qubes` has passwordless root in default dom0; `high` that the LP64 heap buffer overflow itself is present in `r44` and `r43` and runs while `EUID == 0`).

## LEAD Q44-G-0012-03 | qubes-gui-daemon/gui-daemon/xside.c:4922 | Default screensaver_names only contains "xscreensaver", allowing compromised qube popups above Qubes 4.3/4.4 xfce4-screensaver lock screen

- **Trust boundary & call chain:** `guest -> GuiVM` (compromised AppVM/DispVM mapping override-redirect windows -> dom0 `xfce4-screensaver` lock screen UI integrity).
  - `main()` (`xside.c:5236`) -> `parse_cmdline()` (`xside.c:4772-4930`, specifically lines `4922-4923`) sets `g->screensaver_names[0] = "xscreensaver"` when `--screensaver-name` is not supplied.
  - At runtime, when a compromised guest sends `MSG_CREATE` (with `override_redirect=1`) + `MSG_MAP`: `handle_message()` (`xside.c:4326-4328`) -> `handle_map()` (`xside.c:3836-3894`) -> `restack_windows()` (`xside.c:3780-3831`) -> `should_keep_on_top()` (`xside.c:3746-3775`, lines `3765-3770`).
- **Attacker control, vulnerable code, and failure mode:** An untrusted qube controls when it creates, maps, and draws to override-redirect popup windows (up to 90% of the screen area under `MAX_OVERRIDE_REDIRECT_PERCENTAGE`). Because `parse_cmdline()` only populates `"xscreensaver"` by default:
  ```c
  // qubes-gui-daemon/gui-daemon/xside.c:4922-4923
      if (screensaver_name_num == 0)
          g->screensaver_names[0] = "xscreensaver";
  ```
  `should_keep_on_top()` compares every dom0 override-redirect window's `WM_CLASS` `res_name` against `g->screensaver_names[]` (`xside.c:3765-3770`). On default Qubes OS 4.3/4.4 Xfce desktops, the lock screen is `xfce4-screensaver` (not `xscreensaver`), so `should_keep_on_top()` returns `false`, `restack_windows()` never places the guest popup below the lock screen, and the compromised qube can render arbitrary popup content on top of the locked dom0 screen (e.g., obscuring or visually spoofing the lock screen; note that `restack_windows()` in chunk `Q44-G-0011` also stops scanning at `vm_window->local_winid`, requiring a companion fix when remapping popups).
- **Preconditions under Qubes OS defaults & unverified assumptions:** Default Qubes OS 4.3/4.4 Xfce installation using `xfce4-screensaver`, with `qubes-guid` launched without an explicit `--screensaver-name xfce4-screensaver` override (note: verify whether `qvm-start-daemon` in `qubes-core-admin-client` passes `--screensaver-name` in R4.4; prior live tests on 4.3.2 documented in `ADV:43-LOW` confirmed it did not and popups rendered above the lock screen, though keyboard input still went to the lock screen rather than the qube).
- **Decisive observation for verification:** On a live Qubes OS Xfce desktop locked with `xfce4-screensaver`, map an override-redirect window from an AppVM and check X11 stacking order (`XQueryTree`) and root-window capture: without `xfce4-screensaver` in `g->screensaver_names` (and full-stack search in `restack_windows`), the guest popup stacks above the `xfce4-screensaver` window and is visible on the locked screen.
- **Duplicate check:** **Already reported** — tracked in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup.md` and open PR `QubesOS/qubes-gui-daemon#201` (`[open/bug:mid] Keep qube popups below the xfce4-screensaver lock screen`), still unmerged in `r44`.
- **Presence in `r43`:** **Yes** — identical `g->screensaver_names[0] = "xscreensaver";` at `/srv/lanes/qubeswave/trees/r43/qubes-gui-daemon/gui-daemon/xside.c:4650`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-gui-daemon/gui-daemon/xside.c:parse_cmdline`: checked `parse_cmdline_prop` (`xside.c:4645-4722`), `parse_cmdline_config_path` (`xside.c:4620-4643`), `parse_vm_config` (`xside.c:5008-5115`), `parse_config` (`xside.c:5117-5156`), `input-proxy-receiver.c:parse_options`, `gpg-common.c:parse_options`.
  - `qubesidx.py query --tree r44 "xscreensaver screensaver_names lock screen window class"`: checked `should_keep_on_top` (`xside.c:3746-3775`, direct consumer of `screensaver_names`) and `restack_windows` (`xside.c:3780-3831`, which additionally stops traversal early when it encounters `vm_window->local_winid`, as documented in `ADV:43-LOW`). No other repository in `r44` maintains a `screensaver_names` list.
- **Confidence:** `high` — directly visible in `r44` and `r43` source (`xside.c:4922-4923` / `4650`) and previously reproduced on bare-metal Qubes OS 4.3.2 (`ADV:43-LOW` / `QubesOS/qubes-gui-daemon#201`).
