# ENTRY-VMDATA-20261217: findings and leads

One finding (F1, availability only, not a security issue under the Qubes threat model), one lead that turned out to be our own earlier report (L1), and one note (N1). Nothing is queued. The verifier ENTRY-VMDATA-20261217-ver decides what is confirmed. R = `/srv/qubes-lab/runs/completion-20261212`; the raw files are in `R/ENTRY-VMDATA-20261217/`.

## F1. Any qube can make dom0 store an unlimited amount of icon data through `qubes.SyncAppMenus`

Proposed tag: `[bug:mid]`. It is not a security issue: it affects availability only. Under the user decision of 14 Dec, non-security findings get a tracker note, not an upstream submission. No user has reported it.

What breaks: a qube calls `qubes.SyncAppMenus` in dom0, which the default policy allows from any qube without a prompt. In that call it lists menu entries with an `Icon=` key. For each entry, dom0 asks the qube for the icon through `qubes.GetImageRGBA` and stores it as a PNG of up to 2048x2048 pixels, about 16.8 MB of incompressible data. The files go in `~/.local/share/qubes-appmenus/<qube>/apps.tempicons/` on dom0's root filesystem. Nothing limits how many icons a qube can have stored. One call may carry 100,000 lines, and icons of entries a later call no longer lists are never deleted. A qube can fill dom0's root filesystem, and every qube's operation depends on that filesystem: qubesd saving `qubes.xml`, logs, the desktop session.

The four grounds, for the record:

| Ground | |
|---|---|
| Attacker, and what they control | Code running in any qube, AppVMs and disposables included. It controls the lines sent on stdin to `qubes.SyncAppMenus` and its own answer to dom0's `qubes.GetImageRGBA` calls. |
| Boundary | qube to dom0 storage: dom0's root filesystem (which holds `/home`). |
| Precondition | None beyond a running qube with qrexec. Default policy: `qubes.SyncAppMenus * @anyvm dom0 allow` (`90-default.policy:64`, and `qubesappmenus/qubes.SyncAppMenus.policy`). |
| What was shown | Live on bare metal: one call with three entries stored 50.4 MB in 1.9 s. A second call with three new names left all six icons, 100.8 MB, although the first call's menu templates were removed. An entry with no `Name=` line still had its icon stored. The test stopped there. Filling dom0's disk was not run. |

Mechanism (`qubes-desktop-linux-common`; `receive.py` is the same on `main` `992d022c` and `release4.3` `3667bff4`):

- `qubesappmenus/receive.py:59` `appmenus_line_count = 100000` is the only limit on the number of entries in one call. One line `<name>.desktop:Icon=<x>` makes one entry (`get_appmenus`, `:124-203`).
- `receive.py:333-346`: for every entry with `Icon`, dom0 fetches the image (`qubesimgconverter.Image.get_xdg_icon_from_vm`, capped per image at `ICON_MAXSIZE = 2048`, `qubesimgconverter/__init__.py:46,291-297`) and saves it. This happens before `create_template()` checks the required fields (`:217-226`), so an entry without `Name` stores an icon but no menu template.
- `receive.py:359-371` deletes `.desktop` templates of entries that are no longer listed. Nothing deletes their icons in `apps.tempicons`, so a qube that sends new names on each call grows its store on every call.
- `qubesappmenus/__init__.py:534-593` (`appicons_create`) tints into `apps.icons` only the entries in the `menu-items` whitelist when one is set. It was set in the test, so `apps.icons` stayed at 11 KB. Without a whitelist it tints every icon, which would double the space used.

Scale, derived from the measured numbers (an estimate, not run): perf2bm's dom0 root had 15.9 GB free, so about 950 icons of 16.8 MB fill it. The test call stored 3 icons in 1.9 s, qrexec setup included, so that takes roughly ten minutes at that rate. One call may request up to 100,000 icons, about 1.7 TB.

