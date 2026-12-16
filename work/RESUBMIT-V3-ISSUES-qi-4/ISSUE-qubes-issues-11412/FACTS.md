# Facts for QubesOS/qubes-issues#11412 (body rewrite)

Title (new, no `component:` prefix; same kind and priority): A qube from an untrusted backup named disp-mgmt-<target> gets root in <target> when qubesctl runs [sec:mid]

- What the user sees: nothing visible. After restoring an untrusted backup in paranoid mode, the next qubesctl run for an existing qube silently uses a restored qube as its management DispVM, and that restored qube gets root in the existing qube.
- Security grounds (kind sec, priority mid; confirmed, no kind change): attacker = whoever prepared a backup that the user restores with `qvm-backup-restore --paranoid-mode`, the restore mode for backups the user doesn't trust (manpage: "defend against potentially compromised backup"). What they control: each restored qube's name and private volume (including its own `qubes.SaltLinuxVM` service under /usr/local/etc/qubes-rpc/). Boundary: from the restored qube into a different, existing qube that was never in the backup (root there). Precondition: a paranoid-mode restore (command line only, rare), one restored qube named `disp-mgmt-<target>` for an existing `<target>` (Qubes doesn't reserve that name), and a later qubesctl run that includes `<target>` (`--targets`, `--all`, `--app`, `--templates`). What was shown: on Qubes OS 4.3.2 in a VM, the restored qube's service ran and wrote a file as root in the target; dom0 logged `qubes.VMRootShell` from the restored qube to the target as allowed.
- Mechanism in one line: qubesctl uses any existing qube named `disp-mgmt-<target>` as the management DispVM for that target and doesn't check what it is; it then lets that qube run commands as root in the target.
- Release: Qubes OS 4.3.2, qubes-mgmt-salt-admin-tools 4.2.4-1 (qubes-mgmt-salt main has the same code).
- Steps:
  1. Restore with `qvm-backup-restore --paranoid-mode` a backup that contains an AppVM named `disp-mgmt-<target>` (for example `disp-mgmt-work`, with an existing qube `work`) whose private volume has its own `qubes.SaltLinuxVM` service.
  2. Run any qubesctl command that includes the target, for example `sudo qubesctl --skip-dom0 --targets=work state.highstate`, or a run with `--all`.
- Expected (source: the Qubes Salt documentation says each target's salt-ssh runs from a temporary qube, "because they are temporary, the compromise cannot spread from one qube to another"): qubesctl creates its own management DispVM and never uses a qube it didn't create.
- Actual: qubesctl starts the restored qube and calls its `qubes.SaltLinuxVM`. In the test that service wrote a file as root in the target. Decisive lines (test qubes renamed to their roles: target `work`, restored qube `disp-mgmt-work`):
  $ qubesctl --skip-dom0 --targets=work --show-output test.ping
    hi-from-restored-appvm
  $ qvm-run -p -u root work 'cat /tmp/u17r2_root_proof'
  uid=0(root) gid=0(root) groups=0(root) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
  written as root over qubes.VMRootShell from disp-mgmt-work
  dom0 journal: INFO: vm.disp-mgmt-work: Starting qube disp-mgmt-work
  dom0 journal: qrexec: qubes.VMRootShell+: disp-mgmt-work -> work: allowed to work
- Fix: QubesOS/qubes-mgmt-salt#50 (open). It carries the explanation and the before/after test. Its code may still be revised, so the issue must not describe the fix mechanism.
- Check / workaround: run `qvm-ls --raw-list | grep '^disp-mgmt-'` while no qubesctl run is in progress. qubesctl removes its own management DispVM when a run ends, so any name printed then deserves a look (and removal) before the next qubesctl run. In the test this printed the restored qube.
- Proof page (scripts, logs, the model for each step): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cb6b764d49b4a3563a71780db4242607d4289d9c/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md
- Dropped on purpose: lab names, other test arms, start-failure leftovers, pillar details.
- Disclosure sentence facts: an AI agent found the bug, ran the test and wrote this text; nothing was checked by hand by a person.

Format: QubesOS/qubes-issues, an edit in place of our own open issue. Use the six template headings exactly, nothing else: ### Qubes OS release, ### Brief summary, ### Steps to reproduce, ### Expected behavior, ### Actual behavior, ### Additional information. Expected and Actual are observations, one line each plus the decisive output lines. Additional information points (cause, fix link, proof, workaround, limitation), it doesn't narrate. At most one <details> fold with the decisive lines of the observed trace; full logs stay on the proof page. No mentions (the issue is already open). No lab host or lab qube names, no lane or audit IDs, no model names except in the last line. The body ends with exactly one line of the form `Written with AI assistance: <what the AI did and what was checked by hand>.` and has no other model line; the proof page lists the model for each step.
