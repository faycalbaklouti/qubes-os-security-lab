# qubes-mcp: the hub or a project lead can make dom0 re-tint PNG files outside its qubes

A compromised hub or project lead in qubes-mcp 1.2.0 can make dom0 re-tint existing PNG files of the dom0 user, among them menu icons of qubes outside AI space. The attacker controls the requests that its qube sends to dom0, here the one that sets the menu entries of a qube it operates. It needs no setting beyond the install, because the policy file of qubes-mcp lets [the hub][policy-setfeature-hub] and [every project lead][policy-setfeature-lead] call this service. The boundary is the edge of AI space: the code allows this feature on the premise that it "[changes nothing outside the qube itself][code-feature-keys]". The tests showed the re-tint on two bare-metal Qubes OS 4.3.2 systems with version 4.3.1 of the Qubes OS app-menu package. Both showed a change to a test image in the dom0 user's home directory, and the second also to a menu icon of a qube outside AI space.

The effect is narrow. With an absolute path or a path that climbs out with `../../`, the two forms that were tested, dom0 re-tints an existing PNG in place. As read from the source of the tool, it writes the same picture back in the label color of the qube. The logs show the hash, the size and the top left pixel changing. The tests showed no new file, no other kind of file and no code execution. A path with a single `../` was not tried. [Advisory 21][adv21] notes that such a path can write a re-tinted copy of a template icon into another directory.

The operator can lose the original colors of PNG images and of menu icons, including the icons of qubes that the agents should never see.

Rating: low, in both audit passes and in the review.

