# qubes-desktop-linux-manager#363: with the PR, the updater no longer stops at an infinite progress value

When a template's update reports an infinite progress value, the stock 4.3 updater GUI stops reading the results of that update. That template's row stays at 10% with no result icon even after the update finishes. With the pull request the row finishes with its result icon. Both builds ran as dom0 RPMs on bare-metal Qubes OS 4.3.2. The raw output is in [`t363b.log`](t363b.log) and [`updater-gui-stderr.txt`](updater-gui-stderr.txt).

Pull request: [QubesOS/qubes-desktop-linux-manager#363](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/363), merged by marmarek on 17 December 2026. This page covers an earlier head, `931a8ba17616` (one commit). The merged head is `3b77f21f`: a later revision with the one-line fix and its test in two commits. That revision was tested in [QubesOS__qubes-desktop-linux-manager__363-r2](../QubesOS__qubes-desktop-linux-manager__363-r2/README.md) and [QubesOS__qubes-desktop-linux-manager__363-r3](../QubesOS__qubes-desktop-linux-manager__363-r3/README.md).

## Result

In one GUI run, template A reports 10, inf, 50, 100 as progress and template B reports 25, 50, 75, 100.

| | official `4.3.26-1` RPM | `4.3.26` + PR RPM |
|---|---|---|
| GUI stderr | a traceback (below) | only `Terminated` (below) |
| row of template A after 45 s | stuck at 10%, no result icon | finished, result icon |
| row of template B | finished | finished |

The GUI stderr of both builds, from `updater-gui-stderr.txt`. With the PR, the only line is `Terminated`, from the test's `kill`:

```text
==> 363-stock-gui.log <==
Exception in thread Thread-2 (read_stderrs):
[...]
    progress = int(float(info))
OverflowError: cannot convert float infinity to integer
Terminated
==> 363-bpdlm363-gui.log <==
Terminated
```

The official 4.3.26-1 RPM after 45 s: the row of template A is stuck at 10% with no result icon.

![Official 4.3.26-1: the first row stays at 10% with no result icon](363-stock-progress.png)

The same run with the PR: both rows show their result icon.

![With the PR: both rows show their result icon](363-bpdlm363-progress.png)

On 4.3 the dialog itself still reaches "Update finished" with **Next** enabled. The PR body of that time described the `main` updater, where the page stays on "Update in progress". That part was not run here.

## How the test was run

1. The two templates are throwaway clones of fedora-44-xfce with no network. A `sitecustomize.py` hook prints the lines of `/etc/l2e-progress` on stderr when the update agent's `entrypoint.py` starts, and then exits with 100 ("no updates"). The hook is [`l2e_sitecustomize.py`](l2e_sitecustomize.py). This stands in for a broken or compromised template. dom0's `qubes-vm-update` 4.3.26 (stock), qrexec and the GUI are the real ones.
2. The GUI was started on `:0` as the desktop user with `qubes-update-gui --targets <template A>,<template B> --force-update`. It was screenshotted after 45 s (full screen), then closed.
3. The `qubes-desktop-linux-manager` RPMs were built from `rpm_spec/qubes-desktop-linux-manager.spec.in` in a Fedora 41 container ([`rpmb.sh`](rpmb.sh)). The PR was backported to `v4.3.26` as commit `d400041e`, because a dom0 package built from `main` doesn't install on 4.3.
4. At the end the official RPM was restored (header SHA-256 match, `rpm -V` clean).

## Environment

- Bare-metal Qubes OS 4.3.2, `qubes-core-dom0-linux-4.3.26-1.fc41`, Xen 4.19.6, dom0 kernel `6.18.64-1.qubes.fc41`.
- KSM is off in this dom0, and no result here is a timing or memory figure.

## Not covered

- The `main` updater (asyncio based).
- A real update with network access.

## Files

- [`t363b.log`](t363b.log): the run with both builds.
- [`updater-gui-stderr.txt`](updater-gui-stderr.txt): the GUI stderr of both runs.
- [`363-stock-progress.png`](363-stock-progress.png) and [`363-bpdlm363-progress.png`](363-bpdlm363-progress.png): the full dom0 screen after 45 s.
- [`t363b.sh`](t363b.sh), [`l2e_sitecustomize.py`](l2e_sitecustomize.py) and [`rpmb.sh`](rpmb.sh): the test script, the stand-in update agent and the RPM build.
- [`trace-1-before.txt`](trace-1-before.txt), [`trace-2-after.txt`](trace-2-after.txt), [`traces.md`](traces.md) and [`tested-paragraph.md`](tested-paragraph.md): the traces as files and in folded blocks, and the summary written for the pull request.

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
