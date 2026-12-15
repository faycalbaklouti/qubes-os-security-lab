# qubes-mcp 1.2.0: a menu entry with a path makes dom0 re-tint PNG files

The hub can make dom0 re-tint a PNG file by setting the menu-entry list of a qube it operates to a path. This was shown on two bare-metal Qubes OS 4.3.2 systems with a test image in the dom0 user's home directory. On the second system a project lead did the same with a relative path and changed a menu icon of a qube outside AI space. The attacker is a compromised hub agent or project-lead agent, and it controls only the requests it sends to dom0. The boundary is the edge of AI space: qubes-mcp allows this feature on the premise that it "changes nothing outside the qube itself". Both files were existing PNG files that the dom0 user may write. Their hashes, sizes and top left pixels changed, and the pixel went from green to red.

The advisory is [03-LOW in the community folder](../../advisories/04-community-projects/03-LOW-qubes-mcp-menu-items-dom0-png-retint.md). It links the passage of the project that sets this boundary, and it has the limits, the self-check and the fix state.

```text
project   alex-schose/qubes-mcp, tag v1.2.0
commit    9bf3b7df5118df678fe6c02333120580f17542f5
```

## Setup

Both systems ran Qubes OS 4.3.2 on bare metal. KSM (Linux memory deduplication) was off in dom0 on both.

| | First system | Second system |
|---|---|---|
| dom0 kernel | 6.18.66-2.qubes.fc41 | 6.18.64-1.qubes.fc41 |
| Xen | 4.19.6 | 4.19.6 |
| qubes-core-dom0 | 4.3.53-1.fc41 | 4.3.53-1.fc41 |
| qubes-desktop-linux-common | 4.3.1-1.fc41 | 4.3.1-1.fc41 |
| qubes-core-qrexec-dom0 | 4.3.15-1.fc41 | 4.3.15-1.fc41 |

qubes-mcp was installed with its own installer, and `qmcp check` ended GREEN. The logs record the package versions, not the repository they came from.

The two PNG files were small green test images that the run had placed: one in the dom0 user's home directory, one in the icon directory of a qube outside AI space.

## What the runs did

The script that drove the requests was not kept, so the logs name each request and its result but not the command line.

1. In dom0: record the hash, the size and the top left pixel of the PNG.
2. From the hub: set `menu-items` on a managed qube to an absolute path, through `qmcp.SetFeatureAIManaged`.
3. In dom0: record the same three values again.
4. On the second system only: the same from a project lead, with a relative path into the icon directory of the outside qube.

Each system ran this three times: on unmodified 1.2.0, with the first patch set installed, and with unmodified 1.2.0 installed again. The first patch set is the tested change of this folder together with the four others of the audit.

## Result

| Request | qubes-mcp 1.2.0 | With the first patch set | 1.2.0 again |
|---|---|---|---|
| Hub, absolute path, both systems | accepted, PNG changed from green to red | refused, rc=1, PNG unchanged | as on 1.2.0 |
| Lead, relative path, second system | accepted, icon of the outside qube changed from green to red | refused, rc=1, icon unchanged | as on 1.2.0 |
| Hub, a plain `.desktop` name | not run | accepted, rc=0 | not run |

The lines from the second system, on 1.2.0. The line with `[...]` stands for two lines left out:

```text
BEFORE /home/user/victim.png: sha256=7a2e58c73f3834ab24270d403bfe62d65c0b82a60236cb0e9a6b1869a28a805d size=79 px00=(0, 255, 0, 255)
SetFeatureAIManaged (hub): rc=0 out={"ok": true, "feature": "menu-items", "value": "/home/user/victim.desktop"}
AFTER  /home/user/victim.png: sha256=0a4a9cfde0c5dfe2b53e16aede061fc8e441d88f1b80575aa1a112d737b88d19 size=86 px00=(255, 0, 0, 255) changed=True
[...]
BEFORE /home/user/.local/share/qubes-appmenus/outside-qube/apps.icons/icon.png: sha256=7a2e58c73f3834ab24270d403bfe62d65c0b82a60236cb0e9a6b1869a28a805d size=79 px00=(0, 255, 0, 255)
SetFeatureAIManaged (lead): rc=0 out={"ok": true, "feature": "menu-items", "value": "../../outside-qube/apps.icons/icon.desktop"}
AFTER  /home/user/.local/share/qubes-appmenus/outside-qube/apps.icons/icon.png: sha256=0a4a9cfde0c5dfe2b53e16aede061fc8e441d88f1b80575aa1a112d737b88d19 size=86 px00=(255, 0, 0, 255) changed=True
```