[qubes-mcp](https://github.com/alex-schose/qubes-mcp) is a third-party project. It is not part of Qubes OS, and this page is not a Qubes Security Bulletin. The audit covered version 1.2.0, tag `v1.2.0`, commit `9bf3b7d`.

## How it happens

The service of qubes-mcp that sets features checks only the type and the length of a `menu-items` value. Qubes OS then runs its app-menu tool for that qube in dom0, as the dom0 user. For an absolute path, or one that climbs out with `../../`, the tool opens the existing PNG file at that path and writes it back in the qube's label color. The logs record the changed file. The source explains how the tool rewrites the file for these two path forms.

In a default Qubes OS install only dom0 sets this feature, so the missing path check in the tool gives a qube no way in. That check is the subject of [advisory 21][adv21] in this tracker. The missing check was reported as [QubesOS/qubes-issues#11324](https://github.com/QubesOS/qubes-issues/issues/11324), which this tracker's account closed as not planned. A change that rejects such entries is proposed in [QubesOS/qubes-desktop-linux-common#84](https://github.com/QubesOS/qubes-desktop-linux-common/pull/84).

qubes-mcp hands the feature to callers that it does not trust. That is why the same code path crosses a boundary here.

## Am I affected?

The finding was shown with qubes-mcp 1.2.0 and `qubes-desktop-linux-common-4.3.1-1.fc41` in dom0. Other versions of either were not tested. The installer prints the qubes-mcp version in its first lines (`==> preflight passed: qubes-mcp 1.2.0, ...` in the test logs), and [`qmcp version`][cli-version] prints it later. In a dom0 terminal:

```sh
rpm -q qubes-desktop-linux-common
```

On both test systems it printed `qubes-desktop-linux-common-4.3.1-1.fc41.noarch`.

To look for traces, print the two menu features of every qube in AI space. A normal value is a list of `.desktop` file names. A value that contains a `/` is not. In a dom0 terminal:

```sh
for q in $(qvm-ls --raw-list --tags ai-managed); do
    for f in menu-items default-menu-items; do
        printf '%s %s: %s\n' "$q" "$f" "$(qvm-features "$q" "$f")"
    done
done
```

Without a qube in AI space the loop prints nothing. With qubes, it prints one line per qube and feature, in this form, taken from the same loop over other qubes of a test system:

```text
debian-13-xfce menu-items: xfce4-terminal.desktop xfce-settings-manager.desktop
debian-13-xfce default-menu-items: xfce4-terminal.desktop thunar.desktop firefox-esr.desktop xfce-settings-manager.desktop
```

These commands only read state. They were run on both test systems on 14 December 2026, after the test install had been removed, and the transcripts are `host-a/08-self-check.txt` and `host-b/07-self-check.txt` in the [audit-runs folder](../../proofs/alex-schose__qubes-mcp__audit-runs/README.md). The live tests used `menu-items`. The code of the service treats `default-menu-items` the same way, but no run on 1.2.0 set a path there.

## Workaround

No configuration-only workaround was tested.

## How to check a fix

A fixed service refuses a value that contains a path and still accepts plain `.desktop` names. With the change tested in this audit, the hub got this answer and the PNG kept its hash:

```text
SetFeatureAIManaged (hub): rc=1 out={"ok": false, "error": "menu items must be space-separated .desktop file names"}
AFTER  /home/user/victim.png: sha256=7a2e58c73f3834ab24270d403bfe62d65c0b82a60236cb0e9a6b1869a28a805d size=79 px00=(0, 255, 0, 255) changed=False
```

A normal entry still worked. The line is the seventh of the nine normal-use checks, later in the same log:

```text
7. valid menu-items SetFeature: rc=0 out={"ok": true, "feature": "menu-items", "value": "org.xfce.terminal.desktop"}
```

## Fix state

On 15 December 2026 the qubes-mcp repository had no issue or pull request about this, and its `main` branch was still version 1.2.0. This audit reported it on 17 December 2026 as [alex-schose/qubes-mcp#3](https://github.com/alex-schose/qubes-mcp/issues/3), and there is no reply yet.

The audit tested one possible change, kept in the proof folder as an unreviewed diff. With it the service refused the tested path values and accepted an ordinary menu entry. The change also replaces the dummy feature values of three existing project tests with a valid entry name, because the service now checks the value. The absolute path was refused on both systems and the relative path on the second, where it was tested. Nine normal-use checks passed, and the files changed again when the change was removed. The after-runs used the first patch set, this change together with the four others of the audit. The diff applies alone to v1.2.0 but was not run alone.

The project's 1874 unit tests pass with all five test changes applied. The [audit-runs README](../../proofs/alex-schose__qubes-mcp__audit-runs/README.md) calls them the first patch set.

The proposed change on the Qubes OS side was not tested together with qubes-mcp.

## Evidence

Unmodified qubes-mcp 1.2.0 on the second test system. The hub used an absolute path. A project lead used a relative path that climbs out of the icon directory of its own qube. The path ends in the icon directory of `outside-qube`, a qube outside AI space. The tool replaces the `.desktop` ending of an entry with `.png`. The line with `[...]` stands for two lines left out:

```text
BEFORE /home/user/victim.png: sha256=7a2e58c73f3834ab24270d403bfe62d65c0b82a60236cb0e9a6b1869a28a805d size=79 px00=(0, 255, 0, 255)
SetFeatureAIManaged (hub): rc=0 out={"ok": true, "feature": "menu-items", "value": "/home/user/victim.desktop"}
AFTER  /home/user/victim.png: sha256=0a4a9cfde0c5dfe2b53e16aede061fc8e441d88f1b80575aa1a112d737b88d19 size=86 px00=(255, 0, 0, 255) changed=True
[...]
BEFORE /home/user/.local/share/qubes-appmenus/outside-qube/apps.icons/icon.png: sha256=7a2e58c73f3834ab24270d403bfe62d65c0b82a60236cb0e9a6b1869a28a805d size=79 px00=(0, 255, 0, 255)
SetFeatureAIManaged (lead): rc=0 out={"ok": true, "feature": "menu-items", "value": "../../outside-qube/apps.icons/icon.desktop"}
AFTER  /home/user/.local/share/qubes-appmenus/outside-qube/apps.icons/icon.png: sha256=0a4a9cfde0c5dfe2b53e16aede061fc8e441d88f1b80575aa1a112d737b88d19 size=86 px00=(255, 0, 0, 255) changed=True
```

`px00` is the color of the top left pixel: green before, red after. The tests looked at the files only, not at how the menu shows them.

The [proof folder](../../proofs/alex-schose__qubes-mcp__menu-items-png-retint/README.md) documents the runs on both systems, before the change, with it and after its removal. It also lists the versions and what was not tested.

[adv21]: ../02-outside-threat-model-worth-fixing/21-LOW-dom0-appicons-path-traversal.md
[code-feature-keys]: https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/services.py#L45-L48
[cli-version]: https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/cli.py#L1147
[policy-setfeature-hub]: https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/policy/30-mcp-control.policy#L572
[policy-setfeature-lead]: https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/policy/30-mcp-control.policy#L361

Models used: finding by Gemini 4 Neon and Claude Fable 5.2, verification and tested patch by Gemini 4 Neon, review by Claude Opus 5.5, unit-test and self-check runs by Claude Fable 5.2, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
