# The Debian package of the Qubes GNOME Software plugin is marked architecture independent but holds an x86-64 library

The package claims to fit every architecture, yet the library inside it is built for x86-64 only. It also depends on GNOME Software without a version, although the plugin is installed into a directory that belongs to one plugin API version. lintian reports six errors on the package. This is a low-priority packaging bug (`bug:low`) with no security impact shown: the packaging decides where the plugin works, not what a qube can reach. The bug was not sent upstream, and a search found no report of it.

A second claim did not hold. The first run concluded that on Debian 13 the plugin never quits GNOME Software when its window is closed. The second run refuted this: with the plugin installed, closing the visible window ends GNOME Software on Debian 13 too. The first test had probably sent its close request to a 1x1 window instead of the main one. The second run saw exactly that when it repeated the test.

The plugin belongs to the development branch of Qubes OS. None of the nine R4.3 repository indices checked on 14 December 2026 had it.

## Setup

| What ran | Where | KSM | Versions |
|---|---|---|---|
| Package builds, both runs | Debian trixie containers | not applicable | plugin `main` (`13c83e04`), GNOME Software 48.3-2, lintian 2.122.0+deb13u1 |
| Build for Fedora, first run | Fedora 44 container | not applicable | GNOME Software 50.4 |
| GNOME Software with the plugin, first run | Qubes OS 4.3.2 in a virtual machine | on at its host | clones of `debian-13-xfce` and `fedora-44-xfce` with GNOME Software 48.3-2 and 50.4-2.fc44 |
| GNOME Software with the plugin, second run | the same system | on at its host | qubes based on `debian-13-xfce` with GNOME Software 48.3-2 |

The second run was done independently of the first, by another model. The helper behind the refuted claim probably sent its close request too early, as its section explains. No other result on this page depends on timing, and none on memory accounting.

## The package

Both runs built the package from `main` with `dpkg-buildpackage` and got the same result. These are the decisive lines of the package listing:

```text
 Package: qubes-gnome-software-plugin
 Version: 1.0.0-1
 Architecture: all
 Depends: gnome-software
-rw-r--r-- root/root     40560 2026-01-01 00:00 ./usr/lib/x86_64-linux-gnu/gnome-software/plugins-22/libgs_plugin_qubes.so
```

lintian reports these errors:

```text
E: qubes-gnome-software-plugin: arch-independent-package-contains-binary-or-object [usr/lib/x86_64-linux-gnu/gnome-software/plugins-22/libgs_plugin_qubes.so]
E: qubes-gnome-software-plugin: extended-description-is-empty
E: qubes-gnome-software-plugin: library-not-linked-against-libc [usr/lib/x86_64-linux-gnu/gnome-software/plugins-22/libgs_plugin_qubes.so]
E: qubes-gnome-software-plugin: no-copyright-file
E: qubes-gnome-software-plugin: triplet-dir-and-architecture-mismatch is for amd64 instead of all [usr/lib/x86_64-linux-gnu/]
E: qubes-gnome-software-plugin: unstripped-binary-or-object [usr/lib/x86_64-linux-gnu/gnome-software/plugins-22/libgs_plugin_qubes.so]
```

The directory name carries the plugin API version of the GNOME Software the plugin was built against. It is `plugins-22` with GNOME Software 48.3 on Debian 13 and `plugins-23` with 50.4 on Fedora 44. The package only asks for some version of `gnome-software`. After an update of GNOME Software to another plugin API, the plugin would probably stay installed in a directory that is no longer read. No run tried such an update.

