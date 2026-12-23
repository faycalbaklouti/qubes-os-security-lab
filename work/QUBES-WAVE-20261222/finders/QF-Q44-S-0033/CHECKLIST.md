# Bug-Class Audit Checklist — Chunk Q44-S-0033

Target files (`r44`, byte-for-byte identical to `r43` per `diff -u` and `r43-delta.tsv`):
- `qubes-core-agent-linux/qubes-rpc/nautilus/qvm_copy_nautilus.py` (lines 1-81, 2 functions)
- `qubes-core-agent-linux/qubes-rpc/nautilus/qvm_dvm_nautilus.py` (lines 1-94, 2 functions)
- `qubes-core-agent-linux/qubes-rpc/nautilus/qvm_move_nautilus.py` (lines 1-80, 2 functions)

## a. C memory & integer safety
- **Checked:** All three files in this chunk (`qvm_copy_nautilus.py:1-81`, `qvm_dvm_nautilus.py:1-94`, `qvm_move_nautilus.py:1-80`) are pure Python PyGObject extensions using `Nautilus`, `GObject`, `GLib`, and `Gio`. Checked external native callees invoked by these scripts (`qfile-agent.c`, `qubes-fs-tree-check.c`, `qopen-in-vm.c`) solely to understand how arguments passed from Python are processed.
- **Found:** Clean (not applicable to Python memory/integer management in this chunk; no ctypes, struct packing, or raw FFI buffers).

## b. Shared memory & double-fetch
- **Checked:** Checked all multi-step file checks between `get_file_items` and `on_menu_item_clicked` (`qvm_copy_nautilus.py:24-43,61-78`; `qvm_dvm_nautilus.py:26-45,69-86`; `qvm_move_nautilus.py:24-43,61-77`) and between `os.path.exists(path)` (`qvm_copy_nautilus.py:78`, `qvm_move_nautilus.py:77`) and downstream execution in `qfile-agent` / `qopen-in-vm`.
- **Found:** No cross-domain shared memory (vchan/Xen grants/X11 SHM/QubesDB). Local filesystem/recent-entry TOCTOU between menu open and click is intra-VM only (a remote peer qube cannot race or mutate local paths in the victim VM without a separate user-authorized transfer). However, `on_menu_item_clicked` re-queries `standard::target-uri` without re-checking `target_uri.startswith('file://')` or `target_uri is not None` (`qvm_copy_nautilus.py:69-73`, `qvm_dvm_nautilus.py:80-84`, `qvm_move_nautilus.py:69-73`).

## c. Path, filename & filesystem safety
- **Checked:** Checked how `file://` and `recent://` items are resolved into filesystem paths in `qvm_copy_nautilus.py:33-40,61-78`, `qvm_dvm_nautilus.py:35-42,69-86`, and `qvm_move_nautilus.py:33-40,61-77`. Checked `qubes_pure_string_safe_for_display()` (`qubes-linux-utils/qrexec-lib/unicode.c:311-328`), `qfile-agent.c:103-112`, and `qopen-in-vm.c:30-35`, and verified GLib `Gio.File.new_for_path(...).get_uri()` vs `target_uri[7:]` behavior.
- **Found (LEAD Q44-S-0033-01):** All three extensions resolve `recent://` items via raw string slicing `target_uri[7:]` (`qvm_copy_nautilus.py:73`, `qvm_dvm_nautilus.py:84`, `qvm_move_nautilus.py:73`) instead of URI-decoding with `Gio.File.new_for_uri(target_uri).get_path()`. Because `standard::target-uri` is percent-encoded (spaces -> `%20`, `#` -> `%23`, `?` -> `%3F`, `%` -> `%25`, non-ASCII UTF-8 -> `%XX`), and `qubes.Filecopy` permits all printable ASCII `0x20..0x7E` (both space and `%`) under default policy, a compromised peer qube can deliver both a benign file under a spaced/special path (e.g. `Q4 Report/contract.pdf`) and a malicious percent-encoded twin (`Q4%20Report/contract.pdf`). Selecting the benign file in Nautilus Recent causes copy/move/open-in-dvm to operate on the attacker's twin file instead, while `qfile-agent` and `qopen-in-vm` strip the parent directory so the destination qube or DispVM receives `contract.pdf` with no visible `%20` indicator.
- **Found (non-security functional/hygiene):**
  - `os.path.exists(path)` (`qvm_copy_nautilus.py:78`, `qvm_move_nautilus.py:77`) follows symlinks, so broken symlinks are silently dropped from copy/move selections.
  - `get_file_items` checks `target_uri.startswith('file://')` (`qvm_copy_nautilus.py:38`, `qvm_dvm_nautilus.py:40`, `qvm_move_nautilus.py:38`) rather than checking that `Gio.File.new_for_uri(target_uri).get_path()` returns a local path; a non-empty authority `file://host/path` would slice to a relative path `host/path` (intra-VM only, since `gvfsd-recent` validates local existence for `recent://`).
  - `OpenInDvmItemExtension.get_file_items` (`qvm_dvm_nautilus.py:24-48`) does not filter out directories (`file_obj.is_directory()`), so directory selections offer Edit/View in disposable qube and fail silently in `qvm-open-in-dvm`.

