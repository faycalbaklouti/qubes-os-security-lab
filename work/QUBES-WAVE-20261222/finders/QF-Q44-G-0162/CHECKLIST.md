# Bug-Class Sweep Checklist for Chunk Q44-G-0162

Chunk files reviewed in full (source order, 461 lines, 10 functions):
- `qubes-desktop-linux-common/qubesappmenus/qubes.RemoveAppMenusFor:1-15`
- `qubes-desktop-linux-common/qubesappmenus/qubes.SyncAppMenus:1-9`
- `qubes-desktop-linux-common/qubesappmenus/qubes.UpdateAppMenusFor:1-15`
- `qubes-desktop-linux-common/qubesappmenus/receive.py:1-422`

## a. C memory & integer safety
- **Checked:** All 4 files in this chunk are POSIX `/bin/sh` scripts and Python 3 (`receive.py`); there is no C code in the chunk. Checked interaction with C/native callees: `qubesimgconverter.Image.get_from_stream` (`qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:194-224`, called via `receive.py:338-340`), which bounds dimensions to `0 < width,height <= ICON_MAXSIZE (2048)` before `width * height * 4` (`<= 16 MiB`) and pipes raw RGBA to GraphicsMagick (`gm convert rgba:-`).
- **Found:** No C memory or integer safety defects inside this chunk.

## b. Shared memory & double-fetch
- **Checked:** All inputs arrive over qrexec pipes (`sys.stdin` or `vm.run_service` stdout) or argv (`$1`). No Xen grant rings, vchan shared pages, X11 SHM, or QubesDB/XenStore TOCTOU double-fetches exist in this chunk. Checked concurrent filesystem races in `receive.py:298-303` (`if not os.path.exists(...): os.makedirs(...)` without `exist_ok=True`) and `receive.py:341-346` (non-atomic `gm convert` overwrite vs concurrent `load_from_file` when two `qubes.SyncAppMenus` calls run simultaneously without a lock).
- **Found:** No shared-memory/double-fetch security bugs. Minor TOCTOU `FileExistsError` / concurrent-write race in `process_appmenus_templates` (`receive.py:298-303, 341-346`) noted under item (h).

## c. Path, filename & filesystem safety
- **Checked:**
  - `receive.py:161-175`: `name` captured by `line_rx` is restricted to `[a-zA-Z0-9._-]+`, rejecting `/`, `\0`, whitespace, `%`, and `;`, with explicit `assert '/' not in name` and `assert '\0' not in name`.
  - `receive.py:322-324, 334-335`: `appmenu_path = os.path.join(templates_dir, appmenu_name) + '.desktop'` and `icondest = os.path.join(template_icons_dir, appmenu_name + '.png')`. Because `.desktop` / `.png` is always appended and `/` is disallowed, `appmenu_name = '.'` or `'..'` yields `..desktop` / `...desktop` and `..png` / `...png` inside the VM's own directory (no parent directory escape). Checked `os.path.splitext('..desktop')` in `create_template` (`receive.py:237`), which yields `('..desktop', '')` (minor cosmetic icon filename mismatch for `.`/`..` names, no traversal).
  - `receive.py:70, 338-340`: `fields_regexp["Icon"]` (`\A[a-zA-Z0-9/_.-]*\Z`) allows `/` and `..`, but `values['Icon']` is never used as a dom0 filesystem path; it is only sent back to the calling VM's own `qubes.GetImageRGBA` (`qubesimgconverter/__init__.py:290-296`), while `create_template` (`:237-239`) derives the dom0 `Icon=` path solely from `path` basename.
  - `receive.py:292, 373`: `os.umask(0o002)` sets group-writable permissions on files under `~/.local/share/qubes-appmenus/<vm>/` (inside `/home/user`, mode `0700`, primary group `user:user` on dom0); not wrapped in `try/finally`, harmless on exit.
  - `receive.py:276-282, 322-357`: `appmenu_name` has no maximum length below `appmenus_line_size = 1024`; names >= 248 bytes cause uncaught `OSError(ENAMETOOLONG)` in `create_template` (`:276`), aborting that VM's sync before stale `.desktop` cleanup (self-DoS only).
  - `qubes.RemoveAppMenusFor:11,14`: passes `-- "$1"` to `qvm-appmenus --remove` which runs `shutil.rmtree(os.path.join(basedir, str(vm)))` (`qubesappmenus/__init__.py:846`) without rejecting `..`; however, default qrexec policy denies all untrusted callers and only `dom0` `qubesd` invokes it (`qubesappmenusext/__init__.py:100`) with a validated VM name.
- **Found:** No exploitable path traversal under Qubes OS defaults.

