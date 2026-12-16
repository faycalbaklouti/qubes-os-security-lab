# qvm-create-windows-qube: an early stop leaves the resources qube online and a temporary allow rule behind

Status: not submitted. No security impact was demonstrated, and the problem was found by code analysis, not reported
by users. Both changes were part of QubesOS/qvm-create-windows-qube#102 until 16 Dec, when that PR was cut down to its
signature fix.

## What happens

When the installer stops early, the resources qube stays connected to its net qube. The script connects it before the
clone and disconnects it only at its very end. So a failed clone, a Ctrl-C, or any failing step in between leaves it
online.

When the main program stops between writing its temporary file-copy policy and removing it, the rule stays in
`/etc/qubes/policy.d`. It lets the resources qube copy files into the new Windows qube without asking. A failing copy
step is enough, because that command has no `|| true`. A Ctrl-C during the later steps only skips that step, since
those commands end in `|| true`.

Neither case is a security issue on the evidence we have. The resources qube was online for the clone anyway, and it
already feeds the Windows qube its installation media and scripts.

## How to see it

- Run the installer with a clone that fails, or press Ctrl-C right after the clone. Then `qvm-prefs windows-mgmt netvm`
  still names the net qube.
- Make the copy of the post-install scripts fail, for example by renaming `post/` in the resources qube, then create a
  Windows qube. Then `ls /etc/qubes/policy.d/25-qvm-create-windows-qube-*.policy` lists the leftover file.

## Patch

`cleanup-traps.diff` has 16 insertions and 7 deletions. The installer gets an `EXIT` trap, set after `qvm-create`, that
clears the net qube of the resources qube. The main program gets a `cleanup_policy()` function, which the normal path
and an `EXIT` trap both call.

## Results (12 Dec, bare-metal Qubes OS 4.3.2)

| Case | Without the patch | With the patch |
|---|---|---|
| Installer, the clone fails | exit 128, resources qube still on its net qube | exit 128, net qube cleared |
| Installer, Ctrl-C after the clone | exit 130, resources qube still on its net qube | exit 130, net qube cleared |
| Main program, the copy after the policy fails | exit 1, policy file left behind | exit 1, no policy file left |

The logs are in the tracker's `proofs/QubesOS__qvm-create-windows-qube__102/` at commit `88e9672`, one pair per row:
`install-base-clonefail.log` and `install-pr-clonefail.log`, `install-base-ctrlc.log` and `install-pr-ctrlc.log`,
`cw-err-base.log` and `cw-err-pr.log`.

Written with AI assistance: AI models wrote this note from scripted test runs, and no step was done by hand.
