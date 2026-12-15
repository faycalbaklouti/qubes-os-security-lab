# Finding 03: "Migrating between two physical machines" says all settings are preserved, but templates restored from an older release silently stop getting updates (QubesOS/qubes-issues#8701)

**Page:** `user/how-to-guides/how-to-back-up-restore-and-migrate.rst`, section "Migrating between two physical machines" (qubes-doc `main` at `43dfee9c`).
**Existing report:** QubesOS/qubes-issues#8701 (open, `P: critical`, `C: doc`, `affects-4.3`), "Templates restored from backup created in older release silently continue to target old repos even after updating".

## What the page says

"In order to migrate your Qubes system from one physical machine to another, simply follow the backup procedure on the old machine, install Qubes on the new machine, and follow the restoration procedure on the new machine. All of your settings and data will be preserved!"

## What happens

A user who moves to a new machine usually installs the current release there. Templates and standalones restored from a backup made on an older release keep that release's repository definitions inside their root volume, so they keep updating from the old repositories and stop receiving updates when that release reaches end of life (4.2 did on 2026-06-21). Nothing warns: the restore succeeds and the updater reports no problem. marmarek on #8701 (2025-12-18): "the update via reinstall instruction needs to be extended with those steps after restoring the backup: `sudo qubes-dom0-update -y qubes-dist-upgrade` / `qubes-dist-upgrade --releasever=4.3 --template-standalone-upgrade -y`". That step is now in `upgrade/4_3.rst` (step 4 of the clean-install path, "If you restored templates from previous Qubes versions"), but the migration section above, which is what a user moving to new hardware follows, has no pointer to it. `qvm-backup-restore` itself has no repository handling (qubes-core-admin-client `1b6f690`, `qubesadmin/backup/restore.py`: no `releasever`, repo or dist-upgrade code).

## Who is affected

Users who migrate to a new machine with a newer release and restore templates or standalones from the old backup: those qubes silently miss security updates after the old release's end of life. No attacker needed; the risk is unpatched software in qubes the user believes are up to date.

## Fix

Patch `patch/0005-backup-mention-template-upgrades-when-migrating-to-a.patch` (branch `u28-migrate-old-templates`, commit `fff2969c`, unsigned): one `.. important::` note in that section pointing to the upgrade guide's step. 2 insertions. Sphinx build: no new warnings. `Related to QubesOS/qubes-issues#8701` (the issue also asks for the restore tool to handle it).

## Evidence

- Page text at `43dfee9c`; `upgrade/4_3.rst` lines 32-48 (the step exists there); marmarek's comment on #8701; source grep of `restore.py` (`logs/restore-tool-grep.txt`).
- Not run live: installing a 4.2 template in the lab with `qvm-template --releasever=4.2` (equivalent to a restored one for this question; script `poc/L10-oldtemplate.sh`) was prepared but not run, because the aws4 host was overloaded by other labs during this lane. The claim rests on marmarek's diagnosis on #8701, the issue's `affects-4.3` label, and the upgrade guide's own step 4. The PR body says so.

## Duplicate check

#8701 itself (21 comments; the docs fix discussed there went into the upgrade guide via qubes-doc #1345/#1585, not into this section). No open qubes-doc PR touches this section (#1783 changes the USB part of the same file). Tracker at `33d4c83`: no mention of #8701 or this page.
