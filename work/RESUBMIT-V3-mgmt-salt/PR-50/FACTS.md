# Facts for the description of QubesOS/qubes-mgmt-salt#50

The PR has one commit, "Always create a new management DispVM". Its message and diff are in the patch file you were given; start from that text. The title stays "Always create a new management DispVM [sec:mid]". Every fact below is on the proof page, which the text links as PROOF_URL (write exactly that placeholder; the publisher puts the real link in).

## Security grounds (they open the description, in plain words)

- Attacker: whoever prepared a backup that the user restores with `qvm-backup-restore --paranoid-mode`, the restore mode for backups the user doesn't trust. They control the names and the private volumes of the qubes in that backup.
- Boundary: a restored qube named `disp-mgmt-<target>` gets a root shell in another existing qube, the target, which wasn't in the backup, and a copy of the target's rendered Salt pillar.
- Precondition: the user restores such a backup in paranoid mode and later runs qubesctl for that target while the restored qube exists.
- Shown: on Qubes OS 4.3.2 on real hardware, with the shipped qubes-mgmt-salt-admin-tools 4.2.4-1 and with `main`, qubesctl started the restored qube, which then wrote a file as root in the target and received the target's pillar. With this change qubesctl refused, and neither happened.

## What goes wrong, and why

- qubesctl uses any existing qube named `disp-mgmt-<target>` as its management DispVM for `<target>` and doesn't check what that qube is. It then adds the temporary qrexec rules that let the DispVM run commands and copy files as root in the target, and copies the target's rendered pillar into the DispVM.

## What the change does

- qubesctl now always creates a new management DispVM, with the same name as before. If a qube with that name exists, qubesd refuses to create the DispVM ("VM disp-mgmt-work already exists" in the test), and the run for that target fails before any rule is added or the pillar is copied. The existing qube stays as it is.
- The cleanup now also removes a DispVM that never started, because `auto_cleanup` only removes a DispVM when it shuts down. Without this, a failure before the start would leave the DispVM and block the next run on the taken name.
- One error is ignored in that removal, for Qubes OS 4.3: qubesd there can't cancel a start, so after Ctrl-C early in the DispVM's start the removal fails once the start completes. Without the guard, that error replaced the `SystemExit` of the signal handler and qubesctl hung until SIGKILL; with it, qubesctl exits with 130 and leaves the DispVM running, as `main` does.
- Why the same name and not a random one: the Salt documentation tells users to look for `disp-mgmt-<qube name>` when debugging, and `qvm-backup-restore`'s own disposable code does the same thing (a fixed name, created on every run, removed if it never started). Say this only if the text needs it.

## The one behaviour change a maintainer must know (keep it visible, one or two sentences)

- A DispVM that an earlier run couldn't clean up (after SIGKILL, or after Ctrl-C while the DispVM is created or starts) now makes the next run for that target fail with "already exists" until the user removes it: `qvm-kill` if it runs, `qvm-remove` if it's halted. `main` reused such a leftover.

## Testing and verification (all of this goes in the bold testing fold, three to five plain sentences)

- Where: Qubes OS 4.3.2 on real hardware. The packages were built from `rpm_spec/qubes-mgmt-salt.spec.in` and installed in dom0, one at a time.
- Before and after: a backup holding an AppVM named `disp-mgmt-work` was restored with `qvm-backup-restore --paranoid-mode`, and `qubesctl --skip-dom0 --targets=work --show-output test.ping` was run. With the shipped 4.2.4-1 and with `main`, the restored qube got root in `work` and received `work`'s pillar. With this change qubesctl refused. With the change reverted, the same as `main`.
- Normal use with this change, each with exit status 0 and no DispVM or qrexec rule left: AppVM targets halted and running, `state.highstate` with a user top file and pillar, dom0-only runs, a Fedora and a Debian template, several targets at once. Failures and interruptions (a failed start, Ctrl-C at three points, SIGKILL) are compared with `main` on the proof page.
- Not tested: qubesd from core-admin `main`, which cancels a start on `kill()`, so the guard's case should not arise there (read from the source, not run); Qubes OS 4.2.
- Full logs, scripts and build records: PROOF_URL

## Decisive lines (for one plain fold below the testing fold; quote them exactly)

With `main`:

```
$ qubesctl --skip-dom0 --targets=work --show-output test.ping
work:
  hi-from-restored-qube
$ qvm-run -p -u root work 'cat /tmp/root_proof'
uid=0(root) gid=0(root) groups=0(root) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
written as root over qubes.VMRootShell from disp-mgmt-work
```

With this change:

```
$ qubesctl --skip-dom0 --targets=work --show-output test.ping
work: ERROR (exception VM disp-mgmt-work already exists)
$ qvm-run -p -u root work 'cat /tmp/root_proof'
cat: /tmp/root_proof: No such file or directory
```

## Trailer

- The issue line, last before the disclosure: `Fixes QubesOS/qubes-issues#11412`
- Do not write the AI disclosure sentence; it is added afterwards.

## Leave out

- How the bug was found, the earlier version of this PR (random name suffix, handling of QubesOS/qubes-issues#10243), review rounds, lab and host names, package versions other than the release and the changed package, and the clash of two targets that share their first 21 characters (unchanged by this commit).
