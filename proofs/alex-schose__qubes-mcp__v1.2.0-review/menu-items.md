# The hub or a lead can make dom0 recolour the dom0 user's PNG files

Setup, environment and name mapping: [README.md](README.md).

## What 1.2.0 does

Before each call the script wrote a solid green test PNG to the path it logs.

The script ran `/usr/lib/qubes/qrexec-client-vm @adminvm qmcp.SetFeatureAIManaged` twice. In the hub the input was:

```
{"name": "ai-hub-w1", "feature": "menu-items", "value": "/home/user/picture.desktop"}
```

In the lead `ai-alpha-lead` the input was:

```
{"name": "ai-alpha-w1", "feature": "menu-items", "value": "../../personal/apps.icons/app.desktop"}
```

[traces/menu-items.before-1.2.0.txt](traces/menu-items.before-1.2.0.txt):

```text
--- Hub menu-items absolute path dom0 PNG overwrite ---
BEFORE /home/user/picture.png: sha256=7a2e58c73f3834ab24270d403bfe62d65c0b82a60236cb0e9a6b1869a28a805d size=79 px00=(0, 255, 0, 255)
SetFeatureAIManaged (hub): rc=0 out={"ok": true, "feature": "menu-items", "value": "/home/user/picture.desktop"}
AFTER  /home/user/picture.png: sha256=0a4a9cfde0c5dfe2b53e16aede061fc8e441d88f1b80575aa1a112d737b88d19 size=86 px00=(255, 0, 0, 255) changed=True

--- Project lead menu-items relative traversal overwrites outside qube icon ---
BEFORE /home/user/.local/share/qubes-appmenus/personal/apps.icons/app.png: sha256=7a2e58c73f3834ab24270d403bfe62d65c0b82a60236cb0e9a6b1869a28a805d size=79 px00=(0, 255, 0, 255)
SetFeatureAIManaged (lead): rc=0 out={"ok": true, "feature": "menu-items", "value": "../../personal/apps.icons/app.desktop"}
AFTER  /home/user/.local/share/qubes-appmenus/personal/apps.icons/app.png: sha256=0a4a9cfde0c5dfe2b53e16aede061fc8e441d88f1b80575aa1a112d737b88d19 size=86 px00=(255, 0, 0, 255) changed=True
```

Both files changed: the sha256 differs, and the pixel at (0,0) went from green to red. Red is the label of `ai-hub-w1` and of `ai-alpha-w1`. The second file sits in the menu-icon directory of `personal`, a qube outside AI space with the label green.

After 1.2.0 was installed again both files changed again: [traces/menu-items.reverted-1.2.0.txt](traces/menu-items.reverted-1.2.0.txt).

## Why it happens

