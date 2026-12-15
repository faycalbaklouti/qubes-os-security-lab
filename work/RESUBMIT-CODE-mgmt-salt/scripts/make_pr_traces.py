import pathlib
import sys

LANE = pathlib.Path('/srv/lanes/RESUBMIT-CODE-mgmt-salt')
LOGS = LANE / 'proof-for-publish' / 'QubesOS__qubes-mgmt-salt__50' / 'logs'
OUT = LANE / 'PR-50' / 'traces.md'

FOLDS = [
    ('Before: the shipped 4.2.4-1 package and main give the restored qube root in work and work\'s pillar',
     ['arm-stock.log', 'arm-main.log', 'running-main.log']),
    ('With this change: qubesctl refuses the taken name, no root file, no pillar copy',
     ['arm-fix.log', 'running-fix.log', 'removed-fix.log']),
    ('This change reverted: root in work and the pillar copy again',
     ['arm-revert.log']),
    ('Normal use with this change',
     ['normal-fix.log', 'twice-fix.log', 'pair-fix.log']),
    ('A start that fails for lack of memory, and Ctrl-C during the start, with this change',
     ['startfail-fix-no-memory.log', 'interrupt-fix-while-the-DispVM-starts.log', 'probe-fix.log']),
]

parts = []
for summary, files in FOLDS:
    body = []
    for name in files:
        text = (LOGS / name).read_text()
        if '```' in text:
            sys.exit('fence inside ' + name)
        body.append('==> logs/{} <==\n{}'.format(name, text.rstrip('\n')))
    parts.append('<details>\n<summary>{}</summary>\n\n```\n{}\n```\n\n</details>\n'.format(
        summary, '\n\n'.join(body)))
OUT.write_text('\n'.join(parts))
print('{} characters, {} folds'.format(len(OUT.read_text()), len(FOLDS)))
