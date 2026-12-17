Title: The hub or a lead can make dom0 recolour the dom0 user's PNG files [sec:low]

A compromised hub or lead can make dom0 recolour an existing PNG outside the icon directory of a qube it operates. The new colour is the label colour of that qube. The hub and every lead can set `menu-items` on a qube they operate, and a path in that value is enough. The code lets them set that feature and `default-menu-items` because each ["changes nothing outside the qube itself"](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/services.py#L45-L48). I reproduced the recolouring on Qubes OS 4.3.2 with test PNGs. The lead's call changed a PNG in the icon directory of a qube outside AI space. The hub's call changed a PNG in the home directory of the dom0 user. In both calls dom0 recoloured an existing PNG in place. Neither call demonstrated code execution.

I tested commit `9bf3b7d` with qubes-desktop-linux-common 4.3.1. A lead had a worker `ai-alpha-w1` with the red label, and `personal` was a green qube outside AI space. dom0 held a solid green test PNG, owned by the dom0 user, at `/home/user/.local/share/qubes-appmenus/personal/apps.icons/app.png`. In the lead, the test script ran `/usr/lib/qubes/qrexec-client-vm @adminvm qmcp.SetFeatureAIManaged` with this input on standard input:

```
{"name": "ai-alpha-w1", "feature": "menu-items", "value": "../../personal/apps.icons/app.desktop"}
```

I expected a refusal. The script logged:

```
BEFORE /home/user/.local/share/qubes-appmenus/personal/apps.icons/app.png: sha256=7a2e58c73f3834ab24270d403bfe62d65c0b82a60236cb0e9a6b1869a28a805d size=79 px00=(0, 255, 0, 255)
SetFeatureAIManaged (lead): rc=0 out={"ok": true, "feature": "menu-items", "value": "../../personal/apps.icons/app.desktop"}
AFTER  /home/user/.local/share/qubes-appmenus/personal/apps.icons/app.png: sha256=0a4a9cfde0c5dfe2b53e16aede061fc8e441d88f1b80575aa1a112d737b88d19 size=86 px00=(255, 0, 0, 255) changed=True
```

The call returned ok, and the pixel at (0,0) went from green to red. The call from the hub used an absolute path, `/home/user/picture.desktop`, and recoloured a test PNG in the home directory of the dom0 user (first fold).

[`svc_set_feature`](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/services.py#L596-L610) checks the type and length of the value but not the entries in it. Setting `menu-items` makes qubesd [refresh the menu](https://github.com/QubesOS/qubes-desktop-linux-common/blob/3667bff4eddc3c901ac1b09902b089c0ac712d8d/qubesappmenusext/__init__.py#L202-L209) of the qube without any action by the operator. The refresh runs in [the interface qube](https://github.com/QubesOS/qubes-desktop-linux-common/blob/3667bff4eddc3c901ac1b09902b089c0ac712d8d/qubesappmenusext/__init__.py#L59-L74), which is dom0 by default. In dom0 it runs as the dom0 user ([`qubes.UpdateAppMenusFor`](https://github.com/QubesOS/qubes-desktop-linux-common/blob/3667bff4eddc3c901ac1b09902b089c0ac712d8d/qubesappmenus/qubes.UpdateAppMenusFor#L8-L15)), so it can recolour only PNGs that the dom0 user can write. The Qubes menu code ([`appicons_create()`](https://github.com/QubesOS/qubes-desktop-linux-common/blob/3667bff4eddc3c901ac1b09902b089c0ac712d8d/qubesappmenus/__init__.py#L521-L554)) builds an icon path from each entry and accepts path separators and parent-directory segments in it. On stock Qubes OS, a qube needs permission to set this feature through the Admin API. The menu code trusts the value. I proposed a check there in [QubesOS/qubes-desktop-linux-common#84](https://github.com/QubesOS/qubes-desktop-linux-common/pull/84), which is still open. qubes-mcp can enforce its own rule on any Qubes version it supports.

The service could check both menu features. The rule in a prototype build allows an empty value or `.desktop` file names separated by spaces. That build refused both calls and still accepted `org.xfce.terminal.desktop`. It carried four other prototype changes too. Its rule is stricter than the one in the Qubes PR. The prototype refuses the whole value if a name has two dots in a row. The Qubes PR keeps such names and only ignores entries that are empty or contain a slash. The prototype also changed three tests that use dummy feature values. The proof page has its full rule.

I tested only `menu-items`. Qubes copies `default-menu-items` from the template into a new qube that has no `menu-items` of its own ([source](https://github.com/QubesOS/qubes-desktop-linux-common/blob/3667bff4eddc3c901ac1b09902b089c0ac712d8d/qubesappmenus/__init__.py#L604-L612)), so a path there should reach the same code.

Should the service check both menu features, or would you rather drop them from the allowlist?

Setup and the three runs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0140b6104c178a4fbbcd626ae2595104ed77f7f2/proofs/alex-schose__qubes-mcp__v1.2.0-review/menu-items.md

<details>
<summary>1.2.0 as released: a path from the hub and from a lead changes a PNG outside the icon directory of the qube</summary>

The lead sent the call shown above. In the hub, with a solid green test PNG at `/home/user/picture.png` in dom0, the script ran the same program with this input on standard input:

```
{"name": "ai-hub-w1", "feature": "menu-items", "value": "/home/user/picture.desktop"}
```

```text
================ RUN: BEFORE (unmodified v1.2.0 9bf3b7d) ================

--- Hub menu-items absolute path dom0 PNG overwrite ---
BEFORE /home/user/picture.png: sha256=7a2e58c73f3834ab24270d403bfe62d65c0b82a60236cb0e9a6b1869a28a805d size=79 px00=(0, 255, 0, 255)
SetFeatureAIManaged (hub): rc=0 out={"ok": true, "feature": "menu-items", "value": "/home/user/picture.desktop"}
AFTER  /home/user/picture.png: sha256=0a4a9cfde0c5dfe2b53e16aede061fc8e441d88f1b80575aa1a112d737b88d19 size=86 px00=(255, 0, 0, 255) changed=True

--- Project lead menu-items relative traversal overwrites outside qube icon ---
BEFORE /home/user/.local/share/qubes-appmenus/personal/apps.icons/app.png: sha256=7a2e58c73f3834ab24270d403bfe62d65c0b82a60236cb0e9a6b1869a28a805d size=79 px00=(0, 255, 0, 255)
SetFeatureAIManaged (lead): rc=0 out={"ok": true, "feature": "menu-items", "value": "../../personal/apps.icons/app.desktop"}
AFTER  /home/user/.local/share/qubes-appmenus/personal/apps.icons/app.png: sha256=0a4a9cfde0c5dfe2b53e16aede061fc8e441d88f1b80575aa1a112d737b88d19 size=86 px00=(255, 0, 0, 255) changed=True
```

</details>

<details>
<summary>Prototype build, same two calls: both are refused and both files keep their hash</summary>

```text
================ RUN: AFTER (first prototype) ================

--- Hub menu-items absolute path dom0 PNG overwrite ---
BEFORE /home/user/picture.png: sha256=7a2e58c73f3834ab24270d403bfe62d65c0b82a60236cb0e9a6b1869a28a805d size=79 px00=(0, 255, 0, 255)
SetFeatureAIManaged (hub): rc=1 out={"ok": false, "error": "menu items must be space-separated .desktop file names"}
AFTER  /home/user/picture.png: sha256=7a2e58c73f3834ab24270d403bfe62d65c0b82a60236cb0e9a6b1869a28a805d size=79 px00=(0, 255, 0, 255) changed=False

--- Project lead menu-items relative traversal overwrites outside qube icon ---
BEFORE /home/user/.local/share/qubes-appmenus/personal/apps.icons/app.png: sha256=7a2e58c73f3834ab24270d403bfe62d65c0b82a60236cb0e9a6b1869a28a805d size=79 px00=(0, 255, 0, 255)
SetFeatureAIManaged (lead): rc=1 out={"ok": false, "error": "menu items must be space-separated .desktop file names"}
AFTER  /home/user/.local/share/qubes-appmenus/personal/apps.icons/app.png: sha256=7a2e58c73f3834ab24270d403bfe62d65c0b82a60236cb0e9a6b1869a28a805d size=79 px00=(0, 255, 0, 255) changed=False
```

A valid value in the same build, from its normal-use checks:

```text
7. valid menu-items SetFeature: rc=0 out={"ok": true, "feature": "menu-items", "value": "org.xfce.terminal.desktop"}
```

</details>

<details>
<summary>1.2.0 installed again, same two calls: both files change again</summary>

```text
================ RUN: REVERTED (unmodified v1.2.0 9bf3b7d) ================

--- Hub menu-items absolute path dom0 PNG overwrite ---
BEFORE /home/user/picture.png: sha256=7a2e58c73f3834ab24270d403bfe62d65c0b82a60236cb0e9a6b1869a28a805d size=79 px00=(0, 255, 0, 255)
SetFeatureAIManaged (hub): rc=0 out={"ok": true, "feature": "menu-items", "value": "/home/user/picture.desktop"}
AFTER  /home/user/picture.png: sha256=0a4a9cfde0c5dfe2b53e16aede061fc8e441d88f1b80575aa1a112d737b88d19 size=86 px00=(255, 0, 0, 255) changed=True

--- Project lead menu-items relative traversal overwrites outside qube icon ---
BEFORE /home/user/.local/share/qubes-appmenus/personal/apps.icons/app.png: sha256=7a2e58c73f3834ab24270d403bfe62d65c0b82a60236cb0e9a6b1869a28a805d size=79 px00=(0, 255, 0, 255)
SetFeatureAIManaged (lead): rc=0 out={"ok": true, "feature": "menu-items", "value": "../../personal/apps.icons/app.desktop"}
AFTER  /home/user/.local/share/qubes-appmenus/personal/apps.icons/app.png: sha256=0a4a9cfde0c5dfe2b53e16aede061fc8e441d88f1b80575aa1a112d737b88d19 size=86 px00=(255, 0, 0, 255) changed=True
```

</details>

Models used: finding by Gemini 4 Neon and Claude Fable 5.2, verification by Gemini 4 Neon, prototype by Gemini 4 Neon, review by Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Fable 5.2 and Claude Opus 5.5.
Written with AI assistance.