- qubes-mcp lets the hub and a lead set the two feature keys `menu-items` and `default-menu-items`. The code says of them: "Each changes nothing outside the qube itself" ([dom0/qmcp/services.py lines 45-48](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/services.py#L45-L48)).
- `svc_set_feature` takes any string of up to 4096 characters as the value ([lines 596-610](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/services.py#L596-L610)).
- In qubes-desktop-linux-common 4.3.1, setting `menu-items` makes qubesd refresh the menu of the qube without any action by the operator ([qubesappmenusext/__init__.py lines 202-209](https://github.com/QubesOS/qubes-desktop-linux-common/blob/3667bff4eddc3c901ac1b09902b089c0ac712d8d/qubesappmenusext/__init__.py#L202-L209)).
- qubesd starts that refresh in the interface qube, which is dom0 by default ([lines 59-74](https://github.com/QubesOS/qubes-desktop-linux-common/blob/3667bff4eddc3c901ac1b09902b089c0ac712d8d/qubesappmenusext/__init__.py#L59-L74)).
- `appicons_create()` splits the value at spaces and turns each entry into a PNG name. It looks that name up under the icon source directories of the qube and tints the file it finds to the same name under the icon directory of the qube ([qubesappmenus/__init__.py lines 521-554](https://github.com/QubesOS/qubes-desktop-linux-common/blob/3667bff4eddc3c901ac1b09902b089c0ac712d8d/qubesappmenus/__init__.py#L521-L554)). It accepts path separators and parent-directory segments in an entry. An absolute entry replaces both directories. A relative entry with `../../` leaves both by the same number of levels.

## The bound

Source and destination are the same file in both calls, and `template_for_file()` returns only a file that exists ([lines 105-111](https://github.com/QubesOS/qubes-desktop-linux-common/blob/3667bff4eddc3c901ac1b09902b089c0ac712d8d/qubesappmenus/__init__.py#L105-L111)). So in both calls the effect is an existing PNG recoloured in place in the label colour of the AI qube.

When qubesd runs the refresh as root, `qubes.UpdateAppMenusFor` hands it to the dom0 user ([qubesappmenus/qubes.UpdateAppMenusFor lines 8-15](https://github.com/QubesOS/qubes-desktop-linux-common/blob/3667bff4eddc3c901ac1b09902b089c0ac712d8d/qubesappmenus/qubes.UpdateAppMenusFor#L8-L15)). So the refresh can write only files that this user can write. The script made both test PNGs files of that user. The menu code splits the value at spaces, so a path with a space can't be named. Neither call demonstrated code execution. The files in the run were test PNGs, not real application icons.

## Where the Qubes side stands

On stock Qubes OS, a qube needs permission to set `menu-items` through the Admin API. A check in the menu code is proposed in [QubesOS/qubes-desktop-linux-common#84](https://github.com/QubesOS/qubes-desktop-linux-common/pull/84), by the same author as this record. It skips entries that are empty or contain a slash. It was open and not merged on 14 Dec 2026, and no release has it.

## The tested change

The prototype added a check to `svc_set_feature` for the two keys. A non-empty value must consist of entries separated by spaces. Each entry must end in `.desktop`, start with a letter, a digit or `_`, and contain only letters, digits and `_ . + @ : -`. An entry with two dots in a row is refused, and so is a value with a control character. This rule is stricter than the one in #84. The check ran in the first prototype build, which carried five changes. The [README.md](README.md) lists the other reports and explains what the build included.

[traces/menu-items.after-first-prototype.txt](traces/menu-items.after-first-prototype.txt):

```text
--- Hub menu-items absolute path dom0 PNG overwrite ---
BEFORE /home/user/picture.png: sha256=7a2e58c73f3834ab24270d403bfe62d65c0b82a60236cb0e9a6b1869a28a805d size=79 px00=(0, 255, 0, 255)
SetFeatureAIManaged (hub): rc=1 out={"ok": false, "error": "menu items must be space-separated .desktop file names"}
AFTER  /home/user/picture.png: sha256=7a2e58c73f3834ab24270d403bfe62d65c0b82a60236cb0e9a6b1869a28a805d size=79 px00=(0, 255, 0, 255) changed=False

--- Project lead menu-items relative traversal overwrites outside qube icon ---
BEFORE /home/user/.local/share/qubes-appmenus/personal/apps.icons/app.png: sha256=7a2e58c73f3834ab24270d403bfe62d65c0b82a60236cb0e9a6b1869a28a805d size=79 px00=(0, 255, 0, 255)
SetFeatureAIManaged (lead): rc=1 out={"ok": false, "error": "menu items must be space-separated .desktop file names"}
AFTER  /home/user/.local/share/qubes-appmenus/personal/apps.icons/app.png: sha256=7a2e58c73f3834ab24270d403bfe62d65c0b82a60236cb0e9a6b1869a28a805d size=79 px00=(0, 255, 0, 255) changed=False
```

Both calls were refused (exit 1) and both files kept their sha256. A valid value was still accepted, in [traces/normal-use.after-first-prototype.txt](traces/normal-use.after-first-prototype.txt):

```text
7. valid menu-items SetFeature: rc=0 out={"ok": true, "feature": "menu-items", "value": "org.xfce.terminal.desktop"}
```

The prototype also changed three tests in `tests/test_dom0.py`. They set one of the two features to `"1"` or `"7"`, which the new check refuses ([lines 442-486](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/tests/test_dom0.py#L442-L486)). The prototype put `firefox.desktop` there.

## Not shown

- The run set `menu-items` only. `default-menu-items` takes the same value in qubes-mcp. Qubes copies it from a template into a new qube that has no `menu-items` of its own ([qubesappmenus/__init__.py lines 604-612](https://github.com/QubesOS/qubes-desktop-linux-common/blob/3667bff4eddc3c901ac1b09902b089c0ac712d8d/qubesappmenus/__init__.py#L604-L612)). That path was not run.
- No real menu icon of another qube was changed, only the test PNG placed in its directory.

Models used: run and traces by Gemini 4 Neon, review by Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, page by Claude Fable 5.2 and Claude Opus 5.5.
