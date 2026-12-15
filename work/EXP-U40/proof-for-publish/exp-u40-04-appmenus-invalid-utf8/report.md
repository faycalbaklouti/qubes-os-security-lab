# finding-04: one desktop file with invalid UTF-8 stops a template's automatic menu updates

Status: confirmed live (three-arm A/B on the template-initiated path), cause from source. Kind and priority proposed for the judge: `[bug:low]`, tracker-only (reliability; found while testing the Flatpak menu path, no user report, no security impact). Evidence tier: live standing nested Qubes OS 4.3.2 lab `e2e1-lab2` (KSM on at L0, dom0 boot_id `c9003412-a75d-4e74-b4a9-3f31cef0422d`, `qubes-desktop-linux-common-4.3.1-1.fc41`), template clone of `debian-13-xfce`.

## What breaks

After every package install or removal a template runs `qubes.PostInstall`, which sends its menu entries to dom0 through `qubes.SyncAppMenus`. dom0's `qvm-sync-appmenus` reads them from standard input as text (`qubesappmenus/receive.py`, `get_appmenus(None)`: `sys.stdin.readline(appmenus_line_size)`). If any `.desktop` file in the template contains bytes that aren't valid UTF-8, reading that line raises `UnicodeDecodeError`, the run stops, and nothing from that sync reaches the menu, including unrelated new applications. Fed the same input the service gets, with dom0's own locale (`LANG=en_US.UTF-8` from `/etc/locale.conf`, `runuser -u user`, `QREXEC_REMOTE_DOMAIN` set):

```text
  File "/usr/lib/python3.13/site-packages/qubesappmenus/receive.py", line 132, in get_appmenus
    untrusted_line = sys.stdin.readline(appmenus_line_size)
  File "<frozen codecs>", line 325, in decode
UnicodeDecodeError: 'utf-8' codec can't decode byte 0xff in position 86: invalid start byte
```

The same entry without the bad line is created (exit 0); with it, `qvm-sync-appmenus` exits 1 and creates nothing (`poc/traceback.log`).

The dom0-initiated path (`qvm-sync-appmenus <qube>`, or "Refresh applications" in Qube Settings) reads bytes, decodes each line as ASCII and skips the ones that fail, so it handles the same template.

| Arm (template-initiated sync, `qubes.PostInstall` in the template) | Entries in the template | New entry in dom0 |
|---|---|---|
| A | `u40-controla.desktop` (plain) | `u40-controla.desktop` created |
| B | `u40-controla`, `u40-controlb` (plain) and `u40-badbytes.desktop` (`Comment=bad \377\376 bytes`) | none, `u40-controlb` missing |
| C | `u40-badbytes.desktop` removed again | `u40-controlb.desktop` created |
| dom0 pull (`sudo -u user qvm-sync-appmenus --verbose <qube>`), with the bad file present (earlier run) | as B | `u40-goodnew.desktop` and `u40-badbytes.desktop` created, the bad `Comment` line dropped |

Log: `poc/utf8-ab.log`, `poc/followup-d13.log`.

## Who is affected

Users whose template contains any `.desktop` file with non-UTF-8 bytes (a third-party package, a hand-written launcher, an old Latin-1 entry). From then on, applications they install in that template don't appear in the qube's application list until they press "Refresh applications", and nothing tells them why. The code is in dom0 and the same for every template.

There is no security impact: a template already decides what menu entries it offers and could withhold them anyway, and dom0 still drops what it can't parse.

## Code path

`QubesOS/qubes-desktop-linux-common` `qubesappmenus/receive.py`, `get_appmenus()` (the same in 4.3.1 and on `main` 340edd2, 3 Dec 2026):

- `vm is None` (template-initiated, standard input): `untrusted_line = sys.stdin.readline(appmenus_line_size)` on a text stream, no `try`.
- otherwise (dom0-initiated): `p.stdout.readline()` on bytes, then `untrusted_line.decode('ascii')` inside `try: ... except UnicodeDecodeError: pass` ("simply ignore non-ASCII lines").

The template side (`qubes.GetAppmenus`) passes bytes through unchanged (`awk -b`).

## Fix (proposed, not built)

Read standard input as bytes (`sys.stdin.buffer.readline(appmenus_line_size)`) and use the same per-line ASCII decode with skip as the dom0-initiated branch, so both paths accept the same input. About five lines.

## Am I affected

In a template: `printf '[Desktop Entry]\nType=Application\nName=X\nComment=\377\nExec=true\n' | sudo tee /usr/share/applications/x-bad.desktop`, then install any package with a menu entry. The new application doesn't show up in the template's Qube Settings, Applications tab, until you press "Refresh applications".

## Duplicate check (14 Dec 2026)

GitHub search: `repo:QubesOS/qubes-issues UnicodeDecodeError appmenus` (0), `SyncAppMenus UnicodeDecodeError` (0), `sync-appmenus utf-8` (only #1495, window icons, unrelated), `appmenus non-ascii desktop file` (only #10853, unrelated), `org:QubesOS UnicodeDecodeError receive.py` (0). Tracker: no entry.