## d. Protocol framing & escaping
- **Checked:** Checked URI parsing/handling (`qvm_copy_nautilus.py:36-38,71-73`; `qvm_dvm_nautilus.py:38-40,82-84`; `qvm_move_nautilus.py:36-38,71-73`), GTK/Nautilus `MenuItem` construction (`qvm_copy_nautilus.py:48-51`; `qvm_dvm_nautilus.py:50-60`; `qvm_move_nautilus.py:48-51`), and downstream `qvm-open-in-vm:76-82,99-105` URL matching.
- **Found:**
  - `Nautilus.MenuItem` labels, names, tips, and icons are all hardcoded string literals; no untrusted filename is interpolated into UI strings (no Pango markup, format-string, or UI-spoofing injection in these scripts).
  - URI percent-encoding framing mismatch in `target_uri[7:]` is covered under **c** (`LEAD Q44-S-0033-01`).
  - Because `get_file_items` checks `startswith('file://')` rather than `file:///` (or `Gio.File.new_for_uri(target_uri).get_path()`), a locally forged `file://https://...` URI in `recently-used.xbel` would slice to `https://...` and trigger `qubes.OpenURL` in `qvm-open-in-vm:99-102`; not reachable from a peer qube because `recently-used.xbel` is intra-VM and `gvfsd-recent` requires a native local file.

## e. Command & option injection (Shell/C/Python)
- **Checked:** Checked every process spawn and argument list:
  - `qvm_copy_nautilus.py:78-81`: `GLib.spawn_async(['/usr/lib/qubes/qvm-copy-to-vm.gnome', *existing_paths])`
  - `qvm_move_nautilus.py:77-80`: `GLib.spawn_async(['/usr/lib/qubes/qvm-move-to-vm.gnome', *existing_paths])`
  - `qvm_dvm_nautilus.py:88-94`: `GLib.spawn_async(['/usr/bin/qvm-open-in-dvm', ('--view-only',), file_path])`
  - Traced callee option parsing in `qvm-copy-to-vm.gnome:31-35,63,73`, `qfile-agent.c:83-94`, `qubes-fs-tree-check.c:260-264`, `qvm-open-in-vm:45-56`, and `qopen-in-vm.c:107-120`.
- **Found:**
  - No shell execution (`GLib.spawn_async` executes `execv` directly with `flags=0`, no `G_SPAWN_SEARCH_PATH`, absolute binary paths); no shell metacharacter, word-splitting, glob, or `PATH` hijack for the spawned helper.
  - `qvm_dvm_nautilus.py:88-91` omits `'--'` before `file_path`. For normal `file://` items (`file_location.get_path()`) and local `file:///` `recent://` items (`target_uri[7:]`), the path always starts with `'/'`, so a peer-qube filename cannot inject a leading `'-'` option. Even if a local `file://-x` URI bypassed it, `qvm-open-in-vm:45-56` only accepts `--view-only`/`--help`/`--` and exits with `usage` when no filename remains. Still, omitting `'--'` is a defense-in-depth gap (noted alongside `LEAD Q44-S-0033-01`).
  - Note outside chunk: callee `qvm-copy-to-vm.gnome:34` passes `"$@"` to `/usr/lib/qubes/qfile-agent` without `--` (unlike `qvm-copy:111`), while `qvm-copy-to-vm.gnome` itself cannot be passed `--` by Nautilus because line 63 forwards `"$@"` after `--` to `qubes-fs-tree-check`. Not triggerable via Nautilus `file://` or `file:///` paths since they start with `'/'`.

## f. Policy, authorization & state machine
- **Checked:** Checked how user authorization maps to qrexec services (`qubes.Filecopy` via `qvm-copy-to-vm.gnome` / `qvm-move-to-vm.gnome`, `qubes.OpenInVM` via `qvm-open-in-dvm`), and whether the extensions bypass any qrexec policy or prompt.
- **Found:** All three extensions invoke the standard VM-side helpers (`qvm-copy-to-vm.gnome` -> `qrexec-client-vm -- @default qubes.Filecopy[+allow-all-names]`, `qvm-open-in-dvm` -> `qrexec-client-vm -- @dispvm qubes.OpenInVM`), so dom0 qrexec policy evaluation is never bypassed. However, under `LEAD Q44-S-0033-01`, the user's authorization is bound to the wrong file (confused deputy): the user selects and approves transferring or opening the vetted file displayed in Nautilus Recent, while the extension passes the attacker's percent-encoded twin path to the qrexec helper.