The source of both fields is [`debian/control`](https://github.com/QubesOS/qubes-gnome-software-plugin/blob/13c83e04b0a82e1ecc6a4e51b201465aa9b1cea0/debian/control).

## Where the plugin is shipped

On 14 December 2026 the second run found no package with `gnome-software` in its name in nine repository indices for R4.3. These were the stable, testing and security-testing indices for Debian 13 and Debian 12, and the three for Fedora 44. The first run had checked three of them earlier that day. Of the example configurations in qubes-builderv2, only the one for the development branch lists the plugin, in [line 159 of `example-configs/qubes-os-main.yml`](https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/example-configs/qubes-os-main.yml#L159) at `12fc331b`. That was read in the source, and no log here records it.

## The refuted claim: quitting when the window closes

The plugin connects the `hide` signal of the first GNOME Software window to a handler that quits the application. The pull request [QubesOS/qubes-manager#460](https://github.com/QubesOS/qubes-manager/pull/460), open on 14 December 2026, starts GNOME Software in a template and waits for it to end. It relies on this behavior.

The first run started GNOME Software in a clone of the Debian 13 Xfce template and used a helper to close its window. The helper reported a closed window after 5 seconds, and GNOME Software kept running. The excerpt of its log shows GNOME Software loading the plugin, but no message from the close handler. From this the first run concluded that the handler was never connected on Debian 13.

In its test with three conditions, the second run polled the windows before it closed one. At the first poll both windows of GNOME Software were unmapped and 1x1 pixels in size. At the next poll the main window was mapped at 1050x600 pixels:

```text
poll_1: cand win=0x200002 label=gnome-software/gnome-software geom=1x1 map_state=0
cand win=0x200004 label=gnome-software/gnome-software geom=1x1 map_state=0
real_windows_closed: 0
poll_2: cand win=0x200002 label=gnome-software/gnome-software geom=1x1 map_state=0
cand win=0x200004 label=gnome-software/gnome-software geom=1050x600 map_state=2
```

The helper of the first run (`scripts/closewin.py`) sends its request to every top-level window whose class contains "oftware". It doesn't check whether the window is mapped. In another test, the second run repeated that selection with a helper of its own. After 15 seconds the only window it found was a 1x1 one, the request went there, and GNOME Software kept running. The main window was listed afterwards. When another tool closed it, GNOME Software exited. The log of the first run records the 5 seconds and the running process but not the windows, so the first run probably hit the same 1x1 window.

The second run then sent its close request to the visible window, 1050x600 pixels, in three conditions with the unchanged plugin:

| Condition | After the close request | Plugin message |
|---|---|---|
| plugin installed | GNOME Software exited | `GsPluginQubes Window closed! Exiting Gnome Software` |
| plugin moved away | still running | none |
| plugin put back | GNOME Software exited | `GsPluginQubes Window closed! Exiting Gnome Software` |

A separate build with two added log messages shows that the handler is connected when the plugin is loaded:

```text
15:33:39:949 GsPluginQubes DIAG connecting hide on window=0x597713fa6ad0 type=GsShell
```

So the handler works on Debian 13 with GNOME Software 48.3, and these runs found nothing that affects the pull request.

On Fedora 44 the first run saw the handler fire as well: the plugin logged its exit message about 96 seconds after it was loaded. The helper reached its 60th and last poll, and the log doesn't show whether it found a window or what hid it.

## Related reports

On 14 December 2026, a GitHub search found no report of the packaging problem in the Qubes issue tracker or repositories ([`logs/issue-search-2026-12-14.log`](logs/issue-search-2026-12-14.log)).

## Not tested

- A package built by the Qubes builder. Both runs used `dpkg-buildpackage` in a container. The second run built the plugin with meson inside the qube for its window tests.
- An update of GNOME Software across plugin API versions.
- The `debian-13` template, which ships GNOME Software 48.3-2, and the `fedora-44-gnome` template. The runs used clones of the Xfce templates with GNOME Software installed from the distribution.
- The pull request for Qube Manager from end to end.

## Names in the logs

The test qubes had unique names on a test system that other tests share. The logs show them with the prefix `test-` for the first run and `check-` for the second.

| Name in the logs | Role |
|---|---|
| `test-fp-d13`, `test-fp-f44g` | template clones of the first run, Debian 13 and Fedora 44 |
| `check-gs` | qube of the second run for the instrumented build |
| `check-gsab` | qube of the second run for the three conditions |

In file names, a short tag reads `tst` now (`tstv` in the second run). Host names and work directories were replaced in the same way. Nothing else was changed. The log with the repository indices leaves out its last two sections, which searched the records of this audit.

## Files

- [`logs/first-pass/`](logs/first-pass/): the Debian build log, the contents of the built package, the lintian output, the Fedora build log, and the package lists of three R4.3 repository indices.
- [`logs/second-pass/container-build-and-lintian.log`](logs/second-pass/container-build-and-lintian.log): build and lintian in the container of the second run.
- [`logs/second-pass/repository-metadata.log`](logs/second-pass/repository-metadata.log): the nine repository indices and the upstream commits.
- [`logs/second-pass/instrumented-run.log`](logs/second-pass/instrumented-run.log): the window list, the close helper of the second run and the build with the two added log messages. Like the helper of the first run, that one doesn't check whether a window is mapped.
- [`logs/second-pass/visible-window-close.log`](logs/second-pass/visible-window-close.log): the close request to the visible window and its outcome in each of the three conditions.
- [`logs/issue-search-2026-12-14.log`](logs/issue-search-2026-12-14.log): the search for existing reports.
- [`scripts/closewin.py`](scripts/closewin.py): the helper of the first run.
- The GNOME Software steps of the first run are step 8 in [`test-fp-d13.log`](../QubesOS__templates__flatpak-and-gnome-software/logs/test-fp-d13.log) and [`test-fp-f44g.log`](../QubesOS__templates__flatpak-and-gnome-software/logs/test-fp-f44g.log).

Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon, Claude Fable 5.2 and Claude Fable 5.1, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2, revision by Claude Fable 5.1 and Claude Opus 5.5.

Written with AI assistance.
