# Security Audit Findings — Q43-D-0032

## LEAD Q43-D-0032-01 | qubes-linux-utils/qrexec-lib/pack.c:55 | Incomplete remote-filename sanitization allows Pango/Qt markup, newline-entity, hyperlink, and Pango-abort injection into dom0 and source-VM file-copy error dialogs

### Trust Boundary & Exact Call Chain

- **Trust boundaries:**
  1. `guest -> dom0`: Compromised destination qube attacking `dom0` when a user copies files from `dom0` to that qube (`qvm-copy-to-vm` -> `qfile-dom0-agent`).
  2. `cross-qube RPC` / `peer qube -> VaultVM` (or trusted AppVM): Compromised destination qube attacking a higher-trust source qube (e.g., VaultVM or WorkVM) when a user copies files via GUI file manager (`qvm-copy-to-vm.gnome` / `qvm-copy-to-vm.kde`, which sets `PROGRESS_TYPE=gui`) or `qvm-copy`.
- **Call chain (`file:line`):**
  - Source VM (`trees/r43`):
    - `qubes-core-agent-linux/qubes-rpc/qfile-agent.c:79-80` (`main` calls `qfile_pack_init()` and `register_error_handler(qfile_gui_fatal)`)
    - `qubes-core-agent-linux/qubes-rpc/qfile-agent.c:63,115,120` (`notify_progress`, `do_fs_walk`, `notify_end_and_wait_for_result` -> `wait_for_result`)
    - `qubes-linux-utils/qrexec-lib/pack.c:65-99` (`wait_for_result` reads untrusted `hdr`, `hdr_ext`, and `last_filename` from `fd 0`, then calls `sanitize_remote_filename(last_filename)`)
    - `qubes-linux-utils/qrexec-lib/pack.c:55-63` (`sanitize_remote_filename` strips only `< ' '`, `> '~'`, and `'"'`, leaving `<`, `>`, `&`, `'`, `#`, `;`, `=`, `/` intact)
    - `qubes-linux-utils/qrexec-lib/pack.c:102-130` (`wait_for_result` passes `last_filename` via `%s` to `call_error_handler` at lines `105`, `108`, `111`, `118`, `128`)
    - `qubes-linux-utils/qrexec-lib/pack.c:22-33` (`call_error_handler` invokes `error_handler(fmt, args)`)
    - `qubes-core-agent-linux/qubes-rpc/gui-fatal.c:63-67` (`qfile_gui_fatal` -> `produce_message`)
    - `qubes-core-agent-linux/qubes-rpc/gui-fatal.c:16-48` (`produce_message` formats `dialog_msg` into a 1024-byte `buf` and runs `execlp("/usr/bin/zenity", "zenity", "--error", "--text", dialog_msg, NULL)` without `--no-markup`, or falls back to `execlp("/usr/bin/kdialog", "kdialog", "--sorry", dialog_msg, NULL)`).
  - `dom0` (`qfile-dom0-agent`):
    - Same `pack.c` path (`wait_for_result` -> `sanitize_remote_filename` -> `call_error_handler`) invoking `display_error()` in `qubes-core-admin-linux/file-copy-vm/qfile-dom0-agent.c` (post-`QSB-118`, `execlp("zenity", "zenity", "--title", "File copy/move error", "--warning", "--text", msg, NULL)` without `--no-markup` or `kdialog --sorry`; note `qubes-core-admin-linux` is outside `trees/r43` and referenced via `/srv/lanes/qubeswave/ref/tracker/`).

### Attacker Control, Vulnerable Code, and Impact

The untrusted destination qube owns the remote end of the `qubes.Filecopy` qrexec stream and controls every byte written back to the sender's `stdin` (`fd 0`): `struct result_header` (`error_code`, `crc32`), `struct result_header_ext` (`last_namelen`), and up to `MAX_PATH_LENGTH` (`16384`) bytes of `last_filename`.

Vulnerable code in `qubes-linux-utils/qrexec-lib/pack.c:55-63` and `pack.c:98-109`:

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

Sink in `qubes-core-agent-linux/qubes-rpc/gui-fatal.c:44-47`:

```c
            fix_display();
            execlp("/usr/bin/zenity", "zenity", "--error", "--text", dialog_msg, NULL);
            execlp("/usr/bin/kdialog", "kdialog", "--sorry", dialog_msg, NULL);
            exit(1);
```

Because `sanitize_remote_filename()` uses a minimal denylist that strips only control bytes (`< 0x20`), non-ASCII (`> 0x7e`), and double quotes (`"`), it leaves XML/Pango/HTML markup metacharacters (`<`, `>`, `&`, `'`, `#`, `;`, `=`) untouched. When passed to `zenity` without `--no-markup` (or `kdialog --sorry`, which auto-detects Qt rich text):

