# qubes-doc: six security-related documentation sections checked against Qubes OS 4.3.2

Six sections of the official documentation, on five pages, were followed as written on Qubes OS 4.3.2. The pages are from qubes-doc `main` at `43dfee9c` (9 Dec 2026). Two of the six findings are low-priority security issues, and both went upstream as pull requests. The other four are bugs without a security impact and stay in this tracker. Each folder is the record of one section: what it says, what happens, the patch and the raw logs.

| Page | What was found, kind and status |
|---|---|
| [01](01-connecttcp-single-port/README.md): firewall.rst, "Opening a single TCP port" | The examples allow every TCP port of the target qube; example 3's line never matches in the page's order. Security, low. Pull request [QubesOS/qubes-doc#1787](https://github.com/QubesOS/qubes-doc/pull/1787), merged by hand on 19 December 2026. |
| [02](02-emergency-restore-verify-first/README.md): backup-emergency-restore-v4.rst | Steps 6 and 8 extract backup data before scrypt has verified it. Security, low. Pull request [QubesOS/qubes-doc#1788](https://github.com/QubesOS/qubes-doc/pull/1788), open. |
| [03](03-restored-templates-old-repos/README.md): how-to-back-up-restore-and-migrate.rst | No word that templates restored from an older release keep that release's Qubes repositories ([qubes-issues#8701](https://github.com/QubesOS/qubes-issues/issues/8701)). Bug, medium. This tracker only. |
| [04](04-rpc-policy-filecopy/README.md): rpc-policy.rst | The example is shown under a file name that matches no service, so its rules never apply. Bug, low. This tracker only. |
| [05](05-firewall-settings-note/README.md): firewall.rst, Settings tab note | The note reads as if DNS and ICMP were blocked; the tab leaves them allowed ([qubes-issues#8892](https://github.com/QubesOS/qubes-issues/issues/8892)). Bug, low. This tracker only. |
| [06](06-verify-iso-validity/README.md): verifying-signatures.rst | The ISO section accepts any "Good signature" line, also from a key nobody authenticated. Bug, low, first rated security, low. This tracker only. |

The status is as of 19 December 2026. The two pull requests were opened on 14 December 2026 and revised on 15 December. Their current records are [QubesOS__qubes-doc__1787-connecttcp-one-port](../QubesOS__qubes-doc__1787-connecttcp-one-port/README.md) and [QubesOS__qubes-doc__1788-extract-only-verified-parts](../QubesOS__qubes-doc__1788-extract-only-verified-parts/README.md). The first versions of the two pull requests linked [QubesOS__qubes-doc__connecttcp-single-port](../QubesOS__qubes-doc__connecttcp-single-port/README.md) and [QubesOS__qubes-doc__emergency-restore-verify-first](../QubesOS__qubes-doc__emergency-restore-verify-first/README.md).

The other four stay here for these reasons:

- Items 03 and 05 are bugs without a security impact. New pull requests for such bugs were paused on 14 December 2026.
- Item 04 was kept in this tracker from the start.
- Item 06 was first rated a low-priority security issue. A review on 14 December 2026 rated it a documentation bug instead. `gpg2 -v --verify` prints `[unknown]` and its own warning for a key that nobody certified, and the page already spends most of its length on authenticating the keys. The folder README of item 06 still has the first rating.

Each security item says in its README on what grounds it is one: who the attacker is, what they control, which boundary is crossed, the precondition, and what was shown.

## Where the checks ran

- Items 01 and 04: bare-metal Qubes OS 4.3.2, KSM off.
- Item 02: backups made on bare-metal Qubes OS 4.3.2, restored with the page's commands in a Debian 13 container without Qubes tools.
- Items 03 and 05: Qubes OS 4.3.2 running nested under KVM, with network access for qubes. KSM was on at the host, and no result is a timing or memory figure.
- Item 06: a plain Ubuntu host with GnuPG 2.4.4 and the published 4.3.2 ISO.

Package versions were the same everywhere: `qubes-core-dom0-4.3.53`, `qubes-core-qrexec-dom0-4.3.15`, `qubes-manager-4.3.25`, `qubes-core-admin-client-4.3.36` in dom0, and `qubes-core-agent-4.3.48` and `qubes-core-qrexec-4.3.15` in the Fedora 44 template. On 14 Dec 2026 these were the newest builds in the Qubes 4.3 `current` and `security-testing` repositories. A dom0 update check with `security-testing` enabled offered only kernel packages ([`lab/14-update-check2.txt`](lab/14-update-check2.txt)).

## The patches

All patches apply on `main` at `43dfee9c` one after another. They build with Sphinx 8.1.3 in the mode Read the Docs uses for this repository (`-W`, warnings are errors) without a warning. The logs are in [`sphinx/`](sphinx/). The commits are unsigned.

## About these files

Each item's README notes where this independent re-check of a first pass over the same pages changed a claim:

- item 02: the exit status depends on which part was modified;
- item 03: now run live;
- item 05: the tab itself discloses the behaviour;
- item 06: the wording of the patch.

Lab-internal names were replaced consistently in the logs and scripts (`doc` in qube names, tags and paths), and host names and addresses were removed. Nothing else in the logs was edited.

Models used: tests by Claude Fable 5.2, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
