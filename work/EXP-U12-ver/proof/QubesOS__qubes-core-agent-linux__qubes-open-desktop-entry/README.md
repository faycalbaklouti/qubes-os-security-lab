# qubes-open runs `.desktop` files sent with qubes.OpenInVM (Xfce templates)

A qube that is allowed to call `qubes.OpenInVM` on another qube can run a command there by sending a file named
`*.desktop`, even with `--view-only`. On Xfce templates `xdg-open` hands the file to `exo-open`, which runs its
`Exec=` line instead of opening it in a viewer. The patch (`fix01-main.patch`, 7 lines in `qubes-rpc/qubes-open`)
refuses files whose MIME type is `application/x-desktop` before calling `xdg-open`.

## Environment

- Nested Qubes OS 4.3.2 lab (KVM on AWS, KSM on at L0), dom0 `qubes-core-dom0-4.3.53-1.fc41`, `xen-runtime-4.19.6-7.fc41`,
  dom0 boot_id `ad2c0b25-3d68-41b2-aed9-295fd7370e9e`.
- Calling qube: `fedora-44-xfce` (stock). Target qube: `fedora-44-xfce` or `debian-13-xfce`, its GUI connected
  with `qubes-guid` so `qubes.OpenInVM` (`wait-for-session=1`) runs in the real Xfce session (`XDG_CURRENT_DESKTOP=XFCE`).
- Target packages: Fedora `qubes-core-agent-4.3.48-1.fc44`, `exo-4.20.0-4.fc44`, `xdg-utils-1.2.1-5.fc44`;
  Debian `qubes-core-agent 4.3.48-1+deb13u1`, `exo-utils 4.20.0-1`, `xdg-utils 1.2.1-2`.
- After: Fedora target template = clone of `fedora-44-xfce` with the built `qubes-core-agent-4.3.48-1.u12v.fc44` RPM
  (v4.3.48 + the patch, `logs/build.txt`). Debian target template = clone of `debian-13-xfce` with the patched
  `qubes-open` copied over the packaged file (no .deb built; hashes in `logs/template-prep.txt`).
- Policy for the test: `qubes.OpenInVM * e2e-u12v-src e2e-u12v-dst allow` (the default for a non-disposable target is `ask`).

## What ran

`f01_run.py <target template> <label>` creates the two qubes, then from the calling qube runs
`qvm-open-in-vm [--view-only] e2e-u12v-dst /home/user/in/<file>` for a `.desktop` file whose
`Exec=sh -c "id > /home/user/u12v-PWNED-<case>"`, checks for the marker in the target, and then opens a
`.txt`, `.html`, `.pdf` and `.png` the same way and records which viewer process started.

## Result

| Target | `report.desktop`, `--view-only` | `report2.desktop`, editable | `.txt` / `.html` / `.pdf` / `.png` |
|---|---|---|---|
| fedora-44-xfce, stock | `Exec=` ran (`uid=1000(user)` marker) | `Exec=` ran | geany / firefox / atril / ristretto |
| fedora-44-xfce, patched RPM | refused, error dialog, no marker | refused, no marker | geany / firefox / atril / ristretto |
| debian-13-xfce, stock | `Exec=` ran (`uid=1000(user)` marker) | `Exec=` ran | mousepad / firefox-esr / atril / firefox-esr |
| debian-13-xfce, patched script | refused, error dialog, no marker | refused, no marker | mousepad / firefox-esr / atril / firefox-esr |

On the target, the refusal shows the existing `vm-file-editor` dialog
`Unable to handle mimetype of the requested file (exit status: 256)!`. `REPORT.DESKTOP` and `report.kdelnk` did
not run `Exec=` on stock either (stock passes them to `xfce4-panel --add=launcher`); with the patch they are refused too.

Logs: `logs/stock-fc44.log`, `logs/fixed-fc44.log`, `logs/stock-deb13.log`, `logs/fixed-deb13.log`.

## Not covered

- GNOME, KDE and Whonix (LXQt) templates were not run. There `xdg-open` does not use `exo-open`; the only change is that
  a `.desktop` file sent with `qubes.OpenInVM` is now refused instead of opened as text.
- Disposables were not run separately (same code path; the default `@dispvm` target is a disposable based on
  `fedora-44-xfce`).
- No screenshot: the nested lab's QMP framebuffer shows the VGA console, not the dom0 X display. The dialog text is
  in the logs (`dst dialog:` lines).
- The Debian run used the patched script over the packaged one, not a rebuilt `.deb`.

All throwaway qubes, cloned templates and the policy file were removed after the runs.