1. **UI spoofing and newline-filter bypass in `dom0` / VaultVM dialogs:** Pango/GLib `GMarkup` accepts single-quoted attribute values (`'...'`), so the destination qube can inject styled spans (e.g., red/enlarged fake warnings), XML character entities (`&#10;` / `&#x0a;`) that render real newlines despite `< ' '` filtering, or malformed tags (`<`) that cause Pango parsing to fail and blank out the error text. On KDE setups, `kdialog --sorry` similarly interprets Qt rich-text HTML tags.
2. **Clickable hyperlink injection (`<a href='...'>`):** Pango markup in GTK `zenity` (and Qt rich text in `kdialog`) renders single-quoted anchor tags as clickable links directly inside the `dom0` or source-VM error dialog.
3. **`dom0` Pango 1.56.3 stack-buffer-overflow abort (`CVE-2026-147323`):** On Qubes OS 4.3.2 `dom0` (Fedora 41 `pango-1.56.3-1.fc41`, EOL), a single-quoted `<span font_features='...' letter_spacing='1'>` payload in `last_filename` aborts `zenity` with `SIGABRT` (`__stack_chk_fail`).

Secondary note: `single_file_processor` (`pack.c:168,174,191`) and `do_fs_walk` (`pack.c:213,221`) also pass unsanitized local filenames to `call_error_handler`; if a user copies a directory previously received into `~/QubesIncoming/<untrusted>/` containing a mode-`0000` file with markup characters in its name via GUI `qvm-copy`, `open()` fails with `EACCES` and passes the raw filename into `gui-fatal.c:45-46`.

### Preconditions & Unverified Assumptions

- **Preconditions under Qubes OS defaults:**
  - User initiates a file copy from `dom0` (`qvm-copy-to-vm` -> `qfile-dom0-agent`) or from a trusted source qube via GUI file manager (`qvm-copy-to-vm.gnome` / `qvm-copy-to-vm.kde`, which sets `PROGRESS_TYPE=gui`, the default GUI flow) to a compromised destination qube.
  - No non-default policy or configuration change is required.
- **Unverified assumptions:**
  - `qubes-core-admin-linux/file-copy-vm/qfile-dom0-agent.c` is not present inside `/srv/lanes/qubeswave/trees/r43`; its post-`QSB-118` `execlp("zenity", ..., "--warning", "--text", msg, NULL)` invocation without `--no-markup` is inferred from `/srv/lanes/qubeswave/ref/tracker/patches/verified/post-saturation/pass2-unified/qubes-core-admin-linux-r43.patch` and `audit/tcb/historical-qsb-gap-components.md` and should be confirmed against the current `qubes-core-admin-linux` release4.3/main tree.
  - Whether clicking `<a href='file:///...'>` in `zenity` 4.0.5 on `dom0` invokes a default URI handler in `dom0` (versus failing cleanly with no handler) was not tested dynamically in this static review.

### Decisive Verification Observation

Invoke `qfile-dom0-agent` (in `dom0`) or `PROGRESS_TYPE=gui qfile-agent` (in a source VM) against a peer that responds on stdout with a `result_header` (`error_code = EEXIST`) and `result_header_ext` whose `last_filename` contains single-quoted Pango markup and a newline entity (`&#10;`) or `<span foreground='red'>...</span>`:

- **Before fix:** `zenity` renders formatted colored/multi-line text (or aborts with exit code 134 / `SIGABRT` on `pango-1.56.3` when given ~30 `font_features` plus `letter_spacing`), or `kdialog` renders Qt rich text, instead of displaying the literal characters `<`, `>`, `&`, `'`.
- **After fix:** With `<`, `>`, `&`, `'` sanitized/escaped in `sanitize_remote_filename()` (and `--no-markup` passed to `zenity` in `qfile-dom0-agent.c` and `gui-fatal.c`, plus HTML escaping or plain-text mode for `kdialog`), the dialog displays the sanitized/literal text with no markup formatting, no injected newlines or links, and no Pango abort.

### Duplicate Check (`history.tsv` and `ref/tracker/`)

