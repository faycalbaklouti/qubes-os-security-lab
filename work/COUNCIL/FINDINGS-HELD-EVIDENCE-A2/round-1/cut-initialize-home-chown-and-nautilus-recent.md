# initialize_home follows symlinks when it fixes ownership, and Nautilus Recent passes encoded paths

Both qubes-core-agent-linux bugs remain in the tracker as `bug:low`. Neither showed a security impact or was sent upstream.

1. When a template switch changes the UID or GID of the user, `initialize_home` fixes the owner of the files in `/rw/home/<user>` at boot, as root. Without `-h`, both ownership calls change the owner of the symlink target.
2. In Recent, the Nautilus actions for copying or moving files to another qube or opening them in a disposable strip `file://` from the URI. They don't decode it, so a file named `My Report 2026.pdf` reaches them as `My%20Report%202026.pdf`.

The first bug matters only if the template switch changes the UID or GID and the qube lacks passwordless root. Qubes-built templates all use 1000, and default qubes have passwordless root. The second is a functional bug limited to GNOME templates.

## Result

The bare-metal test ran `initialize_home` on a temporary home directory instead of switching templates. The directory belonged to UID 1002 and contained a symlink to a root-owned file (0:0). The function changed the directory owner to UID 1000.

| Owner after the run | Shipped `init/functions` | With the patch |
|---|---|---|
| Symlink target | 1000:1000, changed | 0:0, unchanged |
| Symlink | 1002:1002, unchanged | 1000:1000, changed |

From [`logs/live-baremetal-output.txt`](logs/live-baremetal-output.txt):

```text
[pre-f04] outside_uid:gid=1000:1000 symlink_lstat=1002:1002
[post-f04] outside_uid:gid=0:0 symlink_lstat=1000:1000
[pre-f04] target_uri[7:] -> '/home/user/My%20Report%202026.pdf'
[post-f04] Gio.File.new_for_uri().get_path() -> '/home/user/My Report 2026.pdf'
```

The last two lines compare prefix removal and decoding on one sample URI, not a Nautilus run. The source below shows that the actions strip the prefix. The [test script](scripts/test_homemig_and_nautilus.py) gave the same results outside Qubes ([`logs/harness-output.txt`](logs/harness-output.txt)).

## The verifier's view

The verifier reviewed the source without rerunning the tests:

- The ownership part needs both conditions above. 
- The Nautilus bug affects only Recent on GNOME templates. Another contributor's open [qubes-core-agent-linux#684][684] also changes the disposable action.
- The two problems shouldn't share one patch. Adding `-h` to both ownership calls would be a small hardening.

## State on main

Both are unchanged on `main` (`573c5c05`, 16 December). The two ownership calls in `initialize_home` still lack `-h` ([lines 278 and 283][fn]). The [copy][copy], [move][move] and [disposable][dvm] actions still cut the URI.

## Setup

- 12 December: Qubes OS 4.3.2 on bare metal with KSM off (`ksm_run: 0` in the log), Xen 4.19.6 and dom0 kernel `6.18.66-2.qubes`.
- A throwaway qube on `fedora-44-xfce` with `qubes-core-agent-4.3.48-1.fc44`, removed after the run. The test ran as root with the shipped `/usr/lib/qubes/init/functions` and a patched copy.

No result here depends on timing or memory accounting.

## The patch

The patch adds `-h` to both ownership calls, so they leave symlinks alone, and makes `xargs` skip an empty list. In the three Nautilus actions it decodes the URI with GIO, and in the disposable action it passes `--` before the file name. 

## Not tested

- A real template switch that changes the UID or GID.
- The Nautilus actions in a GNOME qube.

## Files

- [`logs/live-baremetal-output.txt`](logs/live-baremetal-output.txt): the bare-metal run. The section "LIVE FINDING 04" is this record. Sections 01 to 03 belong to three other findings of the same audit, recorded on the [coverage page][coverage].
- [`logs/harness-output.txt`](logs/harness-output.txt): the same checks run outside Qubes.
- [`scripts/test_homemig_and_nautilus.py`](scripts/test_homemig_and_nautilus.py): the test script run outside Qubes. The bare-metal run used the audit's own runner, which drives the other three findings too and is kept in the [working data][work].
- [`0001-init-nautilus-no-deref-chown-and-decode-recent-uris.patch`](0001-init-nautilus-no-deref-chown-and-decode-recent-uris.patch): the patch.

The host name in the log is replaced with `<bare-metal-host>`.

[684]: https://github.com/QubesOS/qubes-core-agent-linux/pull/684
[fn]: https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/init/functions#L278-L283
[copy]: https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubes-rpc/nautilus/qvm_copy_nautilus.py#L73
[move]: https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubes-rpc/nautilus/qvm_move_nautilus.py#L73
[dvm]: https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubes-rpc/nautilus/qvm_dvm_nautilus.py#L84
[coverage]: ../../docs/uncovered-territories-coverage-2026-12-12.md
[work]: ../../work/README.md

Models used: finding, runs and patch by Gemini 4 Carbon. Source review by Claude Opus 5.5. Text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
