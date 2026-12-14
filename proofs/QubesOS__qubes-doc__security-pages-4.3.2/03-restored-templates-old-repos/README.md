# qubes-doc: the restore instructions don't say that templates from an older release keep its repositories

Templates restored from a backup made on an older Qubes OS release keep that release's Qubes package repositories. The updater runs on them and reports nothing unusual, but their Qubes packages stay on the old release, which stops getting updates at its end of life. This is QubesOS/qubes-issues#8701 (open, `P: critical`). The 4.3 upgrade guide has the step that fixes it. The backup page, which people follow when they reinstall or move to a new machine, does not mention it. Checked live on Qubes OS 4.3.2 against qubes-doc `main` at `43dfee9c` (9 Dec 2026).

## Kind

An existing user-reported problem. The change is a documentation note that points to the existing step. It does not add the warning in the tools that the issue also asks for.

## Environment

- Qubes OS 4.3.2 in a nested lab with network access for qubes (KSM on at the host), `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, `qubes-core-dom0-linux-4.3.26-1.fc41`, dom0 kernel 6.18.66-2.
- The template is the official `debian-13-minimal` built for Qubes OS 4.2 (`qubes-template-debian-13-minimal-4.2.0-202508191510`) from the r4.2 `templates-itl` repository. Its signature was checked with the 4.2 release key, which was first checked against the Qubes Master Signing Key (`logs/40-f03-key42.txt`).
- It was installed, backed up with `qvm-backup`, removed, and restored with `qvm-backup-restore`. The backup was therefore made by 4.3.2 tools, not by a 4.2 system. What the template contains is what a 4.2 system's template contains.
- The lab is shared. The 4.2 key was named in a private copy of the template repository file instead of being added to dom0. The upgrade tool was limited to this template and told to keep every other qube running. The `qubes-dist-upgrade` package was removed from dom0 afterwards.

## Result (`logs/f03a.log`, `logs/f03b.log`)

| Step | Qubes repository inside the template | `qubes-core-agent` | What the user is told |
|---|---|---|---|
| restored | `https://deb.qubes-os.org/r4.2/vm trixie main` | 4.2.43 | `qvm-backup-restore` ends with "Please install updates for all the restored templates." |
| after `qubes-vm-update --targets debian-13-minimal` | unchanged, r4.2 | 4.2.47, the newest build in r4.2 | exit status 0, nothing about the repository or the release |
| after the upgrade guide's step | `https://deb.qubes-os.org/r4.3/vm trixie main` | 4.3.48 | `----> Upgrading debian-13-minimal...`, exit status 0; dom0 now has `qubes-agent-version 4.3` |

The update contacted only the old repository (20 lines such as `https://deb.qubes-os.org/r4.2/vm trixie InRelease` in `logs/out/f03-vmupdate.txt`). Its output has five lines containing "warning"; they are about a changed unit file, the certificate bundle and the locale. On the same day the r4.3 repository offered `qubes-core-agent` 4.3.48 for Debian 13.

dom0 does know what it restored. It holds the feature `qubes-agent-version 4.2` for the template, and `os-eol 2028-08-09` for the distribution, which is still supported. Neither shows up in the update output.

Qubes OS 4.2 reached its end of life on 21 June 2026.

## The patch

`patch/v2-restore-old-templates.patch` adds one note to the "Restoring from a backup" steps. The migration section sends readers to those steps, and so does the clean-installation path of the upgrade guide. The note links to the upgrade guide's step (`upgrade-templates-4.3`). It builds with Sphinx 8.1.3 in the strict mode Read the Docs uses, with no warning, and the link resolves.

`patch/first-version.patch` is the first version. It put the note into the migration section only and said such templates "stop receiving updates". That is too broad: the distribution's own repositories keep working, and it is the Qubes packages that stay behind.

## Not tested

- Standalones and Fedora templates. The upgrade tool handles them the same way, by rewriting the repository file inside the qube.
- A backup made by a real 4.2 system.
- The graphical updater and the graphical restore tool.
- The upgrade tool without `--only-update`, as the guide prints it. Without that option it goes through every template and standalone and shuts down other running qubes first, which a shared lab does not allow.

## Files

- `logs/f03a.log`: install, backup, restore, update. `logs/f03b.log`: the upgrade guide's step and putting the lab back.
- `logs/out/`: the full output of the template installation, backup, restore, updater and upgrade tool.
- `logs/40-f03-key42.txt`: the 4.2 release key being checked against the master key. Its last lines copy the key into an earlier private lab that was too slow and was not used for this run.
- `logs/f03a-attempt1-keyring.log`: a first attempt that stopped at once because `qvm-template --keyring` is not used for this repository.
- `scripts/41c-f03-mainlab.sh`, `scripts/41d-f03-distupgrade.sh`, `scripts/40-f03-key42.sh`.
- `patch/`: both versions of the change (unsigned).
