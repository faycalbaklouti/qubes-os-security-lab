# QubesOS/qubes-mgmt-salt#50 revision: what has run so far

State at council round 4 (patch). The patch under review is commit 9c7d05b0 (tree 2875bb75) on main f3619c8a, 15 insertions and 12 deletions in `qubessalt/__init__.py`, two hunks. Rounds 2 and 3 judged tree c4bdb40c (11 insertions, 12 deletions); `round3-to-round4.diff` is the difference and `LIVE-FINDING.md` the reason for it. The commit on the PR now is 81774bc7, 16 insertions and 12 deletions (`current-pr.patch`).

## Done on the new tree

Lint, the guide's command, pylint 4.2.0 in a Fedora 41 container, on main and on the patch: 80 messages in the code on each side, identical by file, code and text (line numbers ignored). The repository's CI runs no lint and no tests; it only builds the packages.

Packages built from `rpm_spec/qubes-mgmt-salt.spec.in` in the Fedora 41 container: main, the patch (tree 2875bb75), the patch reverted. The `qubessalt/__init__.py` inside each `qubes-mgmt-salt-admin-tools` RPM has the SHA-256 of the file in git for that tree, and the reverted build carries the same file as main.

## Done on tree c4bdb40c (the tree of rounds 2 and 3)

Real hardware, Qubes OS 4.3.2, qubes-core-dom0 4.3.53 (the version in the 4.3 `current` repository), packages installed in dom0 with `rpm -Uvh`.

The restored-qube case. A backup holding an AppVM named `disp-mgmt-<target>` with its own `qubes.SaltLinuxVM` in `/usr/local` was restored with `qvm-backup-restore --paranoid-mode`. Then `qubesctl --skip-dom0 --targets=<target> --show-output test.ping`:

| qubes-mgmt-salt-admin-tools | qubesctl started the restored qube | root file in the target | the target's pillar in the restored qube |
|---|---|---|---|
| 4.2.4-1 as shipped | yes | yes | yes |
| main (f3619c8a) | yes | yes | yes |
| tree c4bdb40c | no: "VM disp-mgmt-<target> already exists", exit 1 | no | no |
| tree c4bdb40c reverted | yes | yes | yes |

With the restored qube already running: main used it and killed it at the end; c4bdb40c refused and left it running. After the user removed the restored qube, c4bdb40c ran the target normally.

Normal use, same results on main and on c4bdb40c: a halted and a running AppVM target; `state.highstate` with a top file and pillar; `state.sls` with and without `test=True` and `state.show_top` in dom0; two AppVMs at once; a 31-character DispVM name; a Fedora and a Debian template, alone and together; three `salt_call()` calls for one running target with no delay, each with a new `qubesadmin.Qubes()`; a scratch template and an AppVM based on it whose names map to one DispVM name, in one call; `state.highstate test=True` and `state.highstate` on four targets at the default concurrency. After each step no management DispVM and no qrexec rule was left.

Failures, main against c4bdb40c:

| Step | main | c4bdb40c |
|---|---|---|
| Failure injected at the first feature write | a halted DispVM without `auto_cleanup` stays; the next run uses it and it stays again | DispVM removed; next run works |
| Failure injected when the rules are added | a halted DispVM stays; the next run uses it | DispVM removed; next run works |
| Management DVM template with `template_for_dispvms` False | qubesd refuses to create the DispVM; nothing left | same |
| Start fails for lack of memory | "Not enough memory to start domain"; a halted DispVM stays; the next run uses it and fails the same way, because the DispVM keeps its memory setting | not run from a clean state yet |
| Start fails after the domain exists (`qrexec_timeout` 3) | qubesd removes the DispVM; qubesctl prints "No such domain" (QubesOS/qubes-issues#10243) | same |
| DispVM killed while salt runs | "No such domain"; nothing left; next run works | same |
| Two targets sharing 21 characters, at once | one fails with "already exists", the other completes; nothing left | same |
| SIGKILL on qubesctl while salt runs | DispVM and rules stay; the next run uses the DispVM | DispVM and rules stay; the next run fails with "already exists"; after `qvm-kill` it works |
| Ctrl-C while the DispVM is created | exit 130; a halted DispVM without `auto_cleanup` stays; the next run uses it | qubesctl didn't exit within 90 s (four defunct workers, the picture main showed once without the patch); a halted DispVM stays; the next run fails with "already exists"; after `qvm-remove` it works |
| Ctrl-C 0.3 s after the DispVM's start is logged | exit 130; the DispVM stays running; the next run uses it | qubesctl didn't exit within 90 s, one live worker (`LIVE-FINDING.md`) |
| Ctrl-C while salt runs | qubesctl didn't exit within 279 s (four defunct workers); DispVM removed, no rule left | exit 130; DispVM removed, no rule left |

## Running now, on tree 2875bb75, same host

Everything above for the new tree, from a second restore of the same backup: the four arms, normal use, every failure step (the lack-of-memory step now from a clean state), the three Ctrl-C steps, SIGKILL, the removal of the restored qube, and a direct call of `salt_call()` with the Ctrl-C timing of `LIVE-FINDING.md` on main and on the new tree.

The last paragraph of the commit message stays only as far as that run shows it.

## What the earlier proof for the PR's current commit showed

The published proof for 81774bc7 (nested Qubes OS 4.3.2) showed the restored qube running a command as root in the target on 4.2.4-1 and on main, and not with that commit. It is not evidence for the new patch.
