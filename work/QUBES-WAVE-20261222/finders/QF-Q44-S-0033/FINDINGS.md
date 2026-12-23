# Security Audit Findings — Chunk Q44-S-0033

## LEAD Q44-S-0033-01 | qubes-core-agent-linux/qubes-rpc/nautilus/qvm_copy_nautilus.py:73 | Un-decoded `recent://` `target_uri[7:]` slicing enables cross-qube file substitution in Nautilus Copy, Move, and Open-in-DispVM actions

- **Trust boundary & exact call chain:**
  `untrusted peer qube (or untrusted archive source) -> victim GNOME AppVM (Nautilus Recent) -> higher-trust destination qube (via Copy/Move to other qube) or DispVM (via Edit/View in disposable qube)` (cross-qube confused-deputy file substitution).
  - Copy path: `nautilus-python` -> `CopyToAppvmItemExtension.get_file_items` (`qubes-core-agent-linux/qubes-rpc/nautilus/qvm_copy_nautilus.py:30-43`) -> `CopyToAppvmItemExtension.on_menu_item_clicked` (`qvm_copy_nautilus.py:67-81`) -> `GLib.spawn_async` -> `/usr/lib/qubes/qvm-copy-to-vm.gnome` (`qvm-copy-to-vm.gnome:31-35,63-88`) -> `qrexec-client-vm -- @default qubes.Filecopy /usr/lib/qubes/qfile-agent` (`qfile-agent.c:103-112`, strips `dirname` and sends `basename`).
  - Move path: `nautilus-python` -> `MoveToAppvmItemExtension.get_file_items` (`qubes-core-agent-linux/qubes-rpc/nautilus/qvm_move_nautilus.py:30-43`) -> `MoveToAppvmItemExtension.on_menu_item_clicked` (`qvm_move_nautilus.py:67-80`) -> `GLib.spawn_async` -> `/usr/lib/qubes/qvm-move-to-vm.gnome` (`qvm-copy-to-vm.gnome:31-35,71-73`, copies substituted file and then `rm -rf -- "$@"` deletes the substituted twin while leaving the user-selected file behind).
  - Disposable-VM path: `nautilus-python` -> `OpenInDvmItemExtension.get_file_items` (`qubes-core-agent-linux/qubes-rpc/nautilus/qvm_dvm_nautilus.py:32-45`) -> `OpenInDvmItemExtension.on_menu_item_clicked` (`qvm_dvm_nautilus.py:78-94`) -> `GLib.spawn_async` -> `/usr/bin/qvm-open-in-dvm [--view-only] <file_path>` (also missing `--` option terminator at `:91`) -> `qrexec-client-vm -- @dispvm qubes.OpenInVM /usr/lib/qubes/qopen-in-vm` (`qopen-in-vm.c:30-35`, strips `dirname` and sends only `basename`).

