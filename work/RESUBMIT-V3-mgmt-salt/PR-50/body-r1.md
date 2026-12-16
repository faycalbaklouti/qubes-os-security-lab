Whoever prepared an untrusted backup that the user restores with `qvm-backup-restore --paranoid-mode` controls the names of the qubes in it and can call one `disp-mgmt-<target>`. That qube then gets a root shell in the target, an existing qube that wasn't in the backup, the next time qubesctl runs for that target. I showed this on Qubes OS 4.3.2, with 4.2.4-1 and with `main`: the restored qube wrote a file as root in the target and received the target's rendered pillar.

qubesctl uses any qube named `disp-mgmt-<target>` as the management DispVM for that target. It gives that qube temporary qrexec rules to run commands as root in the target, and a copy of the target's rendered pillar.

qubesctl now always creates a new DispVM, with the same name as before. If the name is taken, qubesd refuses to create the DispVM. qubesctl then fails for that target before it adds the rules or copies the pillar, and the existing qube stays as it is.

One behaviour changes. If an earlier run left its DispVM behind, for example after SIGKILL, the next run for that target now fails with "already exists". The user removes a running one with `qvm-kill` and a halted one with `qvm-remove`. `main` reused such a leftover. I kept the fixed name because the documentation tells users to look for `disp-mgmt-<qube name>` when debugging.

auto_cleanup doesn't remove a DispVM that never started. The cleanup now removes it when kill() reports it as not started, so a failed start doesn't block the next run.

qubesd in Qubes OS 4.3 can't cancel a start. After Ctrl-C early in the DispVM's start, kill() reports the DispVM as not started, and its removal fails once the start completes. The cleanup ignores that failure and leaves the DispVM running, as `main` does. If the error propagated, it would replace the SystemExit, and qubesctl would hang until SIGKILL.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 on real hardware, with packages built from `rpm_spec/qubes-mgmt-salt.spec.in` and installed in dom0. I restored a backup holding an AppVM named `disp-mgmt-work` with `--paranoid-mode` and ran `qubesctl --skip-dom0 --targets=work --show-output test.ping`. With 4.2.4-1 and with `main`, the restored qube got root in `work` and received its pillar, and with this change qubesctl refused. Normal use with this change exited with 0 and left no DispVM or qrexec rule behind: halted and running AppVM targets, `state.highstate` with a user top file and pillar, dom0-only runs, Fedora and Debian templates, and several targets at once. I didn't test Qubes OS 4.2, or qubesd from core-admin `main`, which cancels a start on kill(), so I think the ignored error doesn't arise there. Full logs, scripts and build records, including failed starts, Ctrl-C and SIGKILL compared with `main`, are at PROOF_URL.

</details>

<details><summary>Decisive output</summary>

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

</details>

Fixes QubesOS/qubes-issues#11412

Written with AI assistance: AI models found the bug, wrote the fix and this text, and ran the tests on Qubes OS 4.3.2 on real hardware, with nothing checked by hand.
