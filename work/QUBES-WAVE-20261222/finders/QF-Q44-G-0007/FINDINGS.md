# Security Audit Findings: Q44-G-0007 (`qubes-gui-daemon/gui-daemon/xside.c:1-895`)

## LEAD Q44-G-0007-01 | qubes-gui-daemon/gui-daemon/xside.c:747 | Missing O_CLOEXEC on inter_appviewer_lock_fd leaks locked flock across fork/exec into qrexec-client

- **Trust boundary:** `guest -> dom0` / `guest -> GuiVM` (compromised HVM/stubdom or standalone qube wedging the global `/run/qubes/appviewer.lock` mutex shared by all other qubes' `qubes-guid` processes and `qui-clipboard`, persisting even after the offending `qubes-guid` is killed or crashes).

- **Exact call chain:**
  1. `main()` (`qubes-gui-daemon/gui-daemon/xside.c:5352`) -> `mkghandles()` (`qubes-gui-daemon/gui-daemon/xside.c:747-748`): opens `/run/qubes/appviewer.lock` into `g->inter_appviewer_lock_fd` without `O_CLOEXEC`. (In `mkghandles()` at `xside.c:735-736`, stubdom-backed HVM qubes with `g->domid != g->target_domid` also enable `g->qrexec_clipboard = 1` automatically; standalone qubes can also opt in via `qubes.FeaturesRequest` setting `rpc-clipboard=True` -> `-Q`, as documented in `ENTRY-GUI-AUDIO-20261217` L1.)
  2. User triggers global clipboard copy or paste in a window of the untrusted qube:
     - Copy path (`qrexec_clipboard == 1`): `is_special_keypress()` (`xside.c:1808`) -> `fetch_qubes_clipboard_using_qrexec()` (`xside.c:1271`) acquires `inter_appviewer_lock(g, 1)` (`flock(g->inter_appviewer_lock_fd, LOCK_EX)` at `xside.c:3956`) -> `run_clipboard_rpc(g, CLIPBOARD_COPY)` (`xside.c:1210,1246,1248`) forks and execs `/usr/lib/qubes/qrexec-client` (dom0) or `/usr/bin/qrexec-client-vm` (GuiVM) for `qubes.ClipboardCopy`.
     - Paste path (`qrexec_clipboard == 1`): `is_special_keypress()` (`xside.c:1842`) acquires `inter_appviewer_lock(g, 1)` -> `paste_qubes_clipboard_using_qrexec()` (`xside.c:1899 -> 1310`) -> `run_clipboard_rpc(g, CLIPBOARD_PASTE)` (`xside.c:1210,1246,1248`) forks and execs `qrexec-client` / `qrexec-client-vm` for `qubes.ClipboardPaste`.
     - Non-dom0 GuiVM paste policy path (`!g->in_dom0`, applies to all qubes including normal Linux AppVMs): `is_special_keypress()` (`xside.c:1842`) acquires `inter_appviewer_lock(g, 1)` -> `evaluate_clipboard_policy()` (`xside.c:1867 -> 1754`) -> `evaluate_clipboard_policy_domU()` (`xside.c:1598,1607`) forks and execs `/usr/bin/qrexec-client-vm` for `@adminvm policy.EvalGUI+qubes.ClipboardPaste+{text,image}`.
  3. Neither `run_clipboard_rpc()` (`xside.c:1214-1250`), `evaluate_clipboard_policy_domU()` (`xside.c:1602-1612`), `qubes-core-qrexec/daemon/qrexec-client.c`, nor `qubes-core-qrexec/agent/qrexec-client-vm.c` closes inherited file descriptors >= 3.
  4. When the parent `qubes-guid` is killed (`SIGTERM` -> `dummy_signal_handler()` at `xside.c:4400-4401` calls `_exit(0)` without unlocking, or `SIGKILL`) or crashes while the child is blocked, the orphaned child retains the open file description holding `LOCK_EX`.

- **Attacker control, verbatim vulnerable code, and mechanism:**
  ```c
  // qubes-gui-daemon/gui-daemon/xside.c:747-754
      g->inter_appviewer_lock_fd = open("/run/qubes/appviewer.lock",
              O_RDWR | O_CREAT, 0660);
      if (g->inter_appviewer_lock_fd < 0) {
          perror("create lock");
          exit(1);
      }
      /* ignore possible errors */
      fchmod(g->inter_appviewer_lock_fd, 0660);
  ```
  Unlike every other device and lock file descriptor in `xside.c` (`xen_dir_fd` at `xside.c:687`, `xen_fd` at `xside.c:689`, `dup_fd` at `xside.c:4004`, `guid_boot_lock` at `xside.c:5184`, `shmid_filename` at `xside.c:5274`, `/dev/null` at `xside.c:5308`), `g->inter_appviewer_lock_fd` is opened without `O_CLOEXEC`.

  Under Linux `flock(2)` semantics, an advisory lock is attached to the kernel open file description rather than to a process. When `qubes-guid` calls `flock(g->inter_appviewer_lock_fd, LOCK_EX)` and then `fork()` + `execl()` into `qrexec-client` or `qrexec-client-vm`, the child inherits a file descriptor referring to that same locked open file description, and `execl()` leaves it open because `FD_CLOEXEC` is not set. A compromised HVM/stubdom or standalone qube controls its `qubes.ClipboardCopy` and `qubes.ClipboardPaste` RPC handlers and can stall them indefinitely. Even if an administrator or system service stops or restarts the wedged `qubes-guid` process (`SIGTERM` invokes `dummy_signal_handler` -> `_exit(0)` without `LOCK_UN`; `SIGKILL` terminates immediately), the kernel does not release `LOCK_EX` while the orphaned `qrexec-client` / `qrexec-client-vm` still holds the inherited FD. Every other qube's `qubes-guid` blocks in `inter_appviewer_lock(g, 1)` on any window SHM map/resize (`handle_mfndump_common()` at `xside.c:3991`) or global clipboard action (`xside.c:1271,1397,1536,1842`), and `qui-clipboard` blocks in `appviewer_lock()` (`qui/clipboard.py:115-121`), until the orphaned `qrexec-client` is manually located and killed or the attacking qube is forcefully killed.

  Secondary dom0/GuiVM-local hardening note: `mkghandles()` also runs before `qubes-guid` (`4750 root:qubes`) drops privileges at `xside.c:5363-5370`, and line 747 omits `O_NOFOLLOW` on `/run/qubes/appviewer.lock` (inside `qubes`-group-writable `/run/qubes`), though exploiting `O_NOFOLLOW` requires local `qubes` group access inside dom0/GuiVM rather than guest access. Adding `O_CLOEXEC | O_NOFOLLOW` to `open()` at `xside.c:747` fixes both.

- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - For the `guest -> dom0` path: the untrusted qube must use `qrexec_clipboard == 1` (automatic in `mkghandles:735-736` for stubdom-GUI HVM qubes where `domid != target_domid`, or obtained by any standalone qube via `qubes.FeaturesRequest` setting `os=Windows` + `qrexec=1` per `ENTRY-GUI-AUDIO-20261217` L1), the user must press the global copy or paste shortcut in that qube's window, and the qube's `qubes-guid` is then terminated/restarted while the RPC is stalled.
  - For the `guest -> GuiVM` (`sys-gui`) policy-prompt path: requires opt-in GuiVM (`g->in_dom0 == false`) and `qubes-guid` termination while `qrexec-client-vm` is awaiting `policy.EvalGUI`.
  - Unverified assumption: live kernel/system reproduction was not executed (source review only); `qrexec-client` and `qrexec-client-vm` were verified in `r44` source to contain no `close_range`/`closefrom` or FD-sweep loop, and `libqrexec` was not exhaustively inspected for an init-time FD sweep (none is standard in `qrexec-client`).

- **Decisive observation for verification (description only):**
  Start a qube with `qrexec_clipboard` enabled whose `qubes.ClipboardCopy` handler sleeps without exiting, trigger global copy (`Ctrl+Shift+C`) in its window, then inspect `/proc/<qrexec-client-pid>/fd` to confirm the child `qrexec-client` holds an open FD pointing to `/run/qubes/appviewer.lock`. Send `SIGTERM` (or `SIGKILL`) to that qube's `qubes-guid` process and verify via `lslocks` / `/proc/locks` and a non-blocking `flock -n /run/qubes/appviewer.lock` probe (or opening a new window in a second qube) that `LOCK_EX` remains held by the orphaned `qrexec-client` after `qubes-guid` has exited. After adding `O_CLOEXEC` at `xside.c:747`, repeat and confirm `qrexec-client` has no FD to `/run/qubes/appviewer.lock` and killing `qubes-guid` immediately releases the lock.

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - `history.tsv`: no entry for `appviewer.lock`, `inter_appviewer_lock`, or `O_CLOEXEC` in `qubes-gui-daemon`.
  - `ref/tracker/work/ENTRY-GUI-AUDIO-20261217/FINDINGS.md` (lead L1): already reported the related issue that `fetch_qubes_clipboard_using_qrexec()` / `paste_qubes_clipboard_using_qrexec()` hold `inter_appviewer_lock` while waiting in `run_clipboard_rpc()` (`xside.c:1184-1285`, outside this chunk). That report did **not** identify the missing `O_CLOEXEC` at `mkghandles()` (`xside.c:747`), which causes the exclusive lock to leak into the child process and persist even after `qubes-guid` is killed, and also affects `evaluate_clipboard_policy_domU()` in a GuiVM. Status: **new distinct bug (compounding L1)**.

- **Comparison with `r43`:**
  **Present (identical).** `/srv/lanes/qubeswave/trees/r43/qubes-gui-daemon/gui-daemon/xside.c:747-748` has the exact same `open("/run/qubes/appviewer.lock", O_RDWR | O_CREAT, 0660);` without `O_CLOEXEC` or `O_NOFOLLOW`.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 10 r44:qubes-gui-daemon/gui-daemon/xside.c:mkghandles`: returned `xside.c` functions (`mkghandles`, `handle_create`, `cleanup`, `main`, `handle_cursor`, `reload`, `mkwindow`, `handle_destroy`, `qubes_xcb_send_xen_fd`, `qubes_xcb_handler`). Checked `main()` (`xside.c:5274,5308`) and `qubes_xcb_send_xen_fd()` (`xside.c:4004`) — all use `O_CLOEXEC` (note `logfd` at `xside.c:5328` lacks `O_CLOEXEC` before `dup2` to fd 1/2, then closed if `> 2`, not a lock FD).
  - `qubesidx.py query --tree r44 -k 12 "open lock file flock without O_CLOEXEC inherited across fork exec"`:
    - `qubes-gui-daemon/gui-daemon/xside.c:get_boot_lock:5184`: clean — already uses `O_WRONLY | O_CREAT | O_NOFOLLOW | O_CLOEXEC`.
    - `qubes-gui-daemon/gui-daemon/xside.c:inter_appviewer_lock:3949-3960`: calls `flock(g->inter_appviewer_lock_fd, cmd)` on the FD opened at line 747.
    - `qubes-gui-daemon/shmoverride/shmoverride.c:try_init:501`: clean — opens `/dev/xen/gntdev` with `O_PATH | O_CLOEXEC | O_NOCTTY`.
    - `qubes-linux-utils/not-script/not-script.c:open_file:35` and `open_loop_dev:56`: clean — both use `O_CLOEXEC | O_NOCTTY | O_NOFOLLOW`.
    - `qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:_lock:82`, `qubes-core-qrexec/qrexec/policy/admin.py:PolicyAdmin._lock:168`, `qubes-core-admin/qubes/app.py:Qubes._acquire_lock:1621`: clean — Python 3 `os.open()` sets `O_CLOEXEC` by default (PEP 446).

- **Confidence:** `medium` — high certainty on the C defect and verified FD inheritance through `qrexec-client.c`/`qrexec-client-vm.c` in both `r44` and `r43`; rated `medium` overall because the cross-boundary impact is availability-only persistent DoS (which Qubes OS security policy generally classifies below QSB severity) and requires `qrexec_clipboard` (stubdom HVM / Windows / standalone qube) plus a user clipboard shortcut and `qubes-guid` termination while stalled (or GuiVM policy prompt plus `qubes-guid` termination).