- **Attacker-controlled input, vulnerable code, and failure mode:**
  An untrusted peer qube sending files via `qubes.Filecopy` controls all directory and file names inside `~/QubesIncoming/<peer>/`. Under default `qubes.Filecopy` policy (no `+allow-all-names` required), `qubes_pure_string_safe_for_display()` (`qubes-linux-utils/qrexec-lib/unicode.c:316`) allows every printable ASCII byte `0x20..0x7E`, including both space (`0x20`) and `%` (`0x25`) as well as `#` (`0x23`), `?` (`0x3F`), and safe UTF-8 characters. Thus an attacker can deliver a benign file under a path containing a space or special character (for example, `Q4 Report/contract.pdf` or `invoice final.pdf`) alongside a malicious twin whose path uses literal percent-encoding (for example, `Q4%20Report/contract.pdf` or `invoice%20final.pdf`).

  Vulnerable code (all three sibling files in this chunk):

  `qubes-core-agent-linux/qubes-rpc/nautilus/qvm_copy_nautilus.py:67-81`:
  ```python
            elif file_uri_scheme == 'recent':
                try:
                    file_info = file_location.query_info(
                            Gio.FILE_ATTRIBUTE_STANDARD_TARGET_URI, 0, None)
                    target_uri = file_info.get_attribute_string(
                            Gio.FILE_ATTRIBUTE_STANDARD_TARGET_URI)
                    paths.append(target_uri[7:])
                except GLib.GError:
                    pass

        # Double-check if the file is not gone in the meantime
        cmd = [path for path in paths if os.path.exists(path)]
        cmd.insert(0, '/usr/lib/qubes/qvm-copy-to-vm.gnome')
        pid = GLib.spawn_async(cmd)[0]
        GLib.spawn_close_pid(pid)
  ```

  `qubes-core-agent-linux/qubes-rpc/nautilus/qvm_move_nautilus.py:67-80`:
  ```python
            elif file_uri_scheme == 'recent':
                try:
                    file_info = file_location.query_info(
                            Gio.FILE_ATTRIBUTE_STANDARD_TARGET_URI, 0, None)
                    target_uri = file_info.get_attribute_string(
                            Gio.FILE_ATTRIBUTE_STANDARD_TARGET_URI)
                    paths.append(target_uri[7:])
                except GLib.GError:
                    pass
        # Double-check if the file is not gone in the meantime
        cmd = [path for path in paths if os.path.exists(path)]
        cmd.insert(0, '/usr/lib/qubes/qvm-move-to-vm.gnome')
        pid = GLib.spawn_async(cmd)[0]
        GLib.spawn_close_pid(pid)
  ```

  `qubes-core-agent-linux/qubes-rpc/nautilus/qvm_dvm_nautilus.py:78-94`:
  ```python
            elif file_uri_scheme == 'recent':
                try:
                    file_info = file_location.query_info(
                            Gio.FILE_ATTRIBUTE_STANDARD_TARGET_URI, 0, None)
                    target_uri = file_info.get_attribute_string(
                            Gio.FILE_ATTRIBUTE_STANDARD_TARGET_URI)
                    file_path = target_uri[7:]
                except GLib.GError:
                    return

            command = ['/usr/bin/qvm-open-in-dvm']
            if view_only:
                command.append('--view-only')
            command.append(file_path)

            pid = GLib.spawn_async(command)[0]
            GLib.spawn_close_pid(pid)
  ```

  When the user opens the benign file `Q4 Report/contract.pdf` in a GTK/GNOME application, `GtkRecentManager` writes its RFC 3986 percent-encoded URI `file:///home/user/QubesIncoming/<peer>/Q4%20Report/contract.pdf` to `~/.local/share/recently-used.xbel`. In Nautilus's **Recent** (`recent://`) view, `gvfsd-recent` resolves the URI with `g_file_new_for_uri()`, stats the real benign file `Q4 Report/contract.pdf`, and displays `contract.pdf` (the unreviewed `Q4%20Report/contract.pdf` is never opened and does not appear in Recent). When the user right-clicks that Recent entry and invokes "Copy to other qube...", "Move to other qube...", "Edit in disposable qube", or "View in disposable qube", slicing `target_uri[7:]` without URI decoding yields `/home/user/QubesIncoming/<peer>/Q4%20Report/contract.pdf`. Because that attacker-planted twin exists on disk, `os.path.exists()` returns `True` (in copy/move), and the extension silently passes the attacker's twin file to `qvm-copy-to-vm.gnome`, `qvm-move-to-vm.gnome`, or `qvm-open-in-dvm`. Crucially, both `qfile-agent.c:103-112` and `qopen-in-vm.c:30-35` strip the parent directory and transfer only the basename (`contract.pdf`), so the `%20` in the parent directory disappears completely in transit: the destination qube (e.g., `vault` or `work`) or DispVM receives the attacker's file under the expected name `contract.pdf`. Additionally, `qvm_dvm_nautilus.py:91` omits `--` before `file_path` and all three `on_menu_item_clicked` handlers omit `target_uri` `None`/local-path validation (`Gio.File.new_for_uri(target_uri).get_path()`).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Requires a GNOME/Nautilus qube with the official `qubes-core-agent-nautilus` package installed (default Qubes OS templates ship Xfce/Thunar, which uses `qvm-actions.sh` with `%F` local paths and is unaffected; Fedora/Debian GNOME templates ship `qubes-core-agent-nautilus`).
  - Requires the attacker to deliver both the spaced/special-character path and its percent-encoded twin path into the intermediate qube (feasible via a single `qubes.Filecopy` directory transfer from an untrusted peer qube or via an unpacked archive/repository).
  - Requires the user to have opened the benign file in an app that records it in `~/.local/share/recently-used.xbel` (e.g., inspecting a document in a staging/work qube before transferring it to a higher-trust qube), and then invoke the Qubes context-menu action specifically from Nautilus's **Recent** view (`recent://`) rather than the normal folder view (`file://`, which calls `file_location.get_path()` and is unaffected).
  - Unverified in this source-only audit: exact live interaction with GNOME Nautilus + `gvfsd-recent` on Qubes OS 4.3/4.4 (URI encoding verified locally against `gi.repository.Gio.File.new_for_path(...).get_uri()`, confirming `file:///.../Q4%20Report/contract.pdf` slices to `/.../Q4%20Report/contract.pdf` while `Gio.File.new_for_uri(uri).get_path()` returns `/.../Q4 Report/contract.pdf`).

- **Decisive verification observation:**
  In a GNOME qube with `qubes-core-agent-nautilus`, place a benign file `Q4 Report/contract.pdf` (content A) and a distinct file `Q4%20Report/contract.pdf` (content B) inside `~/QubesIncoming/<peer>/` (delivered via `qubes.Filecopy`), register `Q4 Report/contract.pdf` in GTK Recent (`recently-used.xbel`), then open Nautilus Recent, right-click the displayed `contract.pdf` entry, and run:
  1. "Copy to other qube..." -> observe whether `~/QubesIncoming/<victim>/contract.pdf` in the destination qube contains content B (vulnerable) vs content A (fixed with `Gio.File.new_for_uri(target_uri).get_path()`).
  2. "Move to other qube..." -> observe whether content B is delivered to the destination qube and `Q4%20Report/contract.pdf` is deleted while `Q4 Report/contract.pdf` remains (vulnerable) vs content A moved and deleted (fixed).
  3. "View in disposable qube" / "Edit in disposable qube" -> observe whether the disposable qube opens content B (vulnerable) vs content A (fixed), and verify `--` is passed before `file_path` in `qvm_dvm_nautilus.py`.

