#!/usr/bin/python3
"""Write one of the crafted repo artifacts: mkzip.py CASE OUT.zip"""

import stat
import sys
import zipfile


def entry(name, mode):
    info = zipfile.ZipInfo(name)
    info.create_system = 3
    info.external_attr = mode << 16
    return info


def reg(z, name, data):
    z.writestr(entry(name, stat.S_IFREG | 0o644), data)


def link(z, name, target):
    z.writestr(entry(name, stat.S_IFLNK | 0o777), target)


CASES = {
    # the whole archive is one entry: "repo" is a link to a server directory
    'repo-is-link-to-state-dir':
        lambda z: link(z, 'repo', '/var/lib/openqa/db'),
    'repo-is-link-to-api-dir':
        lambda z: link(z, 'repo', '/var/lib/openqa/share/tests/qubesos/api'),
    # a normal looking repo with links to server files and to /etc
    'links-to-server-files':
        lambda z: (reg(z, 'repo/key.pub', 'KEY\n'),
                   link(z, 'repo/database.ini', '/etc/openqa/database.ini'),
                   link(z, 'repo/openqa.ini', '/etc/openqa/openqa.ini'),
                   link(z, 'repo/etc', '/etc')),
    # unzip fails on the second entry after it made the link
    'link-then-unzip-error':
        lambda z: (link(z, 'leak', '/etc/openqa/openqa.ini'),
                   reg(z, 'leak/x', 'x\n'), reg(z, 'repo/key.pub', 'KEY\n')),
    'no-repo-directory':
        lambda z: reg(z, 'other/file', 'x\n'),
}

with zipfile.ZipFile(sys.argv[2], 'w') as archive:
    CASES[sys.argv[1]](archive)
