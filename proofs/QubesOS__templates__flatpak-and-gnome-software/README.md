# Flatpak in Debian 13 and Fedora 44 templates: what was checked

Flatpak could add Flathub only through the Qubes updates proxy, in clones of both the Debian 13 and the Fedora 44 Xfce template. Without the proxy, the name of the server didn't resolve. Flatpak refused a repository with a missing or unknown signature. In the Debian clone, dom0 added the menu entry of a plain Flatpak application and left out one with hostile values. These checks found no security issue.

Two low-priority bugs came out of this work, and each has its own record: [the Debian package of the GNOME Software plugin](../QubesOS__qubes-gnome-software-plugin__debian-package-and-quit-on-close/README.md) and [a menu update that stops on invalid UTF-8](../QubesOS__qubes-desktop-linux-common__appmenus-invalid-utf8/README.md).

## Setup

All runs used one Qubes OS 4.3.2 system that runs in a virtual machine, on 14 December 2026. KSM was on at the host of that virtual machine. No result on this page depends on memory accounting, and only the timeout in the Fedora `StartApp` row below depends on timing.

| Clone of | Flatpak | GNOME Software |
|---|---|---|
| `debian-13-xfce` | 1.16.6-1~deb13u4 | 48.3-2 |
| `fedora-44-xfce` | 1.18.6-1.fc44 | 50.4-2.fc44 |

Two small test applications were built for the runs and put into three local repositories: one signed with a key the test imports, one signed with another key, and one without signatures. The first application is plain. The desktop entry of the second holds hostile values: shell syntax in its name, an absolute icon path, a window class with `../` in it, and Qubes keywords in its comment and categories.

## Results

| Check | Debian 13 clone | Fedora 44 clone |
|---|---|---|
| Add Flathub without the proxy | fails, "Could not resolve hostname" | the same |
| Add Flathub with `all_proxy=http://127.0.0.1:8082/` | works | works |
| HTTPS request to Flathub that bypasses the proxy | no name resolution, status 000 | the same |
| Settings of the Flathub remote | `gpg-verify=true`, `gpg-verify-summary=true` | the same |
| Repository signed with a key that was not imported | refused, "public key not found" | the same |
| Repository without signatures | refused, "no summary signatures found" | the same |
| Repository signed with the imported key | both applications install | the same |
| What the template sends for the two applications | both entries, each start command replaced by `qubes-desktop-run` | the same |
| Start of the plain application through `qubes.StartApp` in an app qube | `flatpak run` started and stopped at the missing runtime | the call timed out before the qube answered |

On Fedora the request that bypasses the proxy was repeated after a default route was added, with the same result. The Debian log records the second request but gives no result for it.

The updates proxy also answered a request for `https://www.example.org/` with status 200 in both clones, so it isn't limited to package repositories. Flatpak doesn't change that.

## The dom0 side

The two main logs don't show which entries dom0 created. Their checks looked at a directory that doesn't exist on this release, and `qvm-sync-appmenus` refused to run as root. Two later runs on the Debian clone show the dom0 side.

After a menu update started from dom0, the menu directory of the clone holds the entry of the plain application. The entry with the hostile values is not there:

```text
-rw-rw-r-- 1 user user  425 13:45:27 org.tst.Probe1.desktop
-rw-rw-r-- 1 user user  341 13:48:01 tst-badbytes.desktop
-rw-rw-r-- 1 user user  385 13:48:06 tst-goodnew.desktop
```

The other two files belong to the test for the second bug named above. This log doesn't show why dom0 left out the entry with the hostile values. In a [separate test](../QubesOS__qubes-desktop-linux-common__appmenus-invalid-utf8/logs/second-pass/status-and-hostile-values.log), dom0 rejected another entry with hostile values because its name failed the filter.

The icon of the plain application reaches dom0 as well. With the entry and the icon removed first, each of the two update paths created them again: the update started from dom0, and the one that the template starts after a package install. The log shows the icon file and the `Icon` line of the new entry ([`logs/icon-test.log`](logs/icon-test.log)).

## When a Flatpak application reaches the menu

No file of qubes-core-agent-linux at `release4.3` mentions Flatpak. A template starts a menu update through `qubes.PostInstall`, which a [dpkg trigger][dpkg-trigger] on Debian and a [DNF5 action][dnf-hook] on Fedora run after package transactions, or the user starts one by hand. So an application installed with Flatpak probably appears in the dom0 menu only after the next package operation or a manual refresh. That conclusion comes from the source. The live check right after the install looked at a dom0 directory that doesn't exist on this release, so no run showed it.

[dpkg-trigger]: https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/debian/qubes-core-agent.postinst#L218-L221
[dnf-hook]: https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/package-managers/qubes-post-update.actions#L4

## Not covered

- Neither run showed a Flatpak application starting. The two test applications were installed without a runtime. In the Debian app qube the start stopped at the missing runtime. In the Fedora one the call timed out, so that log doesn't show whether the application started.
- Installing from Flathub. The runs added the remote and listed its applications.
- Installing through the GNOME Software window.
- The dom0 side for the Fedora clone.
- The full content of the entry that dom0 wrote for the plain application, such as its start command. The logs show the file and its `Icon` line only.
- The `debian-13` template, which ships GNOME Software. The runs used clones of the Xfce templates.
- A generic icon in dom0. The summary of the first run says that dom0 twice kept the generic icon of an entry whose first icon fetch had failed. No log shows this, so this record doesn't claim it.

## Names in the logs

The test qubes had unique names on a test system that other tests share. The logs show them with the prefix `test-`.

| Name in the logs | Role |
|---|---|
| `test-fp-d13`, `test-fp-f44g` | clones of the Debian 13 and the Fedora 44 Xfce template |
| `test-fp-d13-app`, `test-fp-f44g-app` | app qubes based on the clones |
| `org.tst.Probe1`, `org.tst.Probe2` | the plain test application and the one with the hostile values |

In the names of test files and applications, a short tag reads `tst` now. Host names and work directories were replaced in the same way. Nothing else was changed.

## Files

- [`logs/test-fp-d13.log`](logs/test-fp-d13.log), [`logs/test-fp-f44g.log`](logs/test-fp-f44g.log): the runs in the two clones. Step 8 of each belongs to the record of the GNOME Software plugin.
- [`logs/icon-test.log`](logs/icon-test.log): the icon through both update paths.
- [`followup-d13.log`](../QubesOS__qubes-desktop-linux-common__appmenus-invalid-utf8/logs/first-pass/followup-d13.log) in the record of the second bug: the listing above, and the icon service called directly.
- [`scripts/flatpak_tst.py`](scripts/flatpak_tst.py): the script that drove the runs.

Models used: tests by Claude Opus 5.5, verification by Gemini 4 Neon, Claude Fable 5.2 and Claude Fable 5.1, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2, revision by Claude Fable 5.1 and Claude Opus 5.5.

Written with AI assistance.