## g. Network & firewall
- **Checked:** Full chunk (`qvm_copy_nautilus.py:1-81`, `qvm_dvm_nautilus.py:1-94`, `qvm_move_nautilus.py:1-80`).
- **Found:** Clean (not applicable; no network sockets, firewall rules, nftables/iptables, or DNS logic).

## h. Error paths & resource exhaustion
- **Checked:** Checked exception handling, `None` returns, empty command lists, multi-selection loop control, and child-process reaping across all 6 functions.
- **Found (reliability/functional bugs, no cross-boundary security impact):**
  - Unhandled `AttributeError` / `TypeError` if `file_info.get_attribute_string(Gio.FILE_ATTRIBUTE_STANDARD_TARGET_URI)` returns `None` (`qvm_copy_nautilus.py:36-38,71-73`; `qvm_dvm_nautilus.py:38-40,82-84`; `qvm_move_nautilus.py:36-38,71-73`) or if `file_location.get_path()` returns `None` (`qvm_copy_nautilus.py:66,78`; `qvm_dvm_nautilus.py:75,91`; `qvm_move_nautilus.py:66,77`).
  - Empty `cmd` argument list in `qvm_copy_nautilus.py:78-80` and `qvm_move_nautilus.py:77-79`: if no paths pass `os.path.exists(path)` (e.g., all selected `recent://` files have spaces and no `%20` twin exists), `qvm-copy-to-vm.gnome` / `qvm-move-to-vm.gnome` is still spawned with zero file arguments and fails silently (`qubes-fs-tree-check` exits 1; `qvm-move-to-vm.gnome`'s EXIT trap checks `$? == 0` so `rm -rf` does not run). On mixed multi-selection, spaced `recent://` files are silently omitted while non-spaced ones are copied/moved.
  - Early `return` in `qvm_dvm_nautilus.py:77,86`: if one file in a multi-file selection is gone or raises `GLib.GError`, the loop returns immediately instead of `continue`, skipping all remaining selected files.
  - Uninitialized/stale `file_path` in `qvm_dvm_nautilus.py:72-91` if `file_uri_scheme` were ever neither `'file'` nor `'recent'` (normally prevented by `get_file_items`). Unused `import os.path` (`:1`) and unused `file_uri = file_location.get_uri()` (`:70`).
  - Child reaping: `GLib.spawn_async` with default `flags=0` double-forks so no zombie children accumulate; `GLib.spawn_close_pid(pid)` is safe. Spawning one `qvm-open-in-dvm` per selected file (`qvm_dvm_nautilus.py:68-94`) scales with the user's own selection, not an automatic remote trigger.

## i. Historical QSB & duplicate check
- **Checked:** Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/` for `nautilus`, `qvm_copy_nautilus`, `qvm_dvm_nautilus`, `qvm_move_nautilus`, `recent://`, `qvm-copy-to-vm.gnome`, `qvm-open-in-dvm`, and `qubes-core-agent-linux`.
- **Found:**
  - **QSB-009 (2014)** (`qsb-009-2014.txt`): `qopen-in-vm` leaked environment bytes past short filenames; mentions Nautilus integration only as a caller. Fixed in `qopen-in-vm.c` (`sendbuf[DVM_FILENAME_SIZE] = {0}`).
  - **QSB-118 (2026)** (`qsb-118-2026.txt`): dom0 RCE in `qvm-copy-to-vm` error reporting (`pack.c`, `qfile-dom0-agent.c`, `gui-fatal.c`). Unrelated to Nautilus extensions.
  - **QSB-119 (2026)** (`qsb-119-2026.txt`): format-string bug in `qopen-in-vm.c` (`gui_nonfatal` called with attacker filename); mentions Nautilus "Edit in disposable qube" as a caller and explicitly notes Qubes treats `qvm-open-in-vm` / GUI file-open integrations as operating on attacker-controlled filenames/paths. Fixed in `qopen-in-vm.c:68-71` (verified present in `r44`).
  - **Prior tracker entry `EXP-U12-04`** (`ref/tracker/work/EXP-U12/finding-04/report.md`, `ref/tracker/work/EXP-U12-ver/SUMMARY.md`, `ref/tracker/proofs/QubesOS__qubes-core-agent-linux__initialize-home-chown-and-nautilus-recent/README.md`): Already documented the `target_uri[7:]` missing percent-decoding bug in `qvm_{copy,move,dvm}_nautilus.py` and the missing `--` in `qvm_dvm_nautilus.py`, **but classified it strictly as a functional bug (`bug:low`, held in tracker, not sent upstream)** and did **not** identify the cross-qube file-substitution (confused-deputy) attack using `qubes.Filecopy`-allowed `%20` twin paths and `qfile-agent`/`qopen-in-vm` dirname stripping. Also noted open upstream PR `QubesOS/qubes-core-agent-linux#684` modifying `qvm_dvm_nautilus.py`.
  - **Closed PR `QubesOS/qubes-core-agent-linux#716`**: touched `qvm-copy-to-vm.gnome` error dialogs, not the Nautilus `.py` scripts.
