# Security Findings — Chunk Q44-G-0064

## LEAD Q44-G-0064-01 | qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:273 | Image.get_from_vm leaks live dom0 qrexec-client processes and Xen vchan grant pages on malformed stream exceptions and deadlocks on unread stderr

- **Trust boundary & call chain:** `guest -> dom0` (any compromised AppVM, DispVM, TemplateVM, or StandaloneVM -> `dom0`).
  1. Default qrexec policy (`qubes-core-admin/qubes-rpc-policy/90-default.policy:64`): `qubes.SyncAppMenus * @anyvm dom0 allow`.
  2. Untrusted VM invokes `qubes.SyncAppMenus`, triggering `qubes-desktop-linux-common/qubesappmenus/qubes.SyncAppMenus:5` -> `/usr/bin/qvm-sync-appmenus` (`qubes-desktop-linux-common/qubesappmenus/receive.py:392-425`).
  3. `receive.py:124-137` (`get_appmenus`) reads up to `appmenus_line_count = 100000` lines from stdin (`receive.py:55`), creating up to 99,999 distinct `appmenus` entries (one line `a<N>.desktop:Icon=x` suffices because icon retrieval runs before `create_template()` checks `required_fields = ["Name"]`).
  4. `receive.py:324-354` (`process_appmenus_templates`) iterates `for appmenu_name in appmenus.keys():` and calls `qubesimgconverter.Image.get_xdg_icon_from_vm(vm, appmenus[appmenu_name]['Icon'])` (`receive.py:339-340`) inside `try: ... except Exception as e: vm.log.warning(...)` (`receive.py:338-348`).
  5. `qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:290-297` (`Image.get_xdg_icon_from_vm`) calls `Image.get_from_vm(vm, icon, max_width=ICON_MAXSIZE, max_height=ICON_MAXSIZE)`.
  6. `qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:273-288` (`Image.get_from_vm`) calls `vm.run_service('qubes.GetImageRGBA')` (`qubesadmin/app.py:1084-1097`), which spawns dom0 `qrexec-client -d <vm> DEFAULT:QUBESRPC qubes.GetImageRGBA+ dom0` with `stdin=subprocess.PIPE`, `stdout=subprocess.PIPE`, `stderr=subprocess.PIPE`.

