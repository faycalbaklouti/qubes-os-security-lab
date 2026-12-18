# qubes-open runs desktop entry files sent with qubes.OpenInVM (Xfce templates)

A compromised qube can run a command in another qube by sending it a desktop entry file to open. The policy has to let it call `qubes.OpenInVM` on that qube, and the command runs as the user of the target. For a target that isn't a disposable, the default policy asks the user first, and the prompt doesn't show the file name. A disposable target needs no confirmation, but the command then runs only inside the new disposable. This was shown on Qubes OS 4.3.2 with Fedora 44 and Debian 13 Xfce targets, with a test policy that allowed the call without a prompt.

Opening a `*.desktop` file, even with `--view-only`, ran its `Exec=` line. With the change, `qubes-open` refused the file. On Xfce, `xdg-open` hands the file to `exo-open`, which runs its `Exec=` line instead of opening it in a viewer. The change (`fix01-main.patch`, in `qubes-rpc/qubes-open`) refuses files whose MIME type is `application/x-desktop` before calling `xdg-open`.

[QubesOS/qubes-core-agent-linux#715](https://github.com/QubesOS/qubes-core-agent-linux/pull/715) is open on 18 December 2026, and its description links this page as its test. Its one commit, head `28096c8f` since 16 December 2026, changes the same lines as `fix01-main.patch`.

## Result

The test sends `report.desktop` with `--view-only` and `report2.desktop` as an editable file.

| Target | view-only | editable |
|---|---|---|
| fedora-44-xfce, stock | **`Exec=` ran**, marker written | **`Exec=` ran** |
| fedora-44-xfce, patched RPM | refused, error dialog, no marker | refused, no marker |
| debian-13-xfce, stock | **`Exec=` ran**, marker written | **`Exec=` ran** |
| debian-13-xfce, patched script | refused, error dialog, no marker | refused, no marker |

In the view-only runs on stock, the marker held `uid=1000(user)` on both targets.

Regression check: other file types opened in the same viewer with the stock and the patched version. A .txt, .html, .pdf and .png file opened in geany, firefox, atril and ristretto on Fedora, and in mousepad, firefox-esr, atril and firefox-esr on Debian.

On the target, the refusal shows the existing `vm-file-editor` dialog `Unable to handle mimetype of the requested file (exit status: 256)!`. `REPORT.DESKTOP` and `report.kdelnk` did not run `Exec=` on stock either, because stock passes them to `xfce4-panel --add=launcher`. With the change they are refused too.

Raw logs:

- Fedora target: [`logs/stock-fc44.log`](logs/stock-fc44.log) and [`logs/fixed-fc44.log`](logs/fixed-fc44.log)
- Debian target: [`logs/stock-deb13.log`](logs/stock-deb13.log) and [`logs/fixed-deb13.log`](logs/fixed-deb13.log)

## What ran

[`f01_run.py`](f01_run.py) `<target template> <label>` creates the two qubes. From the calling qube it runs `qvm-open-in-vm [--view-only] target /home/user/in/<file>` for a `.desktop` file. The `Exec=` line writes the output of `id` to a marker in the target's home directory. The script checks for that marker. Then it opens a `.txt`, `.html`, `.pdf` and `.png` file the same way and records which viewer process started.

## Environment

- Qubes OS 4.3.2 with dom0 `qubes-core-dom0-4.3.53-1.fc41` and `xen-runtime-4.19.6-7.fc41`, inside a KVM virtual machine whose host has kernel samepage merging on. No result here depends on timing or memory. The dom0 boot_id is `ad2c0b25-3d68-41b2-aed9-295fd7370e9e`.
- The calling qube, named work here, is based on the stock `fedora-44-xfce`. The target qube, named target here, is based on `fedora-44-xfce` or `debian-13-xfce`. Its GUI is connected, so `qubes.OpenInVM`, which has `wait-for-session=1`, runs in the real Xfce session (`XDG_CURRENT_DESKTOP=XFCE`).
- Target packages: Fedora `qubes-core-agent-4.3.48-1.fc44`, `exo-4.20.0-4.fc44`, `xdg-utils-1.2.1-5.fc44`. Debian `qubes-core-agent 4.3.48-1+deb13u1`, `exo-utils 4.20.0-1`, `xdg-utils 1.2.1-2`.
- With the change: the Fedora target's template is a clone of `fedora-44-xfce` with an RPM built from v4.3.48 plus the change ([`logs/build.txt`](logs/build.txt)). The Debian target's template is a clone of `debian-13-xfce` with the patched `qubes-open` copied over the packaged file, without a rebuilt .deb (hashes in [`logs/template-prep.txt`](logs/template-prep.txt)).
- Policy for the test, with the qubes named by role: `qubes.OpenInVM * work target allow`. The default for a non-disposable target is `ask`.
- This page names the qubes by role. The logs use the names the test gave the same two qubes.

## Not covered

- GNOME, KDE and Whonix (LXQt) templates were not run. There `xdg-open` doesn't use `exo-open`, and the only change is that a `.desktop` file sent with `qubes.OpenInVM` is refused instead of opened as text.
- Disposables were not run separately. They take the same code path, and the default `@dispvm` target is a disposable based on `fedora-44-xfce`.
- No screenshot: the test system's virtual display shows the VGA console, not the dom0 X display. The dialog text is in the logs (`dst dialog:` lines).
- The Debian run used the patched script over the packaged one, not a rebuilt `.deb`.

All throwaway qubes, cloned templates and the policy file were removed after the runs.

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

Models used: finding by Gemini 4 Carbon, patch by Claude Opus 5.5 (kept unchanged by Claude Fable 5.2 on 14 Dec and Claude Opus 5.5 on 16 Dec), live tests and this page's runs by Claude Opus 5.5, repository checks by Claude Fable 5.2 and Claude Opus 5.5, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance: AI models did every step on this page, from the patch to the tests and the text, and no step was done by hand.
