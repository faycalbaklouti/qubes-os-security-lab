#!/usr/bin/python3
"""Build the verifier's revised patches (03, 05, 06) as commits on qubes-doc main, one branch each.

Run on the lane host in the lane dir. Each revision replaces exact text of the page at main;
a missing match aborts, so a moved page can't be patched blindly.
"""
import pathlib
import subprocess
import sys

LANE = pathlib.Path('/srv/qubes-lab/runs/completion-20261212/EXP-U28-ver')
REPO = LANE / 'qubes-doc'
OUT = LANE / 'patches-v2'
AUTHOR = ['-c', 'user.name=faycalbaklouti', '-c', 'user.email=133955468+faycalbaklouti@users.noreply.github.com']


def git(*args, cwd=REPO):
    return subprocess.run(['git', *args], cwd=cwd, check=True, capture_output=True, text=True).stdout


def revise(branch, path, old, new, message):
    worktree = LANE / 'sphinx' / ('wt-' + branch)
    subprocess.run(['git', 'worktree', 'remove', '--force', str(worktree)], cwd=REPO, capture_output=True)
    git('worktree', 'add', '-q', '--detach', str(worktree), 'origin/main')
    page = worktree / path
    text = page.read_text(encoding='utf-8')
    if text.count(old) != 1:
        sys.exit('%s: expected exactly one match in %s, found %d' % (branch, path, text.count(old)))
    page.write_text(text.replace(old, new), encoding='utf-8')
    git(*AUTHOR, 'commit', '-q', '-a', '-m', message, cwd=worktree)
    git('branch', '-f', branch, git('rev-parse', 'HEAD', cwd=worktree).strip())
    OUT.mkdir(exist_ok=True)
    for stale in OUT.glob('*' + branch + '*'):
        stale.unlink()
    patch = git('format-patch', '-1', '--stdout', 'HEAD', cwd=worktree)
    (OUT / (branch + '.patch')).write_text(patch, encoding='utf-8')
    print(branch, git('log', '-1', '--format=%h %s', cwd=worktree).strip(), git('diff', '--shortstat', 'HEAD~1', cwd=worktree).strip())


revise(
    'v2-restore-old-templates',
    'user/how-to-guides/how-to-back-up-restore-and-migrate.rst',
    '6. When you are ready, click **Next**. Qubes will proceed to restore from your backup. Once the progress bar has completed, you may click **Finish**.\n',
    '6. When you are ready, click **Next**. Qubes will proceed to restore from your backup. Once the progress bar has completed, you may click **Finish**.\n'
    '\n'
    '.. important:: Templates and standalones restored from a backup made on an older Qubes OS release (for example after a clean installation of a newer release, or when migrating to a new machine) still use the Qubes OS package repositories of that older release. They keep updating without any warning, but their Qubes OS packages stop receiving updates when the older release reaches end of life. After restoring, switch them to the repositories of the installed release as described in the upgrade guide for that release (for Qubes OS 4.3: :ref:`upgrade the restored templates <upgrade-templates-4.3>`).\n',
    'backup: say that restored templates keep the old release\'s repositories\n'
    '\n'
    'Templates and standalones restored from a backup made on an older Qubes OS\n'
    'release keep that release\'s Qubes OS package repositories. The updater runs\n'
    'without a warning, but the Qubes OS packages in them stop getting updates\n'
    'once the older release is end of life (QubesOS/qubes-issues#8701).\n'
    '\n'
    'The upgrade guide for 4.3 has the step that fixes this, but the restore\n'
    'instructions, which the migration section also sends readers to, do not\n'
    'mention it. Add a note there that points to that step.\n',
)

revise(
    'v2-firewall-settings-note',
    'user/security-in-qubes/firewall.rst',
    '.. note:: ICMP and DNS are not accessible with this method, but can be changed via the :program:`qvm-firewall` program.\n',
    '.. note:: This tab is a simplified firewall configuration. When you limit a qube\'s outgoing connections here, DNS requests to the Qubes DNS servers and all ICMP (for example ``ping``) stay allowed, as the note at the bottom of the tab says. These two rules are not shown in the list of addresses; use the :program:`qvm-firewall` program to see, change or remove them.\n',
    'firewall: say plainly that the Settings tab leaves DNS and ICMP allowed\n'
    '\n'
    'The note under the screenshot says ICMP and DNS are "not accessible with\n'
    'this method", which can be read as "blocked". The tab itself says "All DNS\n'
    'requests and ICMP (pings) will be allowed", and it writes two accept rules\n'
    'for them that it does not list (QubesOS/qubes-issues#8892).\n'
    '\n'
    'Use the tab\'s own meaning in the note and say where the two rules can be\n'
    'seen and removed.\n',
)

revise(
    'v2-verify-iso-validity',
    'project-security/verifying-signatures.rst',
    '   $ gpg2 -v --verify Qubes-RX-x86_64.iso.asc Qubes-RX-x86_64.iso\n'
    '   gpg: armor header: Version: GnuPG v1\n'
    '   gpg: Signature made <TIME> using RSA key ID 03FA5082\n'
    '   gpg: using PGP trust model\n'
    '   gpg: Good signature from "Qubes OS Release X Signing Key"\n'
    '   gpg: binary signature, digest algorithm SHA256\n'
    '\n'
    '\n'
    'This is just an example, so the output you receive will not look exactly the same. What matters is the line that says ``Good signature from "Qubes OS Release X Signing Key"``. This confirms that the signature on the ISO is good.\n',
    '   $ gpg2 -v --verify Qubes-RX-x86_64.iso.asc Qubes-RX-x86_64.iso\n'
    '   gpg: Signature made <TIME>\n'
    '   gpg:                using RSA key XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX\n'
    '   gpg: using pgp trust model\n'
    '   gpg: Good signature from "Qubes OS Release X Signing Key" [full]\n'
    '   gpg: binary signature, digest algorithm SHA512, key algorithm rsa4096\n'
    '\n'
    '\n'
    'This is just an example, so the output you receive will not look exactly the same. What matters is the line that says ``Good signature from "Qubes OS Release X Signing Key" [full]`` (or ``[ultimate]``). This confirms that the signature on the ISO is good.\n'
    '\n'
    'If that line ends with ``[unknown]`` instead, or gpg also prints ``WARNING: This key is not certified with a trusted signature!``, do not rely on it. Either you have not finished authenticating the RSK as described above, or the signature was made by a different key that merely has the same name. gpg prints ``Good signature`` in both cases, so this output proves nothing about the ISO.\n',
    'verifying-signatures: a good ISO signature must come from an authenticated key\n'
    '\n'
    'The ISO section says that what matters is the line\n'
    '\'Good signature from "Qubes OS Release X Signing Key"\'. gpg prints that line\n'
    'for any key with that user ID, including one nobody authenticated, and exits\n'
    'with status 0. Only the validity in brackets ([full] or [unknown]) and the\n'
    '"not certified with a trusted signature" warning tell the cases apart, and\n'
    'the sample output on the page is from GnuPG 1 and shows no validity.\n'
    '\n'
    'Show current gpg output with the validity, as the re-verify section already\n'
    'does, and say what an [unknown] result means.\n',
)