Evidence tier: live run on bare-metal Qubes OS 4.3.2 (perf2bm, boot_id `e9a577f1-113b-43c8-89f9-a1968ce39ff8`, KSM off) with the shipped packages `qubes-desktop-linux-common-4.3.1-1.fc41`, `python3-qubesimgconverter-4.3.19-1.fc41` and `qubes-core-dom0-4.3.53-1.fc41`. A throwaway AppVM `e2e-vmdata-sync` on `debian-13-xfce` answered `qubes.GetImageRGBA` with random pixels from `/usr/local/etc/qubes-rpc/qubes.GetImageRGBA`. The per-call limit, the cleanup loop and the main/release4.3 parity come from the source.

Raw files:

- `R/ENTRY-VMDATA-20261217/logs/01-perf2bm-appmenus-icon-storage.log` (packages, policy line, sizes before and after each call, `file` output of a stored PNG, free space before, after the calls and after cleanup)
- `R/ENTRY-VMDATA-20261217/scripts/appmenus_live.sh` (the whole test, cleanup included)

Decisive lines from that log:

```
2026-12-17T19:43:24Z policy: qubes.SyncAppMenus * @anyvm dom0 allow
2026-12-17T19:43:39Z call 1 took 1.901065418 s
50391686	/home/user/.local/share/qubes-appmenus/e2e-vmdata-sync/apps.tempicons
-rw-rw-r-- 1 user user 16797223 Dec 17 19:43 vmdata3.png
.../apps.tempicons/vmdata1.png: PNG image data, 2048 x 2048, 8-bit/color RGBA, non-interlaced
100783339	/home/user/.local/share/qubes-appmenus/e2e-vmdata-sync/apps.tempicons
-rw-rw-r-- 1 user user  344 Dec 17 19:43 vmdata6.desktop
2026-12-17T19:43:41Z dom0 root after calls: 15784013824 bytes free
2026-12-17T19:43:50Z dom0 root after cleanup: 15884439552 bytes free
```

(`vmdata3` had only an `Icon=` line; after call 2, `apps.templates` held only `vmdata6.desktop` while `apps.tempicons` held all six PNGs.)

Duplicate search:

| Where | Query | Result |
|---|---|---|
| GitHub (anonymous search) | `repo:QubesOS/qubes-issues appmenus icons disk space` | 5 results, none about this |
| | `repo:QubesOS/qubes-issues SyncAppMenus` | 8 results, none about this |
| | `org:QubesOS tempicons` | 9 results; the closest is QubesOS/qubes-issues#5401 (closed, "qvm-sync-appmenus with no disk space leaves blank .desktop files that crash qubes-vm-settings"), which is about behaviour once the disk is already full |
| | `repo:QubesOS/qubes-issues qubes-appmenus disk full` | 7 results, none about this |
| | `repo:QubesOS/qubes-desktop-linux-common icon size limit` | 0 |
| Tracker and lane records | `apps.tempicons`, `appmenus_line_count`, `SyncAppMenus` near `disk`/`space`/`DoS` | only build and test scripts; no note |
| Our related items | | EXP-U40-04 (invalid UTF-8 stops the same sync, tracker note); QubesOS/qubes-desktop-linux-common#83 (skips menu updates for auto-cleanup disposables, `perf:low`) and #84 (`menu-items` path); EXP-U5-03 (icon-receiver memory); EXP-U7-01 (`qubes.FeaturesRequest` bloat, QubesOS/qubes-core-admin#1023); EXP-U1b-03 (template download disk space). None covers this. |

Why `bug:mid` and not `bug:low`: any qube can trigger it without a prompt, the effect survives a reboot, and a full dom0 root breaks the whole system until someone finds the directory. Earlier availability findings from a qube were rated `bug:low` (EXP-U7-01, EXP-U5-03, EXP-U1b-03), so the priority judge may prefer that for consistency.

