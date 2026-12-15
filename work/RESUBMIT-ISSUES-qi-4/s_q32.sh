#!/bin/bash
cd /srv/qubes-lab/repos/qubes-core-qrexec
V=205db68abd6d89dff1bc03bce8ce0c88749b7248
git show $V:qrexec/policy/admin.py | grep -n -E 'chmod|chown|0o6|0o7|grp|getgrnam|qubes.*group|umask|mode' | head -20
git show $V:qrexec/policy/admin.py | cat -n | sed -n '/def _common_replace/,/^ *[0-9]*	    def [a-z_]*(/p' | head -40
