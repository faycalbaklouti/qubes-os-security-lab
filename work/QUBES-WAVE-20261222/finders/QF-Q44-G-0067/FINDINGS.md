# Security Findings: Q44-G-0067

## LEAD Q44-G-0067-01 | qubes-linux-utils/qrexec-lib/pack.c:55 | Incomplete remote filename sanitization permits Pango/Qt GUI markup injection in file-copy error dialogs

### Trust boundary and call chain
- **Boundaries:**
  1. `guest -> dom0`: Compromised target AppVM/DispVM receiving a `qvm-copy-to-vm` transfer from dom0, attacking dom0's error dialog (`qfile-dom0-agent`).
  2. `cross-qube RPC` (`peer qube -> VaultVM / trusted AppVM`): Compromised target qube receiving a GUI `qvm-copy` or `qvm-move` (`qvm-copy-to-vm.gnome` / `qvm-copy-to-vm.kde`, which sets `PROGRESS_TYPE=gui`) from a higher-trust qube, attacking the sender qube's error dialog (`qfile-agent`).
- **Call chain:**
  1. Target qube sends `struct result_header` (non-zero `error_code`, e.g., `EEXIST`), `struct result_header_ext` (`last_namelen`), and attacker-chosen `last_filename` bytes over qrexec stdout (sender's stdin fd `0`).
  2. `qubes-linux-utils/qrexec-lib/pack.c:65-93` (`wait_for_result`) reads `hdr`, `hdr_ext`, and up to `MAX_PATH_LENGTH` (`16384`) bytes of `last_filename` via `read_all()` (`qubes-linux-utils/qrexec-lib/ioall.c:69-95`).
  3. `qubes-linux-utils/qrexec-lib/pack.c:99` calls `sanitize_remote_filename(last_filename)` (`pack.c:55-63`).
  4. `qubes-linux-utils/qrexec-lib/pack.c:105,111,114,121,131` passes `last_filename` into `call_error_handler(...)` (`pack.c:22-33`), which invokes the registered `error_handler`:
     - VM sender: `qubes-core-agent-linux/qubes-rpc/qfile-agent.c:80` registers `qfile_gui_fatal` -> `qubes-core-agent-linux/qubes-rpc/gui-fatal.c:61-65` -> `produce_message` (`gui-fatal.c:16-52`), which runs `execlp("/usr/bin/zenity", "zenity", "--error", "--text", dialog_msg, NULL)` (`gui-fatal.c:45`) without `--no-markup` and falls back to `execlp("/usr/bin/kdialog", "kdialog", "--sorry", dialog_msg, NULL)` (`gui-fatal.c:46`).
     - Dom0 sender (post-QSB-118 `qubes-core-admin-linux/file-copy-vm/qfile-dom0-agent.c`, verified via tracker diff `patches/qubes-core-admin-linux.patch:155-165` and `w2-5-dom0-c-binaries-result.json:142-143`): invokes `kdialog --sorry` when present or `zenity --title "File copy/move error" --warning --text msg` without `--no-markup`.

### Attacker control, vulnerable code, and failure mode
The untrusted destination qube fully controls `hdr.error_code`, `hdr_ext.last_namelen`, and all bytes of `last_filename` (up to `16384` bytes; formatted into a `1024`-byte buffer in `gui-fatal.c:20-21` and `qfile-dom0-agent.c`).

Vulnerable code (`qubes-linux-utils/qrexec-lib/pack.c:55-63` and `98-106`):
```c
static void sanitize_remote_filename(char *untrusted_filename)
{
    for (; *untrusted_filename; ++untrusted_filename) {
        if (*untrusted_filename < ' ' ||
            *untrusted_filename > '~' ||
            *untrusted_filename == '"')
            *untrusted_filename = '_';
    }
}
```
```c
    /* sanitize the remote filename */
    sanitize_remote_filename(last_filename);

    errno = hdr.error_code;
    if (hdr.error_code != 0) {
        switch (hdr.error_code) {
            case EEXIST:
                call_error_handler("A file named \"%s\" already exists in QubesIncoming dir", last_filename);
                break;
```

And the VM GUI error dialog sink (`qubes-core-agent-linux/qubes-rpc/gui-fatal.c:45-46`):
```c
            execlp("/usr/bin/zenity", "zenity", "--error", "--text", dialog_msg, NULL);
            execlp("/usr/bin/kdialog", "kdialog", "--sorry", dialog_msg, NULL);
```

Because `sanitize_remote_filename()` only replaces non-printable bytes (`< 0x20`, `> 0x7E`) and double quotes (`"`), it preserves `<`, `>`, `&`, and single quote `'`. Both Pango markup (parsed by default by `zenity --error/--warning --text` unless `--no-markup` is passed) and Qt rich text HTML (auto-detected by `kdialog --sorry` via `Qt::mightBeRichText()`, where `kdialog` has no `--no-markup` flag) accept single-quoted XML/HTML attributes. A malicious destination qube can inject formatted markup (for example styled text, spoofed warning content, or clickable `<a href='...'>` markup) into the error dialog displayed in dom0 or the sending VM, or supply malformed `<`/`&` characters that break Pango markup parsing and hide/garble the legitimate error text.

Remediation should harden both layers: restrict `sanitize_remote_filename()` in `pack.c` (at minimum replacing `<`, `>`, `&`, and `'` or using a conservative character allowlist for displayed remote filenames) and pass `--no-markup` to `zenity` in `gui-fatal.c` and `qfile-dom0-agent.c` (plus plain-text escaping before `kdialog --sorry`, which has no `--no-markup` switch).

### Preconditions and unverified assumptions
- **Preconditions under Qubes OS defaults:**
  - The user initiates a file copy or move from dom0 (`qvm-copy-to-vm`) or from a higher-trust qube via the GUI file manager (`qvm-copy-to-vm.gnome` / `.kde`, setting `PROGRESS_TYPE=gui`) to a compromised destination qube.
  - The destination qube replaces or intercepts its `qubes.Filecopy` receiver to emit a crafted `result_header` + `result_header_ext` + `last_filename`.
- **Unverified assumptions:**
  - `qubes-core-admin-linux` is not in `/srv/lanes/qubeswave/trees/r44`; its post-QSB-118 `zenity`/`kdialog` invocation in `qfile-dom0-agent.c` was inferred from `/srv/lanes/qubeswave/ref/tracker/patches/qubes-core-admin-linux.patch:153-166` and `02-opus-hostile-verdict-lanes-5-6.md:253` rather than read from a current `r44` checkout of `qubes-core-admin-linux`.
  - Whether clicking an injected `<a href='...'>` tag in the shipped Qubes OS `zenity` or `kdialog` dialog actually triggers URI activation (`gtk_show_uri` / `QDesktopServices::openUrl`) in dom0 or a VaultVM has not been live-tested in this source-only audit; UI restyling/spoofing and markup parse breakage are established from GTK `zenity` and Qt `kdialog` default behavior.

### Decisive verification observation
Invoke `qfile-agent` (with `PROGRESS_TYPE=gui`) or `qfile-dom0-agent` against a mock receiver on stdin/stdout that replies with `result_header.error_code = EEXIST` and a `last_filename` containing single-quoted Pango/Qt markup tags (such as a bold or colored span and an anchor tag using single quotes). Inspect both the argv passed to `zenity`/`kdialog` and the rendered dialog window:
- **Vulnerable behavior:** `<`, `>`, `&`, and `'` survive `sanitize_remote_filename()` into `dialog_msg`; `zenity` is launched without `--no-markup` and renders styled/spoofed markup (and potentially a clickable link) or emits a Pango parse warning; `kdialog --sorry` renders the string as HTML rich text.
- **Fixed behavior:** `sanitize_remote_filename()` neutralizes `<`, `>`, `&`, and `'`, `zenity` is invoked with `--no-markup`, and both dialogs display the raw error text literally with no markup interpretation.

### Duplicate check
- **`history.tsv`:**
  - `QSB-118` (`qubes-secpack/QSBs/qsb-118-2026.txt`) addressed dom0 shell command injection in `qfile-dom0-agent.c` (`system()`) via the same `pack.c:sanitize_remote_filename()` function, by switching `qfile-dom0-agent.c` to `execlp()`, leaving `sanitize_remote_filename()` unchanged.
  - `ADV:12-LOW` (`tracker/advisories/02-outside-threat-model-worth-fixing/12-LOW-backup-restore-gpt-and-salt-update-error-handling.md:68`), `tracker/patches/qubes-core-agent-linux.patch:1375-1405` (commit `09/13`), `tracker/patches/qubes-core-admin-linux.patch:145-166` (commit `2/2`), `02-opus-hostile-verdict-lanes-5-6.md:253` (`DOM0-04`), and `w2-5-dom0-c-binaries-result.json:142-143` **previously recorded** the `zenity` Pango markup injection in internal tracker work as a low-severity non-QSB finding.
- **Current upstream status:** Checked `tracker/docs/submissions.md` and `trees/r44`: neither the `gui-fatal.c` nor `qfile-dom0-agent.c` `--no-markup` patch has been submitted or merged upstream, and neither prior tracker patch fixed `pack.c:sanitize_remote_filename()` itself or the `kdialog --sorry` Qt HTML path. Thus this is **already known in the local tracker for `zenity`, unpatched upstream in `r44` and `r43`, and unaddressed in `pack.c` and for `kdialog`**.

### Comparison with r43
- **Present identically in `r43`:** Checked `/srv/lanes/qubeswave/trees/r43/qubes-linux-utils/qrexec-lib/pack.c:55-63,98-130` and `/srv/lanes/qubeswave/trees/r43/qubes-core-agent-linux/qubes-rpc/gui-fatal.c:45-46`. Both `sanitize_remote_filename()` and `produce_message()` are line-for-line identical in `r43` and `r44` (the only `pack.c` diff between `r43` and `r44` is the addition of `case FILECOPY_SKIPPED:`).

### Cross-repo variant check
Ran:
- `qubesidx.py similar r44:qubes-linux-utils/qrexec-lib/pack.c:sanitize_remote_filename -k 15`
- `qubesidx.py query --tree r44 "sanitize untrusted remote filename or text before zenity kdialog GUI error dialog markup" -k 15`

Checked hits:
- `qubes-core-agent-linux/qubes-rpc/gui-fatal.c:16-52` (`produce_message`, query rank 14): **direct vulnerable sink** on the VM `qfile-agent` path (`zenity --error --text` without `--no-markup` and `kdialog --sorry`).
- `qubes-core-qrexec/daemon/qrexec-daemon.c:861-879` (`sanitize_name`, similar rank 2): clean; uses strict allowlist `[a-zA-Z0-9_.-]` plus explicit `extra_allowed_chars`.
- `qubes-core-qrexec/daemon/qrexec-daemon.c:212-233` (`incompatible_protocol_error_message`, query rank 6): invokes `kdialog`/`zenity` via `system()`, but interpolates only dom0-validated `domain_name` and integer version numbers (no untrusted guest string).
- `qubes-gui-daemon/gui-daemon/xside.c:154-228` (`ask_whether_verify_failed`, query rank 4): invokes `zenity --question --text` / `kdialog --warningyesno` with dom0-validated `g->vmname` only (no untrusted guest string).
- `qubes-gui-daemon/gui-daemon/xside.c:3450-3467` (`sanitize_string_from_vm`, similar rank 3 / query rank 9): allows printable ASCII + valid UTF-8 for X11 WM_NAME/WM_CLASS properties (separate Pango escaping in `qui-*` already tracked under `ADV:43-LOW` and `QubesOS/qubes-desktop-linux-manager#366`).
- `qubes-app-linux-split-gpg/src/gpg-common.c:230-248` (`sanitize_string_from_vm`, similar rank 4 / query rank 5): validates printable UTF-8 for `gpg` argv, not GUI markup dialogs.
- `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:691-708` (`GpgServer.sanitize_key_desc`, query rank 7): sanitizes Assuan key descriptions for pinentry/notification (prior findings tracked in `ADV:14-LOW`).

### Confidence
- **Confidence: `medium`** (high certainty that `<`, `>`, `&`, and `'` pass verbatim from an untrusted target qube through `pack.c:sanitize_remote_filename()` into unescaped `zenity --text` and `kdialog --sorry` dialogs in `r44` and `r43`; rated `medium` because security impact is limited to error-dialog UI spoofing/markup injection unless clickable-link activation in dom0/VaultVM is separately demonstrated, matching the prior tracker assessment `DOM0-04` as a low-severity non-QSB defect).