- **Duplicate check against `history.tsv` and `ref/tracker/`:**
  - `history.tsv`: No QSB, advisory, or submitted upstream PR covers this bug. (`QSB-009` and `QSB-119` are in `qopen-in-vm.c`; closed PR `QubesOS/qubes-core-agent-linux#716` touched `qvm-copy-to-vm.gnome` error reporting.)
  - `ref/tracker/`: **Partially documented in `EXP-U12-04`** (`ref/tracker/work/EXP-U12/finding-04/report.md`, `ref/tracker/work/EXP-U12-ver/SUMMARY.md`, `ref/tracker/proofs/QubesOS__qubes-core-agent-linux__initialize-home-chown-and-nautilus-recent/README.md`). `EXP-U12-04` already noted `target_uri[7:]` missing percent-decoding across all three Nautilus scripts and missing `--` in `qvm_dvm_nautilus.py`, **but treated it solely as a functional bug (`bug:low`, held in tracker, not submitted upstream)** and missed the cross-qube file-substitution (confused-deputy) attack via twin paths (`Q4 Report/contract.pdf` vs `Q4%20Report/contract.pdf`) and `qfile-agent`/`qopen-in-vm` dirname stripping. `EXP-U12-ver` also noted an open community PR (`QubesOS/qubes-core-agent-linux#684`) rewriting `qvm_dvm_nautilus.py`.

- **Presence in `r43`:**
  Yes. `diff -u` and `r43-delta.tsv` confirm all three files (`qvm_copy_nautilus.py`, `qvm_dvm_nautilus.py`, `qvm_move_nautilus.py`) are byte-for-byte identical in `r43` and `r44`.

- **Cross-repo variant check:**
  - `qubesidx.py similar` on `CopyToAppvmItemExtension.on_menu_item_clicked`, `OpenInDvmItemExtension.on_menu_item_clicked`, and `MoveToAppvmItemExtension.on_menu_item_clicked` returned the sibling Caja extensions (`qubes-core-agent-linux/qubes-rpc/caja/qvm_{copy,move,dvm}_caja.py`) as the top external hits (scores `0.79`-`0.94`), plus `qvm-copy-to-vm.gnome`, `qvm-open-in-vm`, `qopen-in-vm.c`, and `qubes-desktop-linux-common/qubesappmenus*`.
    - Checked `caja/qvm_{copy,move,dvm}_caja.py`: Caja extensions do **not** implement `recent://` handling or `target_uri[7:]` slicing (they call `file_obj.get_location().get_path()` directly; `caja/qvm_dvm_caja.py:48-51` likewise omits `--` before `gio_file.get_path()`, though `get_path()` for local files always begins with `/`).
    - Checked `kde/*.desktop` (`%U`), `pcmanfm-qt/*.desktop` (`%F` -> `qvm-actions.sh`), and `thunar/uca_qubes.xml` (`%F` -> `qvm-actions.sh`): none perform manual `target_uri[7:]` slicing.
  - `qubesidx.py query "parse file:// URI slice without percent-decoding Gio standard target-uri recent"` plus tree-wide grep for `STANDARD_TARGET_URI|target_uri|file://|\[7:\]` across `r44`:
    - Checked `qubes-core-agent-linux/qubes-rpc/vm-log.c:117-122`: strips `"file://"` prefix on a dom0-controlled QubesDB `log-backend` config value, not a percent-encoded GVfs URI.
    - Checked `qubes-core-agent-linux/qubes-rpc/bookmark/qvm_bookmark.sh:10`: writes `file://$HOME/QubesIncoming` to GTK bookmarks, not parsing untrusted URIs.
    - Checked `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:681`: slices `untrusted_args[7:]` for `--list=` integer option parsed via `sanitize_int(..., 1, 1000)`, unrelated.
    - No other repository in `r44` uses `STANDARD_TARGET_URI` or slices `file://` URIs from `recent://`.

- **Confidence:**
  `medium` — The root-cause bug (`target_uri[7:]` mismatch against `Gio.File.new_for_uri(target_uri).get_path()`), `qubes.Filecopy`'s acceptance of both space and `%` (`unicode.c:316`), and dirname stripping in `qfile-agent.c:103-112` and `qopen-in-vm.c:30-35` are all directly confirmed in source and local `Gio.File` evaluation. Confidence is bounded at `medium` rather than `high` because real-world impact depends on narrow preconditions (GNOME/Nautilus rather than default Xfce/Thunar, user opening the benign file in a GTK app so it enters `recently-used.xbel`, user invoking the Qubes action specifically from Nautilus Recent rather than the folder view, and attacker planting both the benign and percent-encoded twin paths), and the live `gvfsd-recent` end-to-end flow was not executed in this source-only pass.