- **Attacker-controlled inputs, vulnerable code, and mechanism:**
  The compromised guest controls its own `qubes.SyncAppMenus` stdin lines (up to 100,000 lines per call), its own `/etc/qubes-rpc/qubes.GetImageRGBA` service stdout/stderr/exit behavior, and its guest-side qrexec/vchan connections.

  Vulnerable code (`qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:273-288`):
  ```python
    @classmethod
    def get_from_vm(cls, vm, src, **kwargs):
        'Get image from VM by QUBESRPC (qubes.GetImageRGBA).'

        p = vm.run_service('qubes.GetImageRGBA')
        p.stdin.write('{0}\n'.format(src).encode())
        p.stdin.close()

        try:
            img = cls.get_from_stream(p.stdout, **kwargs)
        finally:
            p.stdout.close()
        if p.wait():
            raise Exception('Something went wrong with receiver')

        return img
  ```

  Three lifecycle defects combine into a persistent cross-boundary dom0 resource leak and deadlock:
  1. **Leaked live `qrexec-client` processes and Xen vchan grant tables on `get_from_stream` exception:** When the guest's `qubes.GetImageRGBA` writes an invalid header line (for example, `X\n`) and stays open without exiting (never sending `MSG_DATA_EXIT_CODE` and keeping its data vchan open), `Image.get_from_stream(p.stdout)` immediately raises `ValueError('Image format violation')` (`__init__.py:199`). The `finally:` block only closes `p.stdout` (`__init__.py:284`). It never calls `p.terminate()` / `p.kill()`, skips `p.wait()` (`__init__.py:285`), and never closes `p.stderr`. Inside dom0 `qrexec-client` (`qubes-core-qrexec/libqrexec/process_io.c:221-235`), even when `stdin_fd == -1 && stdout_fd == -1 && stderr_fd == -1`, the event loop does not exit while `remote_status == -1` and `libvchan_is_open(vchan)` remains true. Python's `Popen.__del__` only polls and never terminates running children. `receive.py:347` catches `Exception` and immediately loops to spawn the next `qrexec-client`. Each leaked dom0 `qrexec-client` holds a live process, an `xc_interface` and `xs_handle`, and a Xen vchan server (`qubes-core-qrexec/daemon/qrexec-client.c:398-399`: `libvchan_server_init(data_domain, data_port, 65536, 65536)` -> 16 read ring pages + 16 write ring pages + 1 ring-header page = 33 Xen grant table pages plus 1 event channel). Because leaked child processes are reparented to PID 1 when `qvm-sync-appmenus` exits, they persist in dom0 until the guest exits them or is killed. With unmodified guest `qrexec-agent`, a single compromised VM leaks up to ~255 simultaneous dom0 `qrexec-client` processes (~8,415 Xen grant pages) up to its per-VM `qrexec-daemon` `MAX_CLIENTS = MAX_FDS = 256` port limit (`qrexec-daemon.c:96`, `qrexec.h:34`). Moreover, because `qrexec-client` never monitors its `qrexec-daemon` Unix socket after `negotiate_connection_params()` (`qrexec-client.c:371-419`), a compromised guest that sends `MSG_CONNECTION_TERMINATED` on its control vchan (`qrexec-daemon.c:1335` -> `release_vchan_port`) while keeping its guest-side data vchan mapped frees the `used_vchan_ports` slot while the old `qrexec-client` stays alive with its 33 Xen grant pages, potentially bypassing the 256-port per-VM limit up to 99,999 entries per call and exhausting dom0's global Xen grant table, event channels, PIDs, and RAM for all qubes.
  2. **Unprotected `p.stdin.write()` (`__init__.py:278`):** `p.stdin.write(...)` runs outside `try/finally`; if the guest exits before stdin is written (`BrokenPipeError`), `p.stdin`, `p.stdout`, and `p.stderr` are left open until GC and `p.wait()` is never called.
  3. **Unread `p.stderr` pipe deadlock and missing timeout (`__init__.py:277-286`):** `vm.run_service()` defaults to `stderr=subprocess.PIPE` (`qubesadmin/app.py:1086`), which `get_from_vm()` neither redirects to `DEVNULL` nor drains/closes. `qubes-core-qrexec/libqrexec/remote.c:109-120` writes `MSG_DATA_STDERR` to fd 2 using blocking `write_all(2, buf, hdr.len)`. If the guest emits more than the 64 KiB pipe buffer on stderr before exiting, `qrexec-client` blocks forever on fd 2 and deadlocks `p.wait()` at `__init__.py:285`. Separately, neither `get_from_stream()` nor `p.wait()` enforces a timeout.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions for the baseline leak (~255 leaked live dom0 `qrexec-client` processes / ~8,415 Xen grant pages per compromised VM) and stderr deadlock: **none beyond compromising any single AppVM/TemplateVM/StandaloneVM** under default Qubes OS policy (`qubes.SyncAppMenus * @anyvm dom0 allow` in `90-default.policy:64`).
  - Unverified assumption for bypassing the per-VM 256-port limit via spoofed `MSG_CONNECTION_TERMINATED`: assumes Xen's `libxenvchan_server_init` overwrites the existing XenStore directory `data/vchan/<domid>/<port>` cleanly when `qrexec-daemon` reallocates a released port while an older `qrexec-client` still holds its grant refs open. Even if port reuse fails, multiple compromised VMs or ~255 leaked vchans per VM combined with normal system grant usage (dom0's default `gnttab_max_frames` is finite across all domains) create a persistent cross-boundary dom0 resource leak.

- **Decisive observation for verification:**
  From a throwaway test qube whose `qubes.GetImageRGBA` prints a single invalid header line (`X\n`) and sleeps without exiting, invoke `qubes.SyncAppMenus` with 20 distinct `test<N>.desktop:Icon=x` entries. Observe in dom0: (1) `qvm-sync-appmenus` finishes and exits while all 20 spawned `qrexec-client` child processes remain alive (reparented to PID 1) holding open vchan grant pages and event channels; (2) after fixing `get_from_vm()` to pass `stderr=subprocess.DEVNULL` (or drain/close stderr) and to terminate/kill and wait on `p` in `finally:` (plus a bounded timeout), zero `qrexec-client` processes remain alive after `get_from_vm()` returns or raises; (3) separately, verify that a guest writing >64 KiB to stderr before returning a valid 1x1 icon deadlocks `get_from_vm()` pre-fix and succeeds cleanly post-fix.

