# Policy and screenshot-service checks behind arkenoi/qubes-win-idd-driver#10

These logs check the dom0 policy of the testbed with the real Qubes qrexec policy parser, and its window screenshot script with real X tools under Xvfb. They did not run in dom0. Before the fix, the management qube could set the `win-idd-testbed` tag on `vault` and `sys-net`, set other tags on `vault` and on a new qube, and read the tags of `vault`. Asked for the windows of qube `user`, the screenshot script on `main` returned a dom0 terminal window. The second version of the fix passed every check.

Two records cover the live tests on bare-metal Qubes OS 4.3.2. [arkenoi__qubes-win-idd-driver__11](../arkenoi__qubes-win-idd-driver__11/README.md) tested the first PR head, and [arkenoi__qubes-win-idd-driver__11-r2](../arkenoi__qubes-win-idd-driver__11-r2/README.md) the reworked branch that the issue now links.

## Policy parser

Each file set used the same expected allow and deny results ([`t01-real-qrexec-parser.log`](t01-real-qrexec-parser.log)):

| Files evaluated | Unexpected results |
|---|---|
| script 12 before the fix | 5 |
| script 12, first version of the fix | 3 |
| script 12, second version | 0 |
| policy file 10 before the fix | 5 |
| policy file 10, second version | 0 |
| policy file 10 before the fix with script 12, first version | 5 |
| policy file 10 and script 12, second version | 0 |

Before the fix, all 5 calls listed above were allowed unexpectedly. The first version denied 3 legitimate calls: listing the tags of a testbed qube and of the qube the management qube created, and removing the tag of a testbed qube. The second version denied the five calls and allowed every legitimate one. The legitimate calls are tagging the qube it created, listing tags, removing the tag of a testbed qube, a shell in a testbed qube, and setting one of its properties.

## Screenshot script under Xvfb

[`t02-real-xvfb.log`](t02-real-xvfb.log) opens a dom0 window and a guest window, then asks the service for the windows of each qube:

| Request | `main` `6fc67415` | Fix, second version |
|---|---|---|
| `local.WinWindowShot+win11-test` | the guest window, matched by `_QUBES_VMNAME` | the same |
| `local.WinWindowShot+user` | `rc=0`, the dom0 window `user@dom0: ~/secrets - Terminal`, matched by `title-fallback(no _QUBES_VMNAME)` | `rc=1`, `no window found for 'user'.` |

## Files

- [`t01-real-qrexec-parser.log`](t01-real-qrexec-parser.log), 8098 bytes.
- [`t02-real-xvfb.log`](t02-real-xvfb.log), 1221 bytes.

Only host names, addresses and instance IDs would be replaced for publication.

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.

Written with AI assistance.
