Whoever prepared an untrusted backup restored with `qvm-backup-restore --paranoid-mode` controls the qube names and can name one `disp-mgmt-<target>`. That qube then gets a root shell in the target, an existing qube that wasn't in the backup, the next time qubesctl runs for that target. On Qubes OS 4.3.2, the restored qube wrote a file as root in the target and received its rendered pillar.

qubesctl treats any qube named `disp-mgmt-<target>` as its management DispVM. It gives that qube temporary qrexec rules to run commands as root in the target, and a copy of the target's rendered pillar.

qubesctl now requests a new DispVM under the same name. If the name is taken, qubesd refuses. qubesctl then fails for that target before adding rules or copying the pillar, leaving the existing qube untouched.

 If an earlier run left its DispVM behind, for example after SIGKILL, the next run for that target now fails with "already exists". The user removes a running one with `qvm-kill` and a halted one with `qvm-remove`. `main` reused such a leftover. The name stays fixed because the debugging instructions refer to `disp-mgmt-<qube name>`.

auto_cleanup doesn't remove a DispVM that never started. Cleanup now removes it when kill() reports it hasn't started, so a failed start won't block the next run.

qubesd in Qubes OS 4.3 can't cancel a start. After Ctrl-C early in the DispVM's start, kill() reports the DispVM as not started, and its removal fails once the start completes. The cleanup ignores that failure and leaves the DispVM running, as `main` does. Propagating the error would replace SystemExit and hang qubesctl until SIGKILL.

[collapsed: Testing and verification]

[collapsed: Decisive output]

Fixes QubesOS/qubes-issues#11412

Written with AI assistance: AI models found the bug, wrote the fix and this text, and ran the tests on Qubes OS 4.3.2 on real hardware, with nothing checked by hand.