- **Duplicate check:**
  - **NEW** in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
  - Prior tracker notes `DOM0-BOM-07` (`ref/tracker/audit/tcb/dom0-bom-remaining-tcb.md:207`) and `AUDIT:entry-points-2026-12-17` (`ref/tracker/docs/audits/entry-points-2026-12-17.md:196-212`) only documented dom0 disk exhaustion from saved `2048x2048` PNG files in `qubesappmenus/receive.py`; neither identified the `Image.get_from_vm` live `qrexec-client` + Xen vchan grant leak on `get_from_stream` exceptions, the unprotected `p.stdin.write()` path, or the unread `p.stderr` `write_all(2, ...)` deadlock. No QSB or upstream PR covers this defect.

- **Comparison with `r43`:**
  **Same vulnerable code in `r43`** (`r43-delta.tsv:116` and `diff -u` confirm `qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py` is identical between `r43` and `r44`).

- **Cross-repo variant check (`qubesidx.py`):**
  - Ran `qubesidx.py similar r44:qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:Image.get_from_vm` and `qubesidx.py query 'run_service subprocess pipe stdout wait exception leak'`.
  - Checked hits:
    - `qubes-core-admin/qubes/vm/qubesvm.py:2327` (`QubesVM.run_service_for_stdio`) & `qubes-core-admin/qubes/vm/adminvm.py:391` (`AdminVM.run_service_for_stdio`): safe — both use `await p.communicate(input=input)`, draining stdout/stderr concurrently and waiting for exit.
    - `qubes-core-admin/qubes/backup.py:790` (`Backup._monitor_process`): safe — explicitly calls `proc.terminate()` inside `except:` before re-raising.
    - `qubes-core-admin/qubes/utils.py:335` (`run_program`): safe — uses `await p.communicate(input=input)`.
    - `qubes-app-linux-input-proxy/qubes-rpc/qubes-input-trigger:137` (`handle_service`): safe — uses `subprocess.call` on fixed local `systemctl` commands.
    - `qubes-core-agent-linux/qubes-rpc/qrun-in-vm:20-45`: safe — calls `stdin_sender.terminate(); stdin_sender.wait()`.
    - **Sibling variant found outside this chunk:** `qubes-desktop-linux-common/qubesappmenus/receive.py:139-158` (`get_appmenus` when `vm is not None`, e.g., `qvm-sync-appmenus --force-rpc` or `template-postinstall`) calls `p = vm.run_service('qubes.GetAppmenus')`, reads up to 100,000 lines from `p.stdout`, then calls `p.wait()` *before* `p.stdout.close()` and never drains/closes `p.stderr`, so a VM writing >100,000 lines or >64 KiB of stderr deadlocks `p.wait()`.

- **Confidence:** `high` — every step from the default `@anyvm -> dom0 allow` policy (`90-default.policy:64`) through `receive.py:338-348`, `Image.get_from_vm` (`__init__.py:277-286`), `qubesadmin/app.py:1084-1097`, `qrexec-client.c:398-399`, `process_io.c:221-235`, and `remote.c:109-120` is directly verified in the `r44` source tree.

---

## LEAD Q44-G-0064-02 | qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:304 | Image.get_through_dvm unconditionally splits filenames on ':' causing CLI file-path confusion and DispVM protocol newline injection

- **Trust boundary & call chain:** `peer qube -> victim AppVM` (untrusted peer qube delivering crafted file/directory names via `qubes.Filecopy` -> victim AppVM converting them with `qvm-convert-img`).
  1. Untrusted peer qube transfers a file or directory tree containing `:` (allowed by `qubes-linux-utils/qrexec-lib/unicode.c:216` and `unicode-allowlist-table.c:1`, which permit all printable ASCII `0x20-0x7E` except `/`), such as `x:/home/user/secret.png` (as nested directory `x:/home/user/secret.png`) or `Screenshot_2026-12-23_14:30:00.png`, into `~/QubesIncoming/<untrusted>/`.
  2. Victim runs `qvm-convert-img <src> <dst>` (`qubes-app-linux-img-converter/qvm-convert-img:15-16`), which executes `/usr/lib/qubes/qrexec-client-vm '@dispvm' qubes.GetImageRGBA /usr/lib/qubes/qimg-convert-client "$@"` (allowed by `90-default.policy:41`: `qubes.GetImageRGBA * @anyvm @dispvm allow`).
  3. `qimg-convert-client` calls `qubesimgconverter.Image.get_through_dvm(args.src)` (`qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:299-320`).

