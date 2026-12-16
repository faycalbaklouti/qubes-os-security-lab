# qvm-convert-img: don't move the image into a `<file>-untrusted` directory

Converting an image from the file manager can replace a file in another directory of the same qube. Before converting, the action renames the image to `<file>-untrusted` with `mv -f`. If that name already exists as a directory, or as a symlink to one, `mv` moves the unconverted image into the directory instead, replacing any file of the same name there. The fix uses `mv -fT`. A symlink of that name is then replaced like a file, and a real directory makes `mv` fail with the image left where it was.

- Upstream base: `main` at `a2a93245a43c`, version 1.2.19.
- Patch: [`0001-mv-T.patch`](0001-mv-T.patch), one changed line.
- Raw log: [`live-e2e.log`](live-e2e.log).
- Scripts: [`driver.sh`](driver.sh) ran in dom0 and [`guest.sh`](guest.sh) in the test qube.

## Where it ran

Qubes OS 4.3.2 on bare metal, with `qubes-core-dom0-4.3.53` and Xen 4.19.6. A throwaway app qube based on `fedora-44-xfce` with no net qube ran the tests, and `default-dvm` did the conversions. `coreutils-9.10` and `zenity-4.2.2` were installed. The action was started the way Thunar starts it, with `/usr/lib/qubes/qvm-actions.sh img <file>`. The Nautilus extension calls the same `qvm-convert-img.gnome` script.

There were three arms. The first was the stock `qubes-img-converter-1.2.19-1.fc44` from the Qubes repository. The second was a package built from the fix branch. The third was a package built from `main`, so the fix was reverted. Each arm passed `rpm -V` before its run.

## Results

| Case | Stock 1.2.19 | Fix branch | Reverted (`main`) |
|---|---|---|---|
| `photo.png-untrusted -> ~/Documents` symlink from an unpacked archive, action on `photo.png` | `~/Documents/photo.png` replaced by the unconverted image (sha256 `aab22543...` -> `68895d4f...`) | `~/Documents/photo.png` unchanged (`aab22543...`), symlink replaced, `photo.png` converted | replaced, as stock |
| `a.png-untrusted` is a real directory | `a.png` moved into `a.png-untrusted/` | `mv: cannot overwrite directory ...`, `a.png` left in place | moved, as stock |
| Normal conversion, re-conversion over an existing `-untrusted` file, `qvm-convert-img` on a JPEG | converted | converted | converted |

Decisive lines from the log:

```text
[stock] case1 RESULT: user's ~/Documents/photo.png replaced by the unconverted image
[patched] case1 RESULT: ~/Documents/photo.png unchanged
[patched] case2 exit=1 a.png in place: yes; inside a.png-untrusted/: ''
[reverted] case1 RESULT: user's ~/Documents/photo.png replaced by the unconverted image
```

## Limits

- The zenity progress dialog couldn't open the display from the `qvm-run` session ("Failed to open display"). So the action's exit status is 1 in every arm, including normal conversions that worked. The dialog wasn't checked visually, and the fix doesn't touch it.
- `qvm-convert-img-gnome` (without the dot) isn't installed by the Makefile or the packaging, so it wasn't changed.

Written with AI assistance: an AI model wrote the patch and this page and ran the tests, and each result here was checked against the raw log.

<!-- models: QubesOS/qubes-app-linux-img-converter#27 -->
## Models used for each step of QubesOS/qubes-app-linux-img-converter#27

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (lane EXP-U13, per RESUBMIT-ATTRIB/attribution.json) |
| verification | Claude Opus 5.5 and Gemini 4 Neon (lane EXP-U13-ver, 12 Dec live run, per attribution.json), Claude Opus 5.5 (this lane: package build and stock/patched/reverted live run on Qubes OS 4.3.2, 16 Dec) |
| code | Claude Opus 5.5 (this lane RESUBMIT-V3-app-linux-img-converter; every changed line rewritten here, transcript /srv/lanes/RESUBMIT-V3-app-linux-img-converter/out.jsonl; the earlier EXP-U13-ver patch by Claude Opus 5.5 and Gemini 4 Neon is not reused) |
| review | Claude Opus 5.5 (judge JQ21-U13, 12 Dec, per attribution.json), GPT 6.3 Astra (council: plan round 1, patch round 2, shape round 3 'ship' on tree 8ac32095, prose round 1 on body and title) |
| text | Claude Opus 5.5 (prose_writer.py, model=claude-opus-5-5, from FACTS.md by Claude Opus 5.5 in this lane), cut by GPT 6.3 Astra in the prose round; commit message and disclosure sentence by Claude Opus 5.5 (this lane) |
| kind judgement | Claude Opus 5.5 (judge JQ21-U13, 12 Dec: bug:low, not sec; kept by this lane, Claude Opus 5.5) |
<!-- /models: QubesOS/qubes-app-linux-img-converter#27 -->
