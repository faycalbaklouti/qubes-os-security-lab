# ENTRY-VMDATA-20261217: qube-controlled data that qubesd and dom0 tools act on

Lane ENTRY-VMDATA-20261217, 17 Dec 2026, run on Claude Opus 5.5 (`anthropic/claude-opus-5-5`, every assistant message of this lane; no refusal fallback answered).
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-17T19:02Z

R = `/srv/qubes-lab/runs/completion-20261212`. Code read from the audited clones on aws (`/srv/qubes-lab/repos`, exported with `git archive`):

| Repository | main | release4.3 |
|---|---|---|
| qubes-core-admin | `fb2b66d8` (14 Dec) | `d092db8b` (12 Dec) |
| qubes-core-admin-client | `5045a7bb` (17 Dec) | `57a4b6c6` |
| qubes-core-admin-linux | `3cddca7d` | `261db2ec` |
| qubes-desktop-linux-common | `992d022c` | `3667bff4` |
| qubes-linux-utils | `3272160c` | `252cbdb3` |
| qubes-app-linux-usb-proxy | `9d4e53d7` | `ae8b6034` |
| qubes-core-admin-addon-whonix | `cc2b3689` | `a844012a` |
| qubes-core-admin-addon-kicksecure | `a889f199` | `06817cb5` |
| qubes-gui-daemon | `4d8c2519` | `0542143e` |
| qubes-video-companion | `b9a06e94` | `59c77ad4` |
| qubes-core-qubesdb | `ec6e8299` | `ec6e8299` |
| qubes-core-admin-addon-bridge-device | `81eac87b` (master only) | none (not in R4.3) |
| Whonix sdwdate-gui (row 12 only) | `3b69460` | - |

Line numbers are `main` / `release4.3`; one number means both branches have the same code at that line. Live check: perf2bm (bare metal R4.3.2, boot_id `e9a577f1-113b-43c8-89f9-a1968ce39ff8`, KSM off), `qubes-desktop-linux-common-4.3.1-1.fc41`, `python3-qubesimgconverter-4.3.19-1.fc41`, `qubes-core-dom0-4.3.53-1.fc41`.

How a row counts as reviewed earlier: a lane or tracker record cites the handler's code (file:line, a test or a trace) for the question at hand. Listings, grep hits and commit titles don't count. Where code changed after the cited review, the change was read now and the commit is named.

Overlaps with the sibling lanes of today: rows 1 to 3 and 24 are also qrexec services into dom0 (ENTRY-QREXEC), row 4 sits in misc.py (ENTRY-ADMINAPI), rows 34 to 36 are on the update path (ENTRY-UPDATES), row 20 is audio (ENTRY-GUI-AUDIO). Window icons over `qubes.WindowIconUpdater` belong to ENTRY-GUI-AUDIO and are not a row here (earlier evidence: EXP-U10 `covered-clean.md:30`, EXP-U5 finding-03).

Verdicts: **clean** (read now, nothing to report), **covered** (earlier evidence holds, no relevant change since), **finding**, **lead**, **note**. Details of F1, L1 and N1 are in FINDINGS.md.

## A. qubesd misc API (any qube to dom0, default `allow`)

