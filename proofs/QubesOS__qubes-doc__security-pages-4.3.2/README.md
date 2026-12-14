# qubes-doc: six security-related pages checked against Qubes OS 4.3.2

Six pages of the official documentation were followed as written on Qubes OS 4.3.2 (qubes-doc `main` at `43dfee9c`, 9 Dec 2026). Each folder is the record for one page: what the page says, what happens, the patch, and the raw logs.

| Page | What was found | Kind | Where it goes | Record |
|---|---|---|---|---|
| `firewall.rst`, "Opening a single TCP port" | The examples allow every TCP port of the target qube; example 3's line never matches in the page's order. | security, low | pull request | [README](01-connecttcp-single-port/README.md) |
| `backup-emergency-restore-v4.rst` | Steps 6 and 8 extract backup data before scrypt has verified it. | security, low | pull request | [README](02-emergency-restore-verify-first/README.md) |
| `how-to-back-up-restore-and-migrate.rst` | No word that templates restored from an older release keep that release's Qubes repositories (qubes-issues#8701). | bug, medium | pull request | [README](03-restored-templates-old-repos/README.md) |
| `rpc-policy.rst` | The example is shown under a file name that matches no service, so its rules never apply. | bug, low | this tracker only | [README](04-rpc-policy-filecopy/README.md) |
| `firewall.rst`, Settings tab note | The note reads as if DNS and ICMP were blocked; the tab leaves them allowed (qubes-issues#8892). | bug, low | pull request | [README](05-firewall-settings-note/README.md) |
| `verifying-signatures.rst` | The ISO section accepts any "Good signature" line, also from a key nobody authenticated. | security, low | pull request | [README](06-verify-iso-validity/README.md) |

Each security item says in its README on what grounds it is one: who the attacker is, what they control, which boundary is crossed, the precondition, and what was shown.

## Where the checks ran

- Items 01 and 04: bare-metal Qubes OS 4.3.2, KSM off.
- Item 02: backups made on bare-metal Qubes OS 4.3.2, restored with the page's commands in a Debian 13 container without Qubes tools.
- Items 03 and 05: a nested Qubes OS 4.3.2 lab with network access for qubes (KSM on at the host; no timing claims).
- Item 06: a plain Ubuntu host with GnuPG 2.4.4 and the published 4.3.2 ISO.

Package versions were the same everywhere: `qubes-core-dom0-4.3.53`, `qubes-core-qrexec-dom0-4.3.15`, `qubes-manager-4.3.25`, `qubes-core-admin-client-4.3.36` in dom0, and `qubes-core-agent-4.3.48` and `qubes-core-qrexec-4.3.15` in the Fedora 44 template. On 14 Dec 2026 these were the newest builds in the Qubes 4.3 `current` and `security-testing` repositories. A dom0 update check with `security-testing` enabled offered only kernel packages (`lab/14-update-check2.txt`).

## The patches

All patches apply on `main` at `43dfee9c` one after another and build with Sphinx 8.1.3 in the mode Read the Docs uses for this repository (`-W`, warnings are errors) without a warning. Logs are in `sphinx/`. The commits are unsigned.

## About these files

This is an independent re-check of a first pass over the same pages. Where the re-check changed a claim, the item's README says so: item 02 (the exit status depends on which part was modified), item 03 (now run live), item 05 (the tab itself discloses the behaviour), item 06 (wording of the patch).

Lab-internal names were replaced consistently in the logs and scripts (`doc` in qube names, tags and paths), and host names and addresses were removed. Nothing else in the logs was edited.
