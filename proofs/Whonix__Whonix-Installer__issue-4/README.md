# Whonix-Installer: the builds and unit tests behind Whonix/Whonix-Installer#4

The Whonix installer's lazbuild cross builds and FreePascal unit tests ran outside Windows. On the upstream code, two of three unit tests fail: `EnsureExePath` used a planted binary when VirtualBox was missing, and `StreamSaveToFile` swallowed a failed write. Both patched versions pass all three. The issue is [Whonix/Whonix-Installer#4](https://github.com/Whonix/Whonix-Installer/issues/4). [The record of Whonix/Whonix-Installer#5](../Whonix__Whonix-Installer__5/README.md) has the end-to-end test on Windows 11. On 18 December 2026 the issue and the pull request were open.

## What the logs show

| Code | Unit tests | Builds, win64 and linux |
|---|---|---|
| upstream | 2 failures, exit 1 | rc=0 and rc=0 |
| `sub-f2` | 0 failures, exit 0 | rc=0 and rc=2 |
| `v2` | 0 failures, exit 0 | rc=0 and rc=0 |

`sub-f2` and `v2` are the two patched versions in the logs. The linux build of `sub-f2` failed to compile, and its win64 build worked. The unit tests are in [`Whonix-Installer-utils.log`](Whonix-Installer-utils.log), and the builds in [`Whonix-Installer-build.log`](Whonix-Installer-build.log).

Only lab host names, addresses and instance IDs were changed in the logs. Paths refer to the test machine's scratch directories.

| File | Bytes |
|---|---|
| [`Whonix-Installer-utils.log`](Whonix-Installer-utils.log) | 825 |
| [`Whonix-Installer-build.log`](Whonix-Installer-build.log) | 1304 |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
