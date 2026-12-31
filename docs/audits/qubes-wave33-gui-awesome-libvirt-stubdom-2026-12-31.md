# Wave 33: GUI, window manager, libvirt and stubdomain compositions

Wave 33 audited how the GUI, window manager, libvirt and stubdomain code fit together across 7 Qubes OS repositories. It confirmed zero QSB-eligible boundary breaks and published 26 tracker-only defensive commits, fixes and separate tests, in two self-contained proof bundles with executable verify.sh harnesses.

| Bundle | Repositories |
|---|---|
| [GUI, agent and window manager](../../proofs/qubes-defensive-gui-grantqueue-windowflags-utf8-awesome-20261231/README.md) | `qubes-gui-daemon`, `qubes-gui-agent-linux`, `qubes-desktop-linux-awesome` |
| [libvirt, stubdomain and qubesd](../../proofs/qubes-defensive-libvirt-stubdom-kmsg-qubesvm-20261231/README.md) | `qubes-core-admin`, `qubes-core-libvirt`, `qubes-vmm-xen`, `qubes-vmm-xen-stubdom-linux` |

Nothing was sent upstream. The patches carry no `Signed-off-by`, so a person has to review them first.

## Bundle 1: GUI daemon, GUI agent and awesome

This bundle has 13 commits in 3 repositories. The two worst bugs are a stack overflow in the GUI agent and a read past the end of two variables in the GUI daemon. Neither crosses a boundary. The [bundle page](../../proofs/qubes-defensive-gui-grantqueue-windowflags-utf8-awesome-20261231/README.md) has the patch files and the review notes.

| Repository | Commit | What was wrong |
|---|---|---|
| `qubes-gui-daemon` | 1 | `qubes-guid` read four bytes past the process ID and the label color of each new window. |
| `qubes-gui-daemon` | 2 | Tray icons stayed unmapped or misplaced after the panel restarted. |
| `qubes-gui-daemon` | 3 | A qube could not clear the attention hint of a mapped window. |
| `qubes-gui-daemon` | 4 | A child window kept a transient-for property naming a destroyed window. |
| `qubes-gui-daemon` | 5 | Windows entirely above the top screen edge were pulled back. |
| `qubes-gui-daemon` | 6 | Titles with characters from U+100000 to U+10FFFF showed underscores. |
| `qubes-gui-agent-linux` | 1 | Ten window state atoms with all three flags set overflowed the stack. |
| `qubes-gui-agent-linux` | 2 | A rejected window dump stayed in the acknowledgement queue. |
| `qubes-gui-agent-linux` | 3 | Clipboard text from U+100000 to U+10FFFF was rejected. |
| `qubes-gui-agent-linux` | 4 | `icon-sender` stopped on legacy icons with an odd mask. |
| `qubes-gui-agent-linux` | 5 | Tests for the clipboard fix, run with `make check`. |
| `qubes-desktop-linux-awesome` | 1 | A new unfocused window got the focused border color. |
| `qubes-desktop-linux-awesome` | 2 | A failing `xprop` labeled the window as dom0. |

The logged run reports 12 checks. Every base tree failed and every patched tree passed as expected.

## Bundle 2: libvirt, stubdomain, kernel log and qubesd

This bundle has 13 commits in 4 repositories. Two defects have a security flavour, a display bound to dom0 and a hidden address shown to the guest. Both need a setup that an administrator chose. The [bundle page](../../proofs/qubes-defensive-libvirt-stubdom-kmsg-qubesvm-20261231/README.md) explains each fix.

| Repository | Commit | What was wrong |
|---|---|---|
| `qubes-core-admin` | 1 | The HVM display bound to dom0 when the qube had no running GuiVM. |
| `qubes-core-admin` | 2 | Tests for the display and the GuiVM state. |
| `qubes-core-admin` | 3 | The stubdomain DHCP server ignored the visible network settings. |
| `qubes-core-admin` | 4 | Tests for the visible network settings. |
| `qubes-core-admin` | 5 | A guest that rebooted during its shutdown was restarted. |
| `qubes-core-admin` | 6 | A `maxMemory` below `memory` made libvirt reject the XML. |
| `qubes-core-admin` | 7 | Tests for the reboot during shutdown and the memory XML. |
| `qubes-core-admin` | 8 | Two block devices could get the same target. |
| `qubes-core-admin` | 9 | Tests for the block device targets. |
| `qubes-vmm-xen-stubdom-linux` | 1 | Reading `/proc/kmsg` left the boot messages in place. The init now runs `dmesg -c`. |
| `qubes-core-libvirt` | 1 | `series-qubes.conf` named 18 files that do not exist. |
| `qubes-core-libvirt` | 2 | The schema rejected the XML that `qubesd` writes. |
| `qubes-vmm-xen` | 1 | A guest stayed in `SHUTDOWN_suspend` when its stubdomain failed to suspend. |

In `qubes-core-admin` the touched test modules pass with 124 passed and 8 skipped. The 7 new tests fail on the base sources. The schema checks run `xmllint` against both schema versions, and the Xen object file compiles on Xen 4.22.1.

## Open points

The kernel log fix is partial, because a reader of `/dev/kmsg` still sees every record. A PV control suspend timeout in patch 0610 still returns success. An explicit `xvdd` or `xvdi` frontend can still collide with an automatic block target.

## What was not tested

No package was built. No patch ran on a live Qubes OS system, in a running `qubes-guid`, in a real awesome session or in a booted stubdomain. The harnesses ran on a build host.

One unit test already fails on the `qubes-core-admin` base commit in that environment. It is not part of the bundle.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Found the GUI and awesome bugs | Gemini 4 Neon |
| Found the libvirt and stubdomain bugs | Gemini 4 Carbon |
| Wrote the patches, tests, harnesses and report | Claude Sonnet 5.5 |
| Reviewed the GUI and awesome bundle | GPT 6.3 Astra and Gemini 4 Carbon |
| Reviewed the libvirt and stubdomain bundle | GPT 6.3 Astra and Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Neon and Carbon found the bugs, Claude Sonnet 5.5 wrote the patches and docs, GPT 6.3 Astra, Carbon, and Neon reviewed them, without hand checks.
