# qubes-open runs `.desktop` files sent with qubes.OpenInVM (Xfce templates)

A compromised qube that the policy lets call `qubes.OpenInVM` on another qube can run a command there by sending a file
named `*.desktop`, even with `--view-only`. The runs below showed this on Qubes OS 4.3.2 with Fedora 44 and Debian 13 Xfce
targets, and showed that the change refuses the file. On Xfce, `xdg-open` hands the file to `exo-open`, which runs its `Exec=` line
instead of opening it in a viewer. The change (`fix01-main.patch`, in `qubes-rpc/qubes-open`) refuses files whose MIME
type is `application/x-desktop` before calling `xdg-open`.

## Environment

- Qubes OS 4.3.2 with dom0 `qubes-core-dom0-4.3.53-1.fc41` and `xen-runtime-4.19.6-7.fc41`, inside a KVM virtual machine
  whose host has kernel samepage merging on. No result here depends on timing or memory. The dom0 boot_id is
  `ad2c0b25-3d68-41b2-aed9-295fd7370e9e`.
- The calling qube (here: work) is based on `fedora-44-xfce` (stock). The target qube (here: target) is based on
  `fedora-44-xfce` or `debian-13-xfce`, with its GUI connected, so `qubes.OpenInVM` (`wait-for-session=1`) runs in the
  real Xfce session (`XDG_CURRENT_DESKTOP=XFCE`).
- Target packages: Fedora `qubes-core-agent-4.3.48-1.fc44`, `exo-4.20.0-4.fc44`, `xdg-utils-1.2.1-5.fc44`. Debian
  `qubes-core-agent 4.3.48-1+deb13u1`, `exo-utils 4.20.0-1`, `xdg-utils 1.2.1-2`.
- With the change: the Fedora target's template is a clone of `fedora-44-xfce` with an RPM built from v4.3.48 plus the
  change (`logs/build.txt`). The Debian target's template is a clone of `debian-13-xfce` with the patched `qubes-open`
  copied over the packaged file, without a rebuilt .deb (hashes in `logs/template-prep.txt`).
- Policy for the test, with the qubes named by role: `qubes.OpenInVM * work target allow`. The default for a
  non-disposable target is `ask`.
- This page names the qubes by role; the logs use the lab's own names for the same two qubes.

## What ran

`f01_run.py <target template> <label>` creates the two qubes. From the calling qube it runs
`qvm-open-in-vm [--view-only] target /home/user/in/<file>` for a `.desktop` file whose `Exec=` line writes the output of
`id` to a marker file in the target's home, and checks for the marker in the target. Then it opens a `.txt`, `.html`,
`.pdf` and `.png` file the same way and records which viewer process started.

## Result

| Target | `report.desktop`, `--view-only` | `report2.desktop`, editable | `.txt` / `.html` / `.pdf` / `.png` |
|---|---|---|---|
| fedora-44-xfce, stock | `Exec=` ran (`uid=1000(user)` marker) | `Exec=` ran | geany / firefox / atril / ristretto |
| fedora-44-xfce, patched RPM | refused, error dialog, no marker | refused, no marker | geany / firefox / atril / ristretto |
| debian-13-xfce, stock | `Exec=` ran (`uid=1000(user)` marker) | `Exec=` ran | mousepad / firefox-esr / atril / firefox-esr |
| debian-13-xfce, patched script | refused, error dialog, no marker | refused, no marker | mousepad / firefox-esr / atril / firefox-esr |

On the target, the refusal shows the existing `vm-file-editor` dialog
`Unable to handle mimetype of the requested file (exit status: 256)!`. `REPORT.DESKTOP` and `report.kdelnk` did not run
`Exec=` on stock either, because stock passes them to `xfce4-panel --add=launcher`. With the change they are refused too.

Logs: `logs/stock-fc44.log`, `logs/fixed-fc44.log`, `logs/stock-deb13.log`, `logs/fixed-deb13.log`.

## Not covered

- GNOME, KDE and Whonix (LXQt) templates were not run. There `xdg-open` doesn't use `exo-open`, and the only change is that
  a `.desktop` file sent with `qubes.OpenInVM` is refused instead of opened as text.
- Disposables were not run separately. They take the same code path, and the default `@dispvm` target is a disposable
  based on `fedora-44-xfce`.
- No screenshot: the test system's virtual display shows the VGA console, not the dom0 X display. The dialog text is in
  the logs (`dst dialog:` lines).
- The Debian run used the patched script over the packaged one, not a rebuilt `.deb`.

All throwaway qubes, cloned templates and the policy file were removed after the runs.

Models used: finding by Gemini 4 Carbon, patch by Claude Opus 5.5 (kept unchanged by Claude Fable 5.2 on 14 Dec and Claude Opus 5.5 on 16 Dec), live tests and this page's runs by Claude Opus 5.5, repository checks by Claude Fable 5.2 and Claude Opus 5.5, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text of this page and of the PR by Claude Opus 5.5.

Written with AI assistance: AI models did every step on this page, from the patch to the tests and the text, and no step was done by hand.

<!-- models: QubesOS/qubes-core-agent-linux#715 -->
## Models used for each step of QubesOS/qubes-core-agent-linux#715

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (attribution.json, lane EXP-U12) |
| patch | Claude Opus 5.5 (12 Dec); kept by Claude Fable 5.2 (14 Dec) and Claude Opus 5.5 (16 Dec), who removed only the tool trailer |
| live tests | Claude Opus 5.5 (12 Dec) |
| repository checks | Claude Fable 5.2 (14 Dec), Claude Opus 5.5 (16 Dec) |
| review | Claude Opus 5.5 (judge, 12 Dec); GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (RCALW2B-715); GPT 6.3 Astra (RV3CAL-715) |
| text | Claude Opus 5.5 (prose_writer and this lane); cut and reader rounds by GPT 6.3 Astra |
<!-- /models: QubesOS/qubes-core-agent-linux#715 -->
