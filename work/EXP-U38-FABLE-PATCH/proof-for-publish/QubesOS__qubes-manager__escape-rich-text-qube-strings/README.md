# qubes-manager: show text from other qubes as plain text

A compromised UpdateVM, or a compromised qube that holds a backup, can make dom0 decode an image of its choice. That qube controls the template descriptions and the error output it sends to dom0. The Template Manager and the backup and restore dialogs lay out this text as Qt rich text. An `<img>` tag with a `data:` URL in it is then loaded by Qt's SVG and PDF image plugins in the dom0 user session. The user only has to select a template, or see a template operation, a backup or a restore fail. This was shown on Qubes OS 4.3.2, where the UpdateVM is `sys-firewall` by default. Nobody tried to run code in dom0 through it.

This folder is the record. With the official package, dom0 drew the SVG image from that qube in six of the seven places and the PDF image in the template description. An SVG from Qt's own tests killed the Template Manager. With the patched package, all seven places show the text as the qube sent it.

## What was tested

The fix is the commit "Show text from other qubes as plain text" on `main` at `55a87fe7` ([patch](patches/0001-Show-text-from-other-qubes-as-plain-text.patch)). Its tree, which stays the same when the commit is signed:

```text
d9ac6b060d33fa877824d5f762662afb4c1da910
```

`main` is version 4.4.0 and its package needs `qubes-desktop-linux-common >= 4.4.0`, so it doesn't install on Qubes OS 4.3.2. The live system therefore got `qubes-manager-4.3.25-1` rebuilt with the same commit cherry-picked onto `v4.3.25-1` ([patch](patches/qubes-manager-r4.3-escape-rich-text.patch), the same added and removed lines). The sha256 of that package:

```text
d7a05065e317a98e72093f87bb6d5e061aeb255787f509b1ee070fb71748e155
```

The system is Qubes OS 4.3.2 in a virtual machine: Xen 4.19.6 under KVM, dom0 kernel 6.18.64-1.qubes.fc41, Qt 6.8.3 and PyQt6 6.8.1 ([versions](logs/live/env.txt)).

The tools ran on dom0's own desktop and were driven with mouse and keyboard input (`xdotool`). Every screenshot is the whole screen. The UpdateVM and the backup qube ran stand-in services, installed as root inside those qubes, which is what a compromised qube controls ([`reproducers/live/standin/`](reproducers/live/standin)). Their text carries `<img src="data:...">` with a magenta test image, so a drawn image shows up as magenta pixels in the screenshot.

## Result

Three runs of the same steps: the official package, the patched package, the official package again. `rpm -V` was clean before the first run and after the last ([package swaps](logs/live/package-swap.log)). "image" means that dom0 drew the test image, and the number is the count of magenta pixels on the screen.

| Place | Official | Patched | Official again |
|---|---|---|---|
| Template description, SVG image | image (14166) | text (0) | image (14166) |
| Template description, PDF image | image (15000) | text (0) | image (15000) |
| Output of a failed template installation | image (16266) | text (0) | image (16266) |
| "Failed to fetch template list" box | text (0) | text (0) | text (0) |
| "Backup error" box | image (14166) | text (0) | image (14166) |
| "Restore error!" box | image (14166) | text (0) | image (14166) |
| "Restore qubes" result box | image (14166) | text (0) | image (14166) |
| Restore log | image (14166) | text (0) | image (14166) |
| Template description, `line-as-marker` SVG | killed (SIGSEGV) | text, keeps running | killed (SIGSEGV) |

The "Failed to fetch template list" box is plain text with the official package too. Qt guesses the format of a message box from the first line of the text, and dom0 writes that line. The fix stops relying on the guess.