## d. Protocol framing & escaping
- **Checked:**
  - `receive.py:62-71`: `std_re` and `fields_regexp` all use `\A...\Z` (verified in Python that `\Z` never matches before trailing `\n`) and strictly ASCII character ranges, blocking `\n`, `\r`, `\0`, `\x1b`, `\`, `%`, `<`, `>`, quotes, and Unicode BiDi override controls. Blocking `\` also blocks GKeyFile escape sequences (`\n`, `\r`, `\t`, `\s`). Blocking `%` prevents injection of `%VMNAME%`, `%VMDIR%`, `%XDGICON%` (replaced in `qubesappmenus/__init__.py:165-168`) or XDG `Exec` field codes (`%f`, `%u`, etc.).
  - `receive.py:114-121`: `sanitise_categories` filters tokens strictly by exact membership in `CATEGORIES_WHITELIST` (`:73-111`, excluding reserved categories `Screensaver`, `TrayIcon`, `Applet`, `Shell`), and `create_template:253` always appends `X-Qubes-VM;`.
  - `receive.py:162, 185`: localized keys like `Name[en]` match `line_rx` group 2, but `if untrusted_key in fields_regexp:` rejects all localized keys so a VM cannot inject an unprefixed `Name[en]=` line.
  - `receive.py:242-250`: `Name`, `GenericName`, and `StartupWMClass` are unconditionally prefixed with `%VMNAME%: ` / `%VMNAME%:`.
  - `receive.py:131-138` vs `:142-151`: `sys.stdin` in text mode (`vm is None`, `qubes.SyncAppMenus`) reads 1,024 UTF-8 code points per call instead of bytes and does not reject non-ASCII or handle `UnicodeDecodeError`, enabling 4x UCS-4 RAM amplification (`PyUnicode_4BYTE_KIND`, ~394 MiB per 99,999 lines) when combined with ReDoS.
  - `receive.py:161-170`: `ignore_rx` (`\A.*([a-zA-Z0-9._-]+.desktop):(#.*|\s*)\Z`, which also has an unescaped `.` before `desktop`) and unanchored lazy `line_rx.search()` (`([a-zA-Z0-9._-]+?)(?:\.desktop)?:...`) both suffer O(N^2) quadratic backtracking on 1,024-char lines without `:`/`=`.
- **Found:** **LEAD Q44-G-0162-01** (`receive.py:131-138, 161-170`) — quadratic ReDoS + 4x UCS-4 RAM amplification in `get_appmenus`.

## e. Command & option injection (Shell/C/Python)
- **Checked:**
  - `qubes.RemoveAppMenusFor:8-14`, `qubes.UpdateAppMenusFor:8-14`, `qubes.SyncAppMenus:2-8`: all variables (`"$user"`, `"$1"`) are double-quoted; `--` terminates options for both `runuser` and `qvm-appmenus`; `qubes.SyncAppMenus` does not forward `$1` at all; `env DISPLAY=:0` precedes an absolute path `/usr/bin/qvm-*` with no `=`. `runuser -u` does not allocate a PTY and stdin is a qrexec pipe (no TIOCSTI).
  - `receive.py:259-265` (`legacy=True`): `Exec=qvm-run -q -a %VMNAME% -- {shlex.quote(values['Exec'])}` and `X-Qubes-DispvmExec=qvm-run -q -a --dispvm=%VMNAME% -- {shlex.quote(values['Exec'])}`. `fields_regexp["Exec"]` (`:69`) forbids `'`, `"`, `\`, `%`, `;`, `|`, `$`, `` ` ``, `\n`, `\r`; `--` precedes the quoted argument so even a desktop launcher that did not honor single quotes passes all tokens after `--` to `qvm-run` as remote command args inside `%VMNAME%`, never as `qvm-run` options (such as `--localcmd`) in dom0. Verified `qvm_run.py` parses `cmd` + `cmd_args` strictly as remote command after `--`.
  - `receive.py:267-274` (`legacy=False`): `name` matches `[a-zA-Z0-9._-]+` (no spaces, `;`, `%`, `+`, quotes, or newlines) and is placed after `-- %VMNAME% qubes.StartApp+`.
  - `receive.py:334-346`: `icondest` begins with `/home/.../apps.tempicons/` and `appmenu_name` cannot contain `:`, `[`, `]`, `%`, or leading `-`/`@`, preventing GraphicsMagick coder/option/subimage injection in `gm convert` / `gm identify`.
- **Found:** No command, option, or environment injection defects.

## f. Policy, authorization & state machine
- **Checked:**
  - `qubes-core-admin/qubes-rpc-policy/90-default.policy:64` and `qubesappmenus/qubes.SyncAppMenus.policy:6`: `qubes.SyncAppMenus * @anyvm dom0 allow` grants every untrusted qube (AppVM, DispVM, TemplateVM, StandaloneVM, `sys-net`, `sys-usb`) unprompted access to `receive.py` in dom0.
  - `qubes.UpdateAppMenusFor` and `qubes.RemoveAppMenusFor`: checked all `.policy` files in `r44` and `EXP-U7/policy-matrix/matrix-lab.json`; neither service has any allow rule for untrusted qubes (only dom0 `qubesd` invokes them via `qubesappmenusext/__init__.py:74,100`).
  - `receive.py:394-410`: when invoked via `qubes.SyncAppMenus`, `QREXEC_REMOTE_DOMAIN` is set by trusted `qrexec-daemon` and unconditionally selects `vm = args.app.domains[env_vmname]` (ignoring CLI args), and `templates_dirs(vm)[0]` / `template_icons_dirs(vm)[0]` always target `vm`'s own subdirectory, preventing cross-VM menu tampering.
  - `receive.py:320`: `appmenus.pop('qubes-start', None)` prevents overwriting the reserved `qubes-start.desktop` entry.
  - `receive.py:418-422`: `main()` does not skip auto-cleanup DispVMs (`vm.klass == 'DispVM' and vm.auto_cleanup`), even though `appmenus_create`/`appicons_create` return early for them; thus an auto-cleanup DispVM can still write unbounded icons into `apps.tempicons` while running and trigger `xdg-desktop-menu forceupdate` on every call.
  - `qubes-core-admin/qubes/ext/core_features.py`: confirmed an untrusted VM cannot set `appmenus-legacy` via `qubes.FeaturesRequest`.
- **Found:** Policy reachability confirms Leads 01 and 02 are triggerable by `@anyvm` under defaults; auto-cleanup DispVM gap noted in Lead 02.

## g. Network & firewall
- **Checked:** Not applicable to this chunk (desktop appmenu RPC scripts and parser perform no network, socket, nftables, or firewall operations).
- **Found:** None.

## h. Error paths & resource exhaustion
- **Checked:**
  - `receive.py:131-138, 161-170`: 99,999 lines × 1,024 chars buffered in `untrusted_appmenulist` (up to ~394 MiB with 4-byte UTF-8 UCS-4 widening) + O(N^2) backtracking in `ignore_rx` + `line_rx.search()` (~19.9–21.7 ms/line = ~33–36 minutes of 100% CPU per call), with no lock/rate limit (up to `MAX_FDS=256` concurrent calls in `qrexec-daemon.c:96-99`).
  - `receive.py:140-158`: pull path (`vm is not None`, used by `qvm-sync-appmenus <vm>` and `qubesappmenusext/__init__.py:275` `on_template_postinstall`) calls `p.wait()` (`:152`) BEFORE `p.stdout.close()` (`:153`), leaves `p.stderr` (`subprocess.PIPE`) completely unread, and never closes `p.stdin` — deadlocking `qvm-sync-appmenus` if the guest emits >= 100,000 stdout lines or > 64 KiB on stderr.
  - `receive.py:322-371`: saves up to `2048x2048` (~16.8 MB) PNG icons into `apps.tempicons` BEFORE `create_template()` checks required fields (`Name`), imposes no entry/byte quota, and never removes stale PNGs from `apps.tempicons` when entries disappear (lines 360-371 only clean `templates_dir`), letting any untrusted qube permanently fill dom0's root filesystem.
  - `receive.py:298-303`: `if not os.path.exists(d): os.makedirs(d)` lacks `exist_ok=True` (concurrent `FileExistsError` race); `os.umask(old_umask)` (`:292,373`) is not in `try/finally`; `sys.stdin.readline` (`:132`) lacks `UnicodeDecodeError` handling (unlike `:146-150`).
- **Found:** **LEAD Q44-G-0162-01** (`receive.py:131,161`), **LEAD Q44-G-0162-02** (`receive.py:332`), and **LEAD Q44-G-0162-03** (`receive.py:140`).

## i. Historical QSB & duplicate check
- **Checked:** Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qubes-desktop-linux-common`, `qubesappmenus`, `receive.py`, `SyncAppMenus`, `UpdateAppMenusFor`, `RemoveAppMenusFor`, `ignore_rx`, `line_rx`, `tempicons`, and `appmenus`.
- **Found:**
  - `ADV:21-LOW-dom0-appicons-path-traversal` (`QubesOS/qubes-issues#11324`, `QubesOS/qubes-desktop-linux-common#84`): path traversal via `/` in `vm.features['menu-items']` in `qubesappmenus/__init__.py:appicons_create()` — outside this chunk (`receive.py` rejects `/`).
  - `QubesOS/qubes-desktop-linux-common#83`: skip `qubes.UpdateAppMenusFor` for auto-cleanup disposables in `qubesappmenusext/__init__.py` — outside this chunk (though `receive.py:main` still processes `qubes.SyncAppMenus` for auto-cleanup disposables).
  - `AUDIT:entry-points-2026-12-17` (`ref/tracker/docs/audits/entry-points-2026-12-17.md:196-217`) and `DOM0-BOM-07` (`ref/tracker/audit/tcb/dom0-bom-remaining-tcb.md:40,207`): already documented Lead 02 (unbounded dom0 icon storage / stale `apps.tempicons` via `qubes.SyncAppMenus`), with no upstream issue/PR filed yet in `submissions.md`.
  - Neither `history.tsv` nor `ref/tracker/` mentions Lead 01 (quadratic ReDoS in `ignore_rx`/`line_rx` + 4x UCS-4 RAM amplification via `sys.stdin.readline`) or Lead 03 (`p.wait()` before `p.stdout.close()` / unread `p.stderr` pipe deadlock in `get_appmenus`).