- **Attacker-controlled inputs, vulnerable code, and mechanism:**
  The peer qube controls the filename and subdirectory names unpacked into `~/QubesIncoming/<untrusted>/`.

  Vulnerable code (`qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:304-313`):
  ```python
        if ':' in filename:
            filetype, filename = filename.split(':', 1)
            sys.stdout.buffer.write('{0}:-\n'.format(filetype).encode())
        else:
            sys.stdout.buffer.write(b'-\n')

        try:
            with open(filename, 'rb') as f:
                sys.stdout.buffer.write(f.read())
  ```

  Because `':' in filename` is checked unconditionally without first verifying `not os.path.exists(filename)` and without validating `filetype`:
  1. **Local file-path confusion:** Passing a literal existing path containing `:` (e.g., `~/QubesIncoming/untrusted/x:/home/user/secret.png` or `Screenshot_2026-12-23_14:30:00.png`) splits on the first `:` anywhere in the path, sends `~/QubesIncoming/untrusted/x:-\n` as the format header to the DispVM, and executes `open('/home/user/secret.png', 'rb')` locally — reading an unintended local file instead of the user's selected file (or failing with `ENOENT` on normal colon-containing filenames).
  2. **DispVM protocol newline injection:** If the prefix before `:` contains `\n`, `'{0}:-\n'.format(filetype)` injects extra lines into `qubes.GetImageRGBA`'s `read -r filename` protocol (`qubes-core-agent-linux/qubes-rpc/qubes.GetImageRGBA:3`), causing the DispVM to read an unexpected path rather than stdin (`-`).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Triggerable via manual CLI `qvm-convert-img SRC DST` on a path containing `:`.
  - Default GUI wrappers (`qvm-convert-img.gnome` / `qvm-convert-img-gnome`) append `-untrusted` to `SRC` (`"${1}-untrusted"`), so redirecting to `/home/user/secret.png` fails closed with `ENOENT` unless `/home/user/secret.png-untrusted` happens to exist.
  - Under Qubes OS defaults, `qvm-convert-img` sends the file to a fresh, uncompromised `@dispvm` and writes the converted RGBA pixels back into the same victim AppVM, so no cross-qube confidentiality break occurs unless policy or user configuration routes `qubes.GetImageRGBA` to a shared/untrusted target VM.

- **Decisive observation for verification:**
  Invoke `Image.get_through_dvm()` in a child process on (a) an existing file whose path contains `:` (such as `Screenshot_14:30:00.png` or `x:/path/to/other.png`) and (b) a synthetic `bad\ntype:/path/to/file` input. Pre-fix: (a) opens the post-colon path instead of the existing colon-named file (or fails with `FileNotFoundError`) and sends the pre-colon path prefix before `:-\n`; (b) writes the embedded newline into stdout. Post-fix (checking `not os.path.exists(filename)` before splitting and restricting `filetype` with `re.fullmatch(r'[A-Za-z0-9+-]+', filetype)`): (a) writes `b'-\n'` and reads the literal file; (b) raises `ValueError` without writing to stdout.

- **Duplicate check:**
  - **Already reported in tracker (`ADV:33` / `H06-NQ-03`), NOT yet submitted upstream and still unfixed in `r44`/`r43`.**
  - Tracked in `ref/tracker/advisories/02-outside-threat-model-worth-fixing/33-MEDIUM-OPTIN-split-ssh-opcode-filter-pdf-img-converters-and-video-companion.md` and `ref/tracker/verification/adversarial-review/third-pass/h06-proxies-input-usb-result.json` (`H06-NQ-03`), with verified patches in `ref/tracker/patches/verified/frontiers/qubes-linux-utils-imgconverter-main.patch` (not listed in `submissions.md`; `ADV:33` explicitly notes "Image converter: Not sent: no submission is recorded").

- **Comparison with `r43`:**
  **Same vulnerable code in `r43`** (`r43-delta.tsv:116` and `diff -u` confirm `__init__.py` is identical in `r43` and `r44`).