- **Upstream `QubesOS/*` / `qubes-secpack`:** **Not fixed and not yet submitted upstream.**
  - `QSB-118` (`ref/qubes-secpack/QSBs/qsb-118-2026.txt`) addressed only the `system()` shell command injection in `qubes-core-admin-linux/file-copy-vm/qfile-dom0-agent.c` (`qubes-core-dom0-linux` 4.3.22), leaving `pack.c:sanitize_remote_filename()` and `zenity`/`kdialog` markup parsing unchanged.
  - In `history.tsv` and `ref/tracker/docs/submissions.md`, only the `qui-devices` sibling issue (`QubesOS/qubes-issues#11384`, `QubesOS/qubes-desktop-linux-manager#366`) was submitted upstream; no upstream issue or PR exists for `pack.c`, `qfile-dom0-agent.c`, or `gui-fatal.c`.
- **Internal tracker (`ref/tracker/`):** **Previously recorded internally (unsubmitted).**
  - Documented as **Finding 03** in `ref/tracker/audit/tcb/historical-qsb-gap-components.md`, Chain C in `ref/tracker/verification/adversarial-review/04-cross-software-interactions.md`, and confirmed live against `dom0` `zenity-4.0.5` / `pango-1.56.3` in `ref/tracker/proofs/QubesOS__dom0__pango-markup-stack-overflow/README.md`, with an unsubmitted local `--no-markup` patch in `ref/tracker/patches/verified/post-saturation/pass2-unified/qubes-core-admin-linux-r43.patch`.

### Comparison with `r44`

- **Same vulnerable code in `r44`:** **Yes.**
  - `trees/r44/qubes-linux-utils/qrexec-lib/pack.c:55-63` (`sanitize_remote_filename`) and `wait_for_result` (`pack.c:65-138`, differing only by an added `FILECOPY_SKIPPED` case at lines 107-109) are identical to `r43`.
  - `trees/r44/qubes-core-agent-linux/qubes-rpc/gui-fatal.c:16-51` is byte-for-byte identical to `r43` and still invokes `zenity` without `--no-markup` and `kdialog --sorry` without escaping.

### Cross-Repo Variant Check (`qubesidx.py`)

Commands run:
- `qubesidx.py similar -k 15 r43:qubes-linux-utils/qrexec-lib/pack.c:sanitize_remote_filename`
- `qubesidx.py query --tree r43 -k 15 "sanitize untrusted remote filename string displayed in zenity kdialog Pango HTML markup dialog"`

Checked hits in `trees/r43`:
1. `qubes-core-agent-linux/qubes-rpc/gui-fatal.c:16-52` (`produce_message`) — **affected sink**: direct consumer of `pack.c:wait_for_result()` in source VMs (`qfile-agent.c:80`), invokes `zenity --error --text` without `--no-markup` and `kdialog --sorry` without escaping.
2. `qubes-core-admin/qubes/ext/block.py:294-306` (`BlockDevice._sanitize`) — **sibling variant**: allowlist includes `string.punctuation` (containing `<`, `>`, `&`, `'`), feeding `qui-devices` (already tracked by `QubesOS/qubes-issues#11384` / `qubes-desktop-linux-manager#366`).
3. `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:324-360` (`USBDevice._sanitize`) — **sibling variant**: feeds `qui-devices` (covered by `#11384` / `#366`).
4. `qubes-core-qrexec/daemon/qrexec-daemon.c:861-879` (`sanitize_name`) — **clean**: strict allowlist `[a-zA-Z0-9_.-]` plus explicit `extra_allowed_chars`.
5. `qubes-core-qrexec/daemon/qrexec-daemon.c:212-233` (`incompatible_protocol_error_message`) — **clean for untrusted markup**: invokes `kdialog`/`zenity` via `system()` with `domain_name` (validated qube name `[a-zA-Z0-9_-]`) and integer version numbers only.
6. `qubes-gui-daemon/gui-daemon/xside.c:154-228` (`ask_whether_verify_failed`) — **clean for untrusted markup**: passes only trusted `g->vmname` to `zenity`/`kdialog`.
7. `qubes-gui-daemon/gui-daemon/xside.c:3196-3213` (`sanitize_string_from_vm`) — **not a dialog markup sink**: sanitizes VM strings for X11 window properties (`WM_NAME` / `_NET_WM_NAME`), not Pango/Qt markup dialogs.

### Confidence

- **Confidence:** `high`
- **Why:** Both the incomplete sanitizer (`pack.c:55-63`) and the VM dialog sink (`gui-fatal.c:45-46`) are directly verified in `trees/r43` and `trees/r44`, the exact same `dom0` `zenity` crash and markup rendering behavior was already reproduced on bare-metal Qubes OS 4.3.2 (`zenity-4.0.5`, `pango-1.56.3`) in `ref/tracker/proofs/QubesOS__dom0__pango-markup-stack-overflow/README.md`, and the defect remains unpatched in both upstream trees.