| # | Entry point | Who can reach it | Handler file:line | Earlier review (lane, file) | Reviewed now |
|---:|---|---|---|---|---|
| 1 | `qubes.FeaturesRequest`: reads the qube's QubesDB `/features-request/*`, values limited to `[A-Za-z0-9-.,_= ]` | any qube (`90-default.policy:25`, `@anyvm dom0 allow`) | core-admin `qubes/api/misc.py:36-80` / `:35-69` | EXP-U7-ver `VERDICT-01.md` (misc.py, core_features, services, supported_features, windows read line by line at main `d6f47cb4`, r43 `a6704af8`); EXP-U45 `covered-clean.md:32` (`misc.py:61-64`); EXP-U5 `finding-02/report.md` | clean: main's change to the decorator form and the `ProtocolError` on non-ASCII values read; same checks on both branches |
| 2 | `qubes.NotifyTools`: reads `/qubes-tools/{qrexec,gui,gui-emulated,default-user,os}`, values `[A-Za-z0-9]` | any qube (`90-default.policy:28`) | `misc.py:82-124` / `:71-103` | EXP-U7-ver `VERDICT-01.md` | covered (the non-ASCII check `ddaa7888` predates that review) |
| 3 | `qubes.NotifyUpdates`: payload must be digits; sets `updates-available` on the qube or its nearest updateable template | any qube (`90-default.policy:45`) | `misc.py:126-186` / `:105-155` | EXP-U62 `covered-clean.md:32` (`misc.py:42-186`, `core_features.py:31-106` at `a9419362`) | covered (main's `get_active_template` walk, `c62902d2`, was in the reviewed tree) |
| 4 | Argument, payload and destination checks of the misc API | as rows 1 to 3 | main: `qubes/api/__init__.py:279-311` (`execute`, `wants_arg`/`wants_payload`/`dest_adminvm`); r43: explicit `enforce()` in each handler | none for main's decorator form | clean: same checks; main is stricter (destination class must be `AdminVM`) |
| 5 | `features-request` event forwarded to every `admin.Events` client | any qube, through row 1 | `qubes/api/admin.py:70-85` / `:68-83` | EXP-U5 `finding-02/report.md`, EXP-U5-ver `SUMMARY.md` (fixes as QubesOS/qubes-core-admin#1022 and #1023, per EXP-U14 `covered-clean.md:25`) | covered (no change since) |

## B. `features-request` handlers and the dom0 code that uses what they store

| # | Entry point | Who can reach it | Handler file:line | Earlier review (lane, file) | Reviewed now |
|---:|---|---|---|---|---|
| 6 | CoreFeatures: `os-distribution`, `os-distribution-like`, `os-version`, `os-eol`, `qubes-agent-version`, `qrexec`/`gui`/`gui-emulated` (only if unset), `qubes-firewall`, `vmexec`, `anon-timezone` (on only), fires `template-postinstall` on first `qrexec` | TemplateVMs and StandaloneVMs (template-based qubes ignored) | `qubes/ext/core_features.py:32-106`, `:208-235` | EXP-U7-ver `VERDICT-01.md`, `VERDICT-02.md`; EXP-U62 `covered-clean.md:32`; EXP-U7 `covered-clean.md` | clean: main's gate change from `getattr(vm, "template", None)` to `hasattr(vm, "template")` (`c62902d2`) is equivalent, because `AppVM.template` has no `allow_none` (`qubes/vm/appvm.py:116-122`) |
| 7 | CoreFeatures boot modes: `boot-mode.kernelopts.*`, `.name.*`, `.default-user.*`, `.active`, `.appvm-default`, `.standalone-default`, and their users in dom0 | TemplateVMs and StandaloneVMs | `core_features.py:108-206`; users: `qubes/vm/qubesvm.py:2824-2837` / `:2347-2360` (`get_default_user`), `:1155-1170` / `:1041-1056` (`bootmode_kernelopts`), `:2587-2610` / `:2155-2178` (`start_qrexec_daemon`) | EXP-U7-ver `VERDICT-01.md` (only the 64-entry cap, now `:170`); the users were not reviewed | note N1: a requested default user skips the character check of the `default_user` property, but it is only ever an argv element for qrexec in the same qube or in qubes of that template; no boundary crossed |
| 8 | ServicesExtension `supported_services` (`supported-service.*`, sets `apparmor`) | TemplateVMs and StandaloneVMs | `qubes/ext/services.py:224-275` | EXP-U7-ver `VERDICT-01.md` | covered |
| 9 | SupportedFeaturesExtension `supported_features` (`supported-feature.*`) | TemplateVMs and StandaloneVMs | `qubes/ext/supported_features.py:34-74` | EXP-U7-ver `VERDICT-01.md`; EXP-U7 `covered-clean.md` | covered |
| 10 | SupportedFeaturesExtension `supported_rpc` (`supported-rpc.*`), and its users in dom0 | any qube, template-based ones included (no template gate) | `supported_features.py:76-106`; users: `qubes/vm/mix/dvmtemplate.py:853-871` / `:819` (`supports_preload`), core-admin-client `qubesadmin/vm/__init__.py:375-425` (`qubes.VMRootShell`/`VMRootExec`), video-companion `core3ext/qvc/__init__.py:356`, gui-daemon `qubesguidaemon/mic.py:145,180` / `:136,171`, desktop-linux-common `qubesappmenusext/__init__.py:72,98` | EXP-U7-ver `VERDICT-01.md` (noted that AppVMs can store `supported-rpc.*`); users not reviewed | clean: every user changes only how dom0 treats the qube that made the claim (its own preloads, how `qvm-run -u root` reaches it, whether its webcam attach or mic RPCs are tried, how its GUI domain is asked to refresh menus) |
| 11 | WindowsFeatures: `os`, and for `os=Windows` with `qrexec=1` sets `rpc-clipboard`, `maxmem=0`, `qrexec_timeout=6000`, `stubdom-qrexec`, `audio-model`, `timezone`, `no-monitor-layout` if unset | TemplateVMs and StandaloneVMs | `qubes/ext/windows.py:27-65` | EXP-U7-ver `VERDICT-01.md`; EXP-U7 `covered-clean.md` | covered (effects stay on the qube itself) |
| 12 | Whonix addon: a TemplateVM may claim `whonix-gw` / `whonix-ws` (and the tag `whonix-updatevm`); qubes based on it then get `anon-gateway`, `sdwdate-gui-server` or `anon-vm`, `sdwdate-gui-client` | TemplateVMs only | `qubeswhonix/__init__.py:256-266` (gate), `:178-201` (tags) | EXP-U13 `covered-clean.md:18-20` (gate); EXP-U7 `covered-clean.md:87` (tag effects; "The Whonix-side handlers were not read in this lane") | clean: Whonix-side handlers read now. sdwdate-gui `debian/sdwdate-gui.maintscript` deletes `/etc/qubes-rpc/whonix.GatewayCommand`, `whonix.NewStatus` and `whonix.SdwdateStatus`, so the `anon-gateway` rules of `80-whonix.policy:20-30` have no service behind them; the live `sdwdate-gui.Connect` client calls only its configured gateway (`sdwdate-gui-qubes-proxy:43,64`); a false client reaching sys-whonix is the DoS-only case already judged in EXP-U43-XFAM `VERDICTS.md` (finding-03) |
| 13 | Kicksecure addon: a TemplateVM may claim `kicksecure` | TemplateVMs only | `qubeskicksecure/__init__.py:53-61` | EXP-U17 `covered-clean.md:91-93` | covered |
| 14 | dom0 users of template-claimed `supported-service.*` / `supported-feature.*` values (memory balancing, memory hotplug, disposable start options, dist-upgrade) | TemplateVMs and StandaloneVMs, through rows 8 and 9 | `qubes/vm/qubesvm.py:2420-2425,2497` / `:2003-2008,2078`; main only: `qubes/vm/dispvm.py:510,719,899`, `qubes/vm/mix/dvmtemplate.py:351`; qubes-dist-upgrade `scripts/qubes-dist-upgrade-r4.3-minimal-sys.py:7-17` | EXP-U17 (qmemman behaviour); the users themselves not reviewed | clean: each setting applies to the claiming template's own qubes |
| 15 | gui extension: no `features-request` handler; writes GUI settings to the qube's QubesDB from dom0-set properties | none of its inputs come from a qube | `qubes/ext/gui.py` | EXP-U23 `covered-clean.md`; RESUBMIT-CODE-core-admin-w2d `PR-1025` | covered |
| 16 | Notifications and update views in dom0 that show requested values (`updates-available`, `os-eol`, `os-version`, `os-distribution`) | any qube, through rows 3 and 6 | desktop-linux-manager `qui/updater/*`, `qui/tray/updates.py` | EXP-U62 `covered-clean.md:31-40` | covered (the safe set of row 1 keeps `<` and `&` out, so no markup reaches Pango) |

## C. QubesDB keys a qube writes that dom0 reads

| # | Entry point | Who can reach it | Handler file:line | Earlier review (lane, file) | Reviewed now |
|---:|---|---|---|---|---|
| 17 | `/qubes-block-devices/<port>/{desc,mode,size,parent}` and the device list | any qube exposing block devices (sys-usb by default) | core-admin `qubes/ext/block.py:106-216` / `:98-208` and the QubesDB watch handlers | EXP-U2 `covered-clean.md:45`, `finding-03`, `finding-06`; EXP-U45 `covered-clean.md:30-32`; N2-core-fresh (`60e9f9a9`, `f94d372e` diffs); UPSTREAM-DELTA-REVIEW-20261214 (`5ba0fe11`, `007b6081`, `bd7c1df5`) | covered |
| 18 | `/qubes-usb-devices/<port>/{desc,interfaces,connected-to}` | the USB qube | usb-proxy `qubesusbproxy/core3ext.py:250-370,602-650` / `:249-369,630-678` | EXP-U2 `finding-01/report.md` (`core3ext.py:244-261,630`, at main `4591e95`, which contains `06fa36b`); EXP-U31 `finding-02`; IF4; UPSTREAM-DELTA-REVIEW-20261216 (`9d4e53d`) | covered |
| 19 | `/webcam-devices/<port>/*` | any qube with qubes-video-companion (opt-in) | video-companion `core3ext/qvc/__init__.py:101-310` | EXP-U10 `finding-06/report.md` (fix sent as QubesOS/qubes-video-companion#49) | covered |
| 20 | `/audio-input/<qube>`, `/audio-input-config/<qube>` in the audio qube | the audio qube | gui-daemon `qubesguidaemon/mic.py:115,218` / `:106,209` | EXP-U5 `finding-01`, EXP-U5-ver `VERDICT-01.md`; tracker `audit/phase1` (mic.py); advisories 01 and 02 (mic detach) | covered |
| 21 | `/qubes-bridge-devices/*` | opt-in addon, not built for R4.3 | bridge-device `qubesbridgedevice/__init__.py:97,124,324` | EXP-U12 `covered-clean.md:55-56` | covered (not shipped) |
| 22 | dom0's QubesDB daemon accepting a qube's writes (any path that passes `verify_path`, values below `QDB_MAX_DATA`) | any qube | qubesdb `daemon/db-cmds.c:38-50,405-450,741-743` | EXP-U21 `covered-clean.md:123-144` (H5 fuzzing at `ec6e8299`, which contains `4c47cf7`); EXP-U7-ver `VERDICT-01.md` | covered (dom0 acts only on the keys of rows 1, 2 and 17 to 21) |

## D. App menus and icons

| # | Entry point | Who can reach it | Handler file:line | Earlier review (lane, file) | Reviewed now |
|---:|---|---|---|---|---|
| 23 | dom0 service `qubes.SyncAppMenus`: runs `qvm-sync-appmenus` as the dom0 user with the caller's lines on stdin | any qube (`90-default.policy:64` and `qubesappmenus/qubes.SyncAppMenus.policy`, `@anyvm dom0 allow`) | desktop-linux-common `qubesappmenus/qubes.SyncAppMenus:1-9`; `qubesappmenus/receive.py:124-136` (stdin branch), `:392-422` (main) | EXP-U40 `finding-04/report.md`, EXP-U40-ver `SUMMARY.md:81-93` (`receive.py:62-71,130-151,161-198`); EXP-U38-ver `SUMMARY.md:40` | **finding F1**: what the call stores in dom0 has no limit (shown live) |
| 24 | `qubes.GetAppmenus` output pulled by dom0 (`qvm-sync-appmenus <qube>`, also after `template-postinstall`) | the qube being pulled | `receive.py:139-157` | EXP-U40-ver `SUMMARY.md:83,93` | covered (non-ASCII lines dropped); storage as F1 |
| 25 | Parsing of `.desktop` fields and writing the menu template | as rows 23 and 24 | `receive.py:56-71,160-203` (line and value regexes), `:206-282` (`create_template`), `:285-371` (`process_appmenus_templates`) | EXP-U40 `SUMMARY.md:70` and `covered-clean.md:123` (hostile entry dropped, live); EXP-U38-ver `SUMMARY.md:40` | clean: re-read. Names such as `.` or `..` end up as `..desktop` or `...desktop` inside the qube's own directory, `%` can't appear in any value, and the legacy `Exec=` value is passed through `shlex.quote` and runs in the qube |
| 26 | Icon fetch `qubes.GetImageRGBA` from the qube and RGBA parsing | as rows 23 and 24 | `receive.py:333-356`; linux-utils `imgconverter/qubesimgconverter/__init__.py:188-299` (`ICON_MAXSIZE = 2048` at `:46`) | EXP-U12 `covered-clean.md:28-31`; EXP-U13 `covered-clean.md:36-43` | covered for one image (bounded at 2048x2048); how many are stored: F1 |
| 27 | `qvm-appmenus` writing menu entries and tinted icons (whitelist, `menu-items`) | follows rows 23 to 26 | desktop-linux-common `qubesappmenus/__init__.py:295-532` (`appmenus_create`), `:534-593` / `:509-568` (`appicons_create`) | EXP-U1b `covered-clean.md:52-53`; EXP-U43-XFAM `VERDICTS.md` (`__init__.py:95-111,534-590`); advisory 21-LOW (QubesOS/qubes-issues#11324, QubesOS/qubes-desktop-linux-common#84) | covered |
| 28 | qubesd appmenus extension: queues menu updates, calls `qubes.UpdateAppMenusFor`/`RemoveAppMenusFor` in the GUI domain, runs `qvm-sync-appmenus` on `template-postinstall` | events from rows 6 and 10, and from dom0 | desktop-linux-common `qubesappmenusext/__init__.py:59-275` / `:59-261` | none | clean: no qube-supplied value reaches a command line; the legacy fallback `qvm-appmenus --update --quiet --force -- <name>` runs inside the GUI domain with a qube name dom0 has validated |
| 29 | `qubes.UpdateAppMenusFor` / `qubes.RemoveAppMenusFor` in the GUI domain | dom0 only (callers in row 28) | `qubesappmenus/qubes.UpdateAppMenusFor`, `qubes.RemoveAppMenusFor` | none (EXP-U40 `covered-clean.md:95` lists them) | clean: the argument is passed after `--` and quoted |
| 30 | `qvm-set-wallpaper` (new dom0 tool, reads an image from a qube) | the qube chosen by the dom0 user | the tool from commit `61fb77f5b640` | UPSTREAM-DELTA-20261217T0257Z `SUMMARY.md:45` (harness: oversized, short and non-RGBA streams rejected) | covered |
| 31 | `qvm-get-image`, `qvm-get-tinted-image` (dom0 wrappers) | the qube named by the dom0 user | qubes-app-linux-img-converter | EXP-U13 `covered-clean.md:42-43` | covered |

## E. qvm-template metadata and packages (UpdateVM to dom0)

| # | Entry point | Who can reach it | Handler file:line | Earlier review (lane, file) | Reviewed now |
|---:|---|---|---|---|---|
| 32 | `qubes.TemplateSearch` lines parsed by `qrexec_repoquery` | the UpdateVM | core-admin-client `qubesadmin/tools/qvm_template.py:598-689` / `:595-686` | EXP-U72 `covered-clean.md:128`; EXP-U1b `finding-01`, `finding-03`; EXP-U38 `finding-01` (description shown as rich text) | covered |
| 33 | `qubes.TemplateDownload` stream, `rpmcanon` signature check, `extract_rpm`, `install` | the UpdateVM | `qvm_template.py:692-760,831-862,1127-1250` / `:689-757,828-859,1065-1250` | EXP-U1b `SUMMARY.md:18` (rpm-oxide line by line), `finding-01`; EXP-U72 `SUMMARY.md:42-44` (hostile UpdateVM, live); UPSTREAM-DELTA-REVIEW-20261216 (`acd747b`) | clean: the release4.3-only commits `020267d` (source name kept in the informational `template-name` feature) and `9be48bc` (`--name`, a dom0 user argument) read now |
| 34 | `qvm-template-postprocess`: `template.conf`, root image import | a signed template package | `qubesadmin/tools/qvm_template_postprocess.py:84-150,218-222,334-388` / `:90-155,223-227,352-406` | EXP-U72 `covered-clean.md:117-126` (with live T4); EXP-U1b `covered-clean.md`; EXP-U66-ver `SUMMARY.md` | covered |

## F. Backup restore (untrusted backup, paranoid mode included)

| # | Entry point | Who can reach it | Handler file:line | Earlier review (lane, file) | Reviewed now |
|---:|---|---|---|---|---|
| 35 | Backup header parsing | whoever wrote the backup (a qube, a USB drive) | core-admin-client `qubesadmin/backup/restore.py:127-240` / `:127-239` | EXP-U8 `covered-clean.md` section 2 (`restore.py:185-240`); QubesOS/qubes-issues#11401 | covered |
| 36 | Format 4 chunk decryption and authentication, then gzip and tar extraction | same | `restore.py` (`ExtractWorker3` and the chunk loop) | EXP-U8 `covered-clean.md` section 2 (`restore.py:1170-1256,1570-1589`); QubesOS/qubes-issues#11402 and QubesOS/qubes-core-admin-client#545 | covered |
| 37 | `qubes.xml` from the backup | same | `qubesadmin/backup/core3.py:44,165-169`, `core2.py:108,356-361` | EXP-U8 `covered-clean.md` section 2 (`core3.py:44,169`); JQ-IF5 (core2.py); #545 (size bound) | covered |
| 38 | Applying the backup's properties, features, tags and device assignments, also through the paranoid-mode restore disposable | same, through `disp-backup-restore` and `85-admin-backup-restore.policy` | `restore.py:2081-2230` / `:2045-2194`; `qubesadmin/backup/dispvm.py:163-268` / `:162-261`; core-admin `qubes/ext/backup_restore.py:33-40` | EXP-U8 `finding-03`, `finding-04`; EXP-U23-ver (paranoid restore, live); QubesOS/qubes-issues#11358, #11412, #11414; QubesOS/qubes-core-admin#1026, #1032; QubesOS/qubes-core-admin-client#543 | lead L1, a duplicate of QubesOS/qubes-issues#11358; the release4.3 commit `c619222` (skips managed tags) read now: clean |
| 39 | `qfile-dom0-unpacker` (restore from a qube, dom0 updates, row 44) and the shared unpack library | the qube that sends the stream | core-admin-linux `dom0-updates/qfile-dom0-unpacker.c:70-144` / `:49-125`; linux-utils `qrexec-lib/unpack.c:160-330` | EXP-U1 `covered-clean.md`; EXP-U12 `covered-clean.md` (`unpack.c`, `unpacker.c`); REV-255-FABLE | covered |
| 40 | Backup services in the storage qube (`qubes.Restore`, `qubes.RestoreById`, `qubes.RegisterBackupLocation`) | dom0 and the restore disposable (`85-admin-backup-restore.policy:29`) | core-agent-linux `qubes-rpc/qubes.Restore*`, `qubes.RegisterBackupLocation` | EXP-U8 `covered-clean.md` section 2 | covered |

## G. `qubes.PostInstall` and template post-install hooks

| # | Entry point | Who can reach it | Handler file:line | Earlier review (lane, file) | Reviewed now |
|---:|---|---|---|---|---|
| 41 | dom0 starts a new template and calls `qubes.PostInstall` in it | a newly installed template | `qvm_template_postprocess.py:223-255` / `:228-273` | EXP-U72 `covered-clean.md:117-126`; EXP-U1b `covered-clean.md` | clean: `ac2b5d1` (ignores the kill error of a template that has already halted) read now |
| 42 | `template-postinstall` event, fired on the template's first `qrexec=1` | TemplateVMs and StandaloneVMs | `core_features.py:230-235`; `qubesappmenusext/__init__.py:273-275` / `:259-261` | none for the handler | clean: it only runs `qvm-sync-appmenus <name>` (row 24) |
| 43 | Post-install hooks inside the template (`/etc/qubes/post-install.d`, dnf and apt hooks) | run inside the template; dom0 sees only rows 1 to 3 and 23 | core-agent-linux `qubes-rpc/post-install.d/*`, `package-managers/dnf-qubes-hooks.py` | EXP-U40, EXP-U59 (template inventories) | covered at the dom0 side (not a dom0 handler) |

## H. Other dom0 paths found during the inventory

| # | Entry point | Who can reach it | Handler file:line | Earlier review (lane, file) | Reviewed now |
|---:|---|---|---|---|---|
| 44 | `qvm-copy-from-vm` (new on main for R4.4, commit `9e0d168`): copies files from a qube into `~/QubesIncoming/<qube>` in dom0 | the qube named by the dom0 user, after a typed "yes" | core-admin-linux `file-copy-vm/qvm-copy-from-vm:42-99` with `qfile-dom0-unpacker` (installed `4750 root:qubes`, `rpm_spec/core-dom0-linux.spec.in:291`) | none (only the mechanical shellcheck sweep LHF-SWEEP-SH-RUST-20261217) | clean: the qube name is checked with `qvm-check` and reaches the `--localcmd` through quoted environment variables; the unpacker `chroot()`s into the target directory before it drops to the user (`qfile-dom0-unpacker.c:89-103`), and `unpack.c` opens every path component with `O_NOFOLLOW`, creates files with `O_EXCL` and checks link targets (`:160-187,215-218,314`) |
| 45 | Reboot on the qube's own request (main only: `56b3b941`, `465ea49c`, `7b50ef36`, `54618967`) | any qube with `allowed_reboots` set | core-admin `qubes/vm/qubesvm.py:1952-2005` | UPSTREAM-DELTA-REVIEW-20261214 and -ver; UPSTREAM-DELTA-REVIEW-20261216 (`54618967`) | covered |

## Rows that could not be reviewed

None. Every row above has a verdict.