- **Cross-repo variant check (`qubesidx.py`):**
  - Ran `qubesidx.py similar r44:qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:Image.get_through_dvm` and `qubesidx.py query 'gm convert subprocess filename option colon'`.
  - Checked hits:
    - `qubes-core-agent-linux/qubes-rpc/qubes.GetImageRGBA:2-57`: splits on `:` (`${filename%%:*}`, `${filename##*:}`) inside the untrusted DispVM; receives `filetype:-` from `get_through_dvm`.
    - `qubes-core-agent-linux/qubes-rpc/qvm-open-in-vm:26-115`, `qubes-core-agent-linux/qubes-rpc/vm-file-editor.c:83-130`: handle file paths without `format:path` colon splitting.
    - `qubes-core-agent-linux/qubes-rpc/nautilus/qvm_dvm_nautilus.py:65-94` and `caja/qvm_dvm_caja.py:37-57`: pass paths directly via `subprocess` argv without colon splitting.

- **Confidence:** `low` — the bug in `__init__.py:304-312` is verified and unfixed upstream, but under Qubes OS defaults it does not cross a security boundary to leak data to an attacker (fresh `@dispvm` only, GUI wrappers fail closed), matching its prior Non-QSB classification.

---

## LEAD Q44-G-0064-03 | qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:61 | Image.save passes untrusted AppVM destination filenames directly to GraphicsMagick, allowing peer-qube filenames to trigger output delegates and skipping wait() on BrokenPipeError

- **Trust boundary & call chain:** `peer qube -> victim AppVM` (untrusted peer qube supplying crafted filenames via `qubes.Filecopy` -> victim AppVM converting via `qvm-convert-img.gnome` / `qvm-convert-img`). Note: the `dom0` caller `qubesappmenus/receive.py:346` is **not** affected because `icondest` is always `<template_icons_dir>/<appmenu_name>.png` with `appmenu_name` restricted to `[a-zA-Z0-9._-]+`.
  1. Untrusted peer qube copies a valid PNG file named with a GraphicsMagick delegate extension (e.g., `photo.launch`, `photo.show`, `photo.win`, `photo.ilbm`, `photo.pdf`) into `~/QubesIncoming/<untrusted>/` via `qubes.Filecopy` (`unicode.c:216` permits `.` and all printable ASCII `0x20-0x7E` except `/`).
  2. File managers (Nautilus/Thunar) identify the file as `image/png` by magic bytes rather than extension and expose the "Convert to trusted image" action (`qubes-core-agent-linux/qubes-rpc/qvm-actions.sh:24` -> `/usr/lib/qubes/qvm-convert-img.gnome "$file"`), which moves `$1` to `$1-untrusted` and runs `qimg-convert-client "${1}-untrusted" "${1}"`. Alternatively, the user runs CLI `qvm-convert-img` passing a relative or prefixed `dst`.
  3. `qimg-convert-client` calls `img.save(args.dst)` (`qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:61-76`).

- **Attacker-controlled inputs, vulnerable code, and mechanism:**
  The peer qube controls the output filename `dst` passed to `Image.save(dst)` (and the converted pixel buffer `self._rgba`, which is raw RGBA).

  Vulnerable code (`qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:61-76`):
  ```python
    def save(self, dst):
        'Save image to disk. dst may specify format, like png:aqq.gif'

        p = subprocess.Popen(['gm',
            'convert',
            '-depth', '8',
            '-size', '{0[0]}x{0[1]}'.format(self._size),
            'rgba:-',
            '+set', 'date:create',
            '+set', 'date:modify',
            dst], stdin=subprocess.PIPE)
        p.stdin.write(self._rgba)
        p.stdin.close()

        if p.wait():
            raise Exception('Conversion failed')
  ```

  1. **Unintended GraphicsMagick output delegate execution:** `gm convert` selects its output encoder from `dst`'s format prefix or filename extension (`man gm`, `FILES AND FORMATS`). In GraphicsMagick's default `delegates.mgk`, output encoders include `encode="launch"` (`gimp "%i"`), `encode="win"` (`gm display -immutable "%i"`), `encode="show"` (`gm display -immutable -delay 0 -window_group %g -title "%l of %f" "%o" &`), `encode="ilbm"` (`ppmtoilbm -24if "%i" > "%o"`), and `encode="pdf"`/`ps`/`eps` (`gs`). Even when `dst` is an absolute path from Nautilus/Thunar (`/home/user/QubesIncoming/untrusted/photo.launch`), `Image.save()` invokes these external programs inside the victim AppVM instead of writing a plain raster image (and `dst = "-"` on CLI writes binary output to stdout, while `%d` triggers scene-number filename formatting).
  2. **Refutation of pipe-coder RCE and shell injection on GraphicsMagick 1.3.42:** Static inspection of `/lib/libGraphicsMagick-Q16.so.3` (1.3.42) confirms that `OpenBlob` does **not** link `popen` and does **not** execute `|command` output pipes (refuting the unverified parenthetical note in `ref/tracker/verification/adversarial-review/fourth-pass/w2-5-dom0-c-binaries-result.json:143`). Likewise, `InvokeDelegate` passes escape callback `0x7aa70` to `TranslateTextEx` before calling `SystemCommand` (`system()`), backslash-escaping `"`, `$`, `\`, and `` ` `` inside double quotes, preventing shell command injection through attacker-chosen filenames.
  3. **Unwaited subprocess on `BrokenPipeError` (`__init__.py:72-76`):** `p.stdin.write(self._rgba)` is outside `try/finally`, so if `gm convert` exits immediately on an invalid/unwritable `dst` before consuming `self._rgba`, `BrokenPipeError` skips `p.stdin.close()` and `p.wait()`.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Victim user must convert a peer-qube-supplied file whose name ends with a `delegates.mgk` output encoder suffix (`.launch`, `.show`, `.win`, `.ilbm`, `.pdf`, `.ps`, `.eps`), or pass an untrusted CLI `dst` with a delegate prefix (`launch:`, `show:`, `win:`) or `-`/`%d`.
  - Whether a specific external tool (`gimp`, `ppmtoilbm`, `gs`) executes depends on whether that package is installed in the victim AppVM's template (whereas `gm display` for `.win`/`.show` is part of `GraphicsMagick` itself, which is always installed whenever `qubesimgconverter` is used).
  - No arbitrary code execution is demonstrated because GraphicsMagick feeds the delegate a freshly encoded PNM/PS file generated from raw RGBA pixels and escapes shell metacharacters.

