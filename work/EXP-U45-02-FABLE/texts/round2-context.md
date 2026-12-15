# Context for the patch round (EXP-U45-02-FABLE, round 2)

Checkout with the full repository: /srv/lanes/EXP-U45-02-FABLE/work/repo, branch `fix/split-gpg-import-ask`, base `origin/main` 71aa2456e23875fcb8353af684811cb7d800d214, head 6bf1b5f4696a875afc68826e143230ad2e0521b4, tree 179add91c8ff161696ab96f13dd75d0267a28f76. An unmodified `main` checkout is at /srv/lanes/EXP-U45-02-FABLE/work/main-tree.

Lint, run with CI's commands on both trees (logs in /srv/lanes/EXP-U45-02-FABLE/work/logs/lint-main.txt and lint-branch.txt): `yamllint .` rc 0 on both; `ansible-lint` 26.11.1 rc 0 on both with the same five `jinja[spacing]` warnings in `qubes_u2f.yml`, `split_gpg.yml` and `split_ssh.yml` (files the patch doesn't touch); the shellcheck selection matches no file on either tree.

Facts from source, checked on 15 Dec:
- The vault-side service `qubes.GpgImportKey` in qubes-app-linux-split-gpg (v2.0.87 installed in the lab, unchanged through v2.0.89) is `/usr/bin/gpg2 --no-tty --import`: no confirmation in the vault.
- `qubes-gpg-import-key(1)`: "This will cause a prompt in dom0 to confirm the import before proceeding." The split GPG docs page, "Importing public keys": "A safe, unspoofable user consent dialog box is displayed." Same page, on `default_target=`: "because this makes it easier to accept Split GPG's qrexec authorization prompts, it may decrease security if the user is not careful in reviewing presented prompts."
- `qubes-gpg-split-dom0` spec: the package "used to include default policy, but it was removed in Qubes OS 4.2"; the removed files were `$anyvm $anyvm ask` for both services. https://github.com/QubesOS/qubes-issues/issues/4675 shows that prompt with an empty target on R4.0, answered "normal, expected behavior".
- The client side: `/etc/profile.d/qubes-gpg.sh` from qubes-gpg-split sets `QUBES_GPG_DOMAIN=@default` when no `/rw/config/gpg-split-domain` exists; `qubes-gpg-import-key` calls `qrexec-client-vm $QUBES_GPG_DOMAIN qubes.GpgImportKey`; `qubes-gpg-client-wrapper --import` execs `qubes-gpg-import-key`.
- qrexec's policy agent (`qrexec_policy_agent.py`, `_set_initial_target`): with no default target, the target box starts empty and OK stays disabled until the user picks the one listed qube.
- The import rule has been `allow` since the first commit (1f3c2b5); 15f86a0 moved both lines to `@default ... target=` after ben-grande's review comment on PR #1. No review comment discussed the import action.
- `qubes-ansible-setup` is in no R4.3 repository (current, current-testing, security-testing, host and vm), so users install the collection from source.

Still to come after this round, on the reviewed tree: the end-to-end runs (package built from `main`, from the branch, and `main` again) on Qubes OS 4.3.2 with qrexec 4.3.15, and `tests/test.yml` plus `tests/cleanup.yml` in three arms.
