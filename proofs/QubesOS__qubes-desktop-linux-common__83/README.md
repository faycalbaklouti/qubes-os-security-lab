# qubes-desktop-linux-common#83: with the PR, qubesd no longer updated the menus of auto-cleanup disposables

When an unnamed or a preloaded disposable started, qubesd updated its app menus twice and removed them once, although such a disposable never gets menu entries. With the pull request, qubesd only removed them. A named disposable got the same two updates and one removal with both builds. Both builds ran as RPMs in dom0 of a bare-metal Qubes OS 4.3.2 system. The raw log is [`raw/run-d83.log`](raw/run-d83.log).

Pull request: [QubesOS/qubes-desktop-linux-common#83](https://github.com/QubesOS/qubes-desktop-linux-common/pull/83), open on 18 December 2026. This page covers head `9428ee94`. The pull request now has head `2bd6048f`, with the fix and its unit test in two commits. That branch has its own record: [QubesOS__qubes-desktop-linux-common__83-revision](../QubesOS__qubes-desktop-linux-common__83-revision/README.md).

## Result

For each case the qubesd journal lines `Updating appmenus for '<name>'` and `Removing appmenus for '<name>'` were counted.

| Case | main `992d022c` | PR head `9428ee94` |
|---|---|---|
| unnamed disposable (start, run, stop) | 2 updates + 1 removal | 1 removal |
| preloaded disposable, until it runs | 2 updates + 1 removal | 1 removal |
| named disposable (regression): create, start, stop, remove | 2 updates + 1 removal | 2 updates + 1 removal |

The unnamed disposable on `main`, then with the PR, from `raw/run-d83.log`:

```text
[11:33:28] [before] ran in disp3439; qubesd appmenus log lines for it:
      INFO: Updating appmenus for 'disp3439' in 'dom0'
      INFO: Updating appmenus for 'disp3439' in 'dom0'
      INFO: Removing appmenus for 'disp3439' in 'dom0'
[11:33:28] [before] count: 3
[...]
[11:34:25] [after] ran in disp5617; qubesd appmenus log lines for it:
      INFO: Removing appmenus for 'disp5617' in 'dom0'
[11:34:25] [after] count: 1
```

In both runs the command in the unnamed disposable ran, the preloaded disposable was removed after `preload-dispvm-max` was unset, and the dom0 menu files of the disposable templates stayed in `~/.local/share/applications`.

## How the test was run

The test's disposable template has the menu-items `qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop`. The three cases were:

1. Unnamed disposable: `qvm-run -p --dispvm=<disposable template> -- hostname`.
2. Preloaded disposable: `qvm-features <disposable template> preload-dispvm-max 1`, then waiting until it runs.
3. Named disposable: `qvm-create --class DispVM`, then start, stop and remove.

Both builds are RPMs of qubes-desktop-linux-common and qubes-menus: `main` `992d022c` (the merge base) before, and the PR head after. Each was installed in dom0 with the stock qubes-core-dom0 4.3.53, and qubesd was restarted after each install so it loads the appmenus extension. The run was on 2026-12-12 at 11:33-11:35 UTC.

Restore: signed 4.3.1 packages reinstalled, `rpm -V qubes-desktop-linux-common qubes-menus` clean, qubesd restarted, test disposables gone.

## What was tested

- PR head `9428ee94454517e6479777f2d3780efd2c2e42fa`, base `main`. On 12 December the pull request had one commit and the title "perf(appmenus): skip menu updates for auto-cleanup disposables".

## Environment

- Bare-metal Qubes OS 4.3.2 test machine: Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, 32 GiB.
- dom0 stock qubes-core-dom0-4.3.53-1.fc41, python3-qubesadmin/qubes-core-admin-client 4.3.36, qubes-core-qrexec-dom0 4.3.15.
- Test qubes based on fedora-44-xfce.
- KSM was off in dom0. No result here is a timing or memory figure.

## Not covered

- The app menu was not opened on screen (no screenshot). The PR only skips updates for auto-cleanup disposables, which never get menu entries, and the menu files of the disposable templates were checked on disk.
- Time saved per disposable start was not measured.

## Files

- [`raw/run-d83.log`](raw/run-d83.log): the whole run, with the counts for each case.
- [`traces.md`](traces.md) and [`traces/`](traces/): the build, the setup with versions and stock file hashes, the two runs and the restore, in folded blocks and as files.
- [`tested-paragraph.md`](tested-paragraph.md): the summary written for the pull request.

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