- **Decisive observation for verification:**
  Save a valid 2x2 `Image` via `Image.save('/tmp/.../photo.show')` or `Image.save('/tmp/.../photo.win')` (or `photo.launch` when GIMP is installed) and observe that `gm convert` invokes `InvokeDelegate` (`gm display` / `gimp`) rather than restricting output to safe raster image writers or failing closed; separately, invoke `Image.save()` on a path where `gm` fails early on a large RGBA buffer and observe `BrokenPipeError` leaving `p` unwaited.

- **Duplicate check:**
  - **Partially noted in tracker, unfixed in `r44`/`r43`, never submitted upstream.**
  - `ref/tracker/verification/adversarial-review/fourth-pass/w2-5-dom0-c-binaries-result.json:143` mentioned only an unverified `|` pipe coder claim for relative CLI `dst` (which we refuted on GM 1.3.42), and `ref/tracker/patches/verified/frontiers/qubes-linux-utils-imgconverter-main.patch:173` left `Image.save()` completely unchanged. Neither documented `delegates.mgk` output encoder invocation via absolute-path suffixes (`.show`/`.win`/`.launch`/`.ilbm`/`.pdf`) or the `BrokenPipeError` unwaited-child path.

- **Comparison with `r43`:**
  **Same vulnerable code in `r43`** (`r43-delta.tsv:116` and `diff -u` confirm `__init__.py` is identical in `r43` and `r44`).

- **Cross-repo variant check (`qubesidx.py`):**
  - Ran `qubesidx.py similar r44:qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:Image.save` and `qubesidx.py query 'subprocess Popen GraphicsMagick convert output filename format delegate'`.
  - Checked hits:
    - `Image.save_pil` (`__init__.py:78-82`) and `tint` (`__init__.py:339-344`): safe — use Pillow directly, no GraphicsMagick subprocess or delegates.
    - `Image.load_from_file` (`__init__.py:160-178`): invokes `gm identify` / `gm convert`, but only called in dom0 `receive.py:342` on dom0-generated absolute `.png` paths.
    - `qubes-core-agent-linux/qubes-rpc/qubes.GetImageRGBA:2-57`: invokes `gm identify` / `gm convert` inside the untrusted DispVM/guest itself, outputting strictly to `rgba:-`.
    - `qubes-gui-daemon/gui-daemon/png.c:133-138`: uses `libpng` directly on trusted dom0 icon files.

- **Confidence:** `low` — verified in `r44` and `libGraphicsMagick-Q16.so.3` (1.3.42), but impact is limited to unexpected local delegate execution (`gm display`, `gimp`, `gs`) on trusted re-encoded pixels and minor zombie/error-handling hygiene; pipe RCE and shell injection are refuted on current GraphicsMagick.
