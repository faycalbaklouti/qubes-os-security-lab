#!/usr/bin/python3
import os
import sys

L = '/srv/lanes/RESUBMIT-CODE-doc'
PF = {
    '1787': L + '/proof-for-publish/QubesOS__qubes-doc__1787-connecttcp-one-port',
    '1788': L + '/proof-for-publish/QubesOS__qubes-doc__1788-extract-only-verified-parts',
}
FOLDS = {
    '1787': [
        ("Page as written: port 8443 is reached under example 1 and example 2, and example 3's port 445 goes to mytcp-service",
         [('logs/connecttcp.txt', 2, 114)]),
        ('With this change: port 8443 is refused under both rules, and examples 1 to 4 work',
         [('logs/connecttcp.txt', 116, 229)]),
        ('Change reverted: port 8443 is reached again, and port 445 goes to mytcp-service again',
         [('logs/connecttcp.txt', 231, 278)]),
        ('Documentation build: 0 warnings on main and with this change',
         [('logs/sphinx-build.txt', 1, None)]),
    ],
    '1788': [
        ('Page as written: a bit flipped in the last part ends up in the complete private.img, and step 8 exits with status 0',
         [('logs/10-restore.txt', 276, 299)]),
        ('With this change: the same backup stops at the modified part, exit status 2, no changed byte in what was extracted',
         [('logs/10-restore.txt', 301, 321)]),
        ('Change reverted: the complete image with a changed byte and exit status 0 again',
         [('logs/10-restore.txt', 323, 338)]),
        ('All 56 modified runs, two lines each: page as written and with this change',
         [('logs/20-flips-compressed.txt', 1, None), ('logs/21-flips-uncompressed.txt', 1, None), ('logs/30-step6.txt', 1, None)]),
        ('Normal use: untouched backups in three compression modes, dash and bash, a wrong passphrase, a mistyped directory',
         [('logs/10-restore.txt', 2, 274), ('logs/10-restore.txt', 340, 418)]),
        ('Documentation build: 0 warnings on main and with this change',
         [('logs/sphinx-build.txt', 1, None)]),
    ],
}

pr = sys.argv[1]
out = []
for summary, parts in FOLDS[pr]:
    body = []
    for path, first, last in parts:
        lines = open(os.path.join(PF[pr], path)).read().split('\n')
        if lines and lines[-1] == '':
            lines.pop()
        chunk = lines[first - 1:last]
        while chunk and not chunk[0].strip():
            chunk.pop(0)
        while chunk and not chunk[-1].strip():
            chunk.pop()
        assert chunk, (path, first, last)
        assert not any(l.startswith('```') for l in chunk), path
        if len(parts) > 1:
            body.append('# %s%s' % (path, '' if (first == 1 and last is None) else ', lines %d-%d' % (first, last)))
        body.extend(chunk)
        body.append('')
    while body and not body[-1].strip():
        body.pop()
    out.append('<details><summary>%s</summary>\n\n```\n%s\n```\n\n</details>\n' % (summary, '\n'.join(body)))
text = '\n'.join(out)
open(os.path.join(L, 'PR-' + pr, 'traces.md'), 'w').write(text)
print('PR %s: %d folds, %d characters' % (pr, len(out), len(text)))