The offline harness test sends three path values, for both menu features, to the dom0 library of qubes-mcp. It uses the fake of Qubes OS that the project keeps for its own tests. On 1.2.0 the service accepts the first path value from the lead and from the hub, and two of the three tests fail at that point. After the change it refuses all three values for both features, and the three tests pass. On 1.2.0 again two fail. The outputs in `harness/` don't name the tree of the run after the change. The second pass repeated the three runs with the first patch set as that tree and got the same result.

## How the file gets changed

This part is read from the source of `qubes-desktop-linux-common`, not from the logs. A change of `menu-items` makes Qubes OS run `qvm-appmenus --update --force` for that qube, as the dom0 user. The tool turns each entry into a PNG name and joins it onto the qube's icon directories without rejecting a `/`. For an absolute path, or one that climbs out with `../../`, the source and the destination are then the same existing file. The tool writes that file back in the qube's label color.

Those are the two path shapes that were tested. [Advisory 21](../../advisories/02-outside-threat-model-worth-fixing/21-LOW-dom0-appicons-path-traversal.md) covers the Qubes OS side and notes that a path with a single `../` can write a re-tinted copy of a template icon into another directory. The test record of the change proposed there is [QubesOS__qubes-desktop-linux-common__84](../QubesOS__qubes-desktop-linux-common__84/README.md).

## Regression checks

With the first patch set installed, nine normal-use checks ran on both systems and passed. One of them sets a valid menu entry, `org.xfce.terminal.desktop`, which the service accepted. They are at the end of the two full "after" logs.

The 1874 unit tests of the project pass on the unmodified tree and with all five test changes of this audit applied. The tested change of this folder also replaces the dummy feature values of three existing tests with a valid entry name, because the service now checks the value. The logs are in the audit-runs folder.

## Not tested

- `default-menu-items` with a path on 1.2.0, live or in the harness. The code of the service treats both features the same way.
- Other path shapes, files that are not PNG images, and files that the dom0 user may not write.
- How the menu shows a changed icon. The tests looked at the files only.
- The change proposed on the Qubes OS side, together with qubes-mcp.
- The tested change on its own. It applies alone to 1.2.0, but the runs used it as part of the first patch set.

## Names in the logs

The runs were on test systems that other tests share, and the test qubes and test files had lab-specific names there. The logs here use role names. The [README of the audit-runs folder](../alex-schose__qubes-mcp__audit-runs/README.md#what-the-copy-step-changed) lists every change that the copy step made.

| Name | Role |
|---|---|
| `mcp-hub` | the hub |
| `outside-qube` | a qube outside AI space |
| `victim.png`, `icon.png` | the two test images |

## Files

Each file in `logs/` is cut from a full run log in the [audit-runs folder](../alex-schose__qubes-mcp__audit-runs/README.md).

| Excerpt | Cut from | Lines |
|---|---|---|
| `logs/host-a-before.txt` | `host-a/04-before.txt` | 1-2, 19-23 |
| `logs/host-a-after.txt` | `host-a/05-after-and-normal-use.txt` | 1-3, 16-20 |
| `logs/host-a-reverted.txt` | `host-a/06-reverted.txt` | 1-3, 20-24 |
| `logs/host-b-before.txt` | `host-b/02-before.txt` | 1-2, 19-28 |
| `logs/host-b-after.txt` | `host-b/03-after-first-patch-set-and-normal-use.txt` | 1-3, 16-25 |
| `logs/host-b-reverted.txt` | `host-b/05-reverted.txt` | 1-3, 20-29 |

To check an excerpt, print the listed lines of the full log and compare, in this folder:

```sh
sed -n '1,2p;19,23p' ../alex-schose__qubes-mcp__audit-runs/host-a/04-before.txt | cmp - logs/host-a-before.txt
```

- `harness/test_poc_menu_items.py` and the three `harness-*.txt` outputs: the offline test.
- `patch-tested/tested-change.diff`: the change of this finding, one of the five in the first patch set. It was written for the test and is not reviewed by the project.

Models used: finding by Gemini 4 Neon and Claude Fable 5.2, verification and tested patch by Gemini 4 Neon, review by Claude Opus 5.5, unit-test runs by Claude Fable 5.2, text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