The last row uses the 75-byte `line-as-marker` SVG that [Qt SVG added to its tests](https://github.com/qt/qtsvg/commit/e488f852fa18c2afc2842a88eff8f66ad4105a45) together with the fix for a bad cast in its marker code. dom0 has Qt SVG 6.8.3. [Qt's advisory for CVE-2026-6210](https://www.qt.io/blog/security-advisory-type-confusion-and-heap-buffer-overflow-vulnerability-in-qt-svg-marker-handling) describes such a bad cast and names 6.8.8 as the fixed version. dom0's journal has one SIGSEGV record of `qvm-template-gui` in `libQt6Gui.so.6.8.3` for each run with the official package and none for the patched one ([journal](logs/live/dom0-crash-log.txt)).

Two pairs of captures follow, each with the official package above and the patched package below.

![Template description from the UpdateVM, official and patched package](screenshots/pairs/template-4-svg-in-description.png)

![Backup error box with text from the backup qube, official and patched package](screenshots/pairs/backup-hostile-4-error-box.png)

The other pairs are in [`screenshots/pairs/`](screenshots/pairs). Every single capture is in the folder of its run under `screenshots/`.

## Must keep working

Each line was checked with both packages. "Identical" means that no pixel below the top panel differs ([`pixel-diff.txt`](logs/live/pixel-diff.txt)).

| Behaviour | Official package | Patched package |
|---|---|---|
| Template list and help text | shown | identical |
| Installed template: bold field labels, one-line description | shown | identical |
| Two templates listed by the real `qubes-templates-itl` repository | shown | identical |
| Description with `<`, `&`, quotes and a second line | `<angles>` is missing, the lines are joined | the text as sent, on two lines |
| Failed template operation | red "ERROR PERFORMING OPERATION" below the output | the same red line below the output |
| Backup to another qube | "Backup finished.", 100% | identical |
| Restore from another qube (verify only) | green "Finished successfully!", `-> Done.` in the log | the same; only the size figure differs |
| Ordinary errors: missing backup directory, missing backup file | shown | identical |

The description of a real template is one line, because [the builder's spec](https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/qubesbuilder/plugins/template/template.spec#L31-L32) sets it to the package summary. So it looks as before. A description with several lines now keeps its line breaks. The base64 text of the test image is one long word, and it gives the description pane a horizontal scroll bar.

## Unit tests and CI

| Run | Result |
|---|---|
| New tests on `main`, test files only | 4 fail, 4 pass |
| New tests with the fix | 8 pass |
| New tests with the fix reverted | 4 fail, 4 pass |
| Helper without its span, span without `pre-wrap`, every log record red | 8, 5 and 2 of 8 fail |
| CI jobs on `main` with the fix, Fedora 44 and Fedora 41 | pylint 10.00/10; 430 passed, 1 skipped (`main`: 422 passed, 1 skipped); screenshots job passes |
| Same suite on `v4.3.25-1` with the cherry-pick, Fedora 41 | 403 passed (the tag: 395) |

The four tests that fail without the fix use a text with markup. The other four use an ordinary error text and fail when a dialog shows `&amp;` for `&`.

## Not tested

Nobody tried to run code in dom0. The record shows that dom0 decodes an image from the qube, and one crash.

The package of `main` itself was not installed on a live system, because it needs 4.4 packages. Its code was run by the CI jobs only.

The three Template Manager places have no unit test. `qvm_template_gui` imports `qui`, which the repository's CI job doesn't install, so they are covered by the live run alone.

The Debian package was not built. The change adds one line to `debian/install`.

Memory deduplication (KSM) was off in dom0 and on in the host below the virtual machine. Nothing here measures time or memory.

## How to repeat

The container side needs two images built from [`reproducers/container/`](reproducers/container) and runs with `run-all.sh`. For the live side, [`reproducers/live/`](reproducers/live) has one script that installs the stand-in services in the UpdateVM and the backup qube, and one that drives a run. Use a test system: the stand-ins replace three services inside those two qubes.

## Files

| Path | Content |
|---|---|
| [`traces.md`](traces.md) | every command with its output, one folded block per run |
| `logs/live/` | versions, package swaps, driver log of each run, dom0's crash records, pixel comparison |
| `logs/unit-arms/`, `logs/ci/` | the unit arms and the CI jobs on Fedora 41 and 44 |
| `logs/package/` | build log of the patched package and its difference from the official one |
| `logs/qt/` | measurements of how Qt lays out the helper's output |
| `screenshots/` | whole-screen captures per run (`arm1-stock`, `arm2-patched`, `arm3-stock-again`), and before-and-after pairs |
| `patches/` | the fix for `main` and its cherry-pick onto `v4.3.25-1` |
| `reproducers/` | the driver, the stand-in services, the container files and Qt scripts |

Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon and Gemini 4 Carbon, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Fable 5.2.

Written with AI assistance.