What a fix has to do, in words (owner: `process_appmenus_templates()` in `qubesappmenus/receive.py`): bound what one qube can store, for example by limiting the number of entries that get an icon or the total size; fetch icons only for entries that will become menu templates; and remove stored icons of entries that are no longer listed, the same way the `.desktop` templates are removed at `:359-371`.

## L1. A paranoid-mode restore can leave `backup-restore-mgmt` on a restored qube: duplicate

duplicate of https://github.com/QubesOS/qubes-issues/issues/11358 (ours, `[sec:low]`, filed 16 Dec, with QubesOS/qubes-core-admin-client#543 "backup: drop restore-only tags from restored qubes" and QubesOS/qubes-core-admin#1032 "Let only dom0 change backup-restore-* tags").

I re-derived it from the source before finding our report. Nothing new was added and no lab run was made for it:

- `qubesadmin/backup/restore.py:2179-2200` / `:2143-2164` copies every feature and every tag from the backup except `created-by-*`, `guivm-*`, `audiovm-*` and `relayvm-*`.
- `85-admin-backup-restore.policy:18-21` lets the restore disposable set features and tags on qubes tagged `backup-restore-in-progress`.
- `qubesadmin/backup/dispvm.py:251-268` (`finalize_tags`) removes only `backup-restore-in-progress` at the end. `clear_old_tags()` (`:163-168`) removes `backup-restore-mgmt` only at the start of the next paranoid restore.
- core-admin's `qubes/ext/backup_restore.py:33-40` filters no tags.

Four grounds (as in #11358): the attacker writes a backup the user restores in paranoid mode; the boundary is the Admin API in dom0; the precondition is that paranoid restore; the restored qube keeps the rights `85-admin-backup-restore.policy` gives `@tag:backup-restore-mgmt`. Evidence tier for this lane: source only. Tag: as filed, `sec:low`.

## N1. A requested boot-mode default user skips the `default_user` character check: note, no boundary

Proposed: no submission. At most a tracker note `[bug:low]`, found by code analysis only.

A TemplateVM or StandaloneVM can set `boot-mode.default-user.<mode>` through `qubes.FeaturesRequest` (`core_features.py:138-165`, applied at `:166-177` within the 64-entry cap at `:170`). The value only has to pass misc.py's safe set, which allows spaces and `=` (`misc.py:69` / `:61`). The `default_user` property forbids `:`, spaces and quotes (`_setter_default_user`, `qubes/vm/qubesvm.py:132-144` / `:123-135`). `get_default_user()` (`:2824-2837` / `:2347-2360`) returns the feature value without that check.

The value is used at `qubesvm.py:2296` / `:1881` (`run_service`), `:2365` / `:1950` (`run`), `:2610` / `:2178` (`start_qrexec_daemon`) and `:3320` / `:2790` (the qube's own QubesDB `/default-user`). Each use passes it as one argv element, never through a shell, and the command runs in the same qube or in a qube based on that template, which the template controls anyway.

Four grounds: the attacker is a compromised template or standalone; no boundary is crossed; precondition none; shown: source reading only (evidence tier: source). No security impact.

## Closed checks (for the verifier)

These rows had no earlier line-level evidence, or one with a stated gap. They were read now and found clean (INVENTORY rows in brackets):

- main's decorator-based argument and destination checks of the misc API (4)
- `supported-rpc.*` from template-based qubes and every dom0 user of it (10)
- the Whonix-side handlers EXP-U7 left open: the three legacy services are removed by sdwdate-gui's maintscript, and the live sdwdate-gui client only calls its configured gateway (12)
- dom0 users of template-claimed `supported-service.*` and `supported-feature.*` (14)
- the qubesd appmenus extension and the GUI-domain services it calls (28, 29)
- `template-postinstall` (42)
- the new `qvm-copy-from-vm` with `qfile-dom0-unpacker` running as a non-root user: it is setuid root, so the `chroot()` works (44)

Commits made after the earlier reviews and read now: `c62902d2`, `c619222`, `020267d`, `9be48bc`, `ac2b5d1`.
