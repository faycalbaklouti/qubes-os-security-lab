# Wave 36: audio, virtual channel, Ansible and minimal VM audit

This wave audited audio streams, virtual-channel helpers, device rules, Ansible modules and minimal-VM setup across eight Qubes OS repositories. It found no bug that breaks a Qubes OS security boundary, so there is no QSB and no upstream report.

We published 32 defensive commits in two proof bundles, kept only in our tracker. Each check fails on the unpatched source and passes with the fix. All checks are unit and harness runs on a build host, not on a Qubes OS system.

## Bundle 1: audio, vchan and udev scripts

14 commits in four repositories. [Bundle page](../../proofs/qubes-defensive-pipewire-pacat-vchan-udev-dmroot-20261231/README.md)

| Repository | Commits | What it fixes |
|---|---|---|
| `qubes-gui-agent-linux` | 5 | PipeWire module accepted a malformed audio domain ID, ignored the module argument, leaked a timer descriptor and left a QubesDB watch behind |
| `qubes-gui-daemon` | 4 | PulseAudio helper missed a failed control setup, corked a missing stream, closed a descriptor twice and kept stale state after a reconnect |
| `qubes-core-vchan-xen` | 2 | A failed client init and a pending client close leaked handles and the XenStore path |
| `qubes-linux-utils` | 3 | Loop partition exclusion, a TAB in a udev property that ran a word as a command, and a dmroot rule check that never matched |

## Bundle 2: Ansible, minimal VM, Arch flavor and Salt

18 commits in four repositories. [Bundle page](../../proofs/qubes-defensive-ansible-minimalvm-archflavor-salttops-20261231/README.md)

| Repository | Commits | What it fixes |
|---|---|---|
| `qubes-ansible` | 8 | File fetch user and quoting, failed dom0 update results, strategy backups, qubes without a template and removetags (6 fixes, 2 test commits) |
| `qubes-builder-archlinux` | 2 | The minimal flavor no longer pulls in a passwordless root package, and pacman gets the https proxy |
| `qubes-core-agent-linux` | 5 | Preset instance names, zram swap order in the minimal VM script and bluetooth start order (4 fixes, 1 test commit) |
| `qubes-mgmt-salt` | 3 | Nested FORMULA values in the YAML dumper, the reactor path in the minion defaults and a stray rpm line |

## What was checked and what was not

Each bundle clones the base commits, applies the patches and compares the resulting tree hashes with the published `trees.json`. Both bundles passed this check.

Several suspected bugs turned out to be correct as written, such as the service value `0` in the qube facts module. The bundle pages list them.

Nothing ran on a booted Qubes OS system, on Xen or with a full package build. The patches carry no `Signed-off-by`, so a person must review them before any upstream use.

<details>
<summary>Models used</summary>

| Step | Models |
|---|---|
| Finding the bugs | Gemini 4 Neon and Gemini 4 Carbon |
| Patches and tests | Claude Sonnet 5.5 |
| This report | Claude Sonnet 5.5 |
| Review | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Neon and Carbon found the bugs, Claude Sonnet 5.5 wrote the patches and docs, and Gemini 4 Neon reviewed them, without hand checks.
