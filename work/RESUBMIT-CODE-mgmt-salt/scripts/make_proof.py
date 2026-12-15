import pathlib
import re
import shutil
import sys

LANE = pathlib.Path('/srv/lanes/RESUBMIT-CODE-mgmt-salt')
LOGS = LANE / 'e2e-logs'
OUT = pathlib.Path(sys.argv[1])

RENAMES = [
    ('disp-mgmt-e2e-rcms-accounting-a', 'disp-mgmt-accounting-archive-20'),
    ('e2e-rcms-accounting-archive-25', 'accounting-archive-2025-part-1'),
    ('e2e-rcms-wstemplate18', 'test-workstation-tpl1'),
    ('/root/e2e/RESUBMIT-CODE-mgmt-salt', '/root/test'),
    ('e2e-rcms-', ''),
    ('RESUBMIT-CODE-mgmt-salt', 'test-run'),
    ('/root/e2e/LOCK', '/root/test.lock'),
    ('/root/e2e/SWAP.log', '/root/test-swap.log'),
]
SCRIPT_RENAMES = [
    ('/root/e2e/RESUBMIT-CODE-mgmt-salt', '/root/pr50-test'),
    ('/root/e2e/LOCK.display', '/root/pr50-test.display.lock'),
    ('/root/e2e/LOCK', '/root/pr50-test.lock'),
    ('/root/e2e/SWAP.log', '/root/pr50-test-swap.log'),
    ('RESUBMIT-CODE-mgmt-salt', 'pr50-test'),
    ('e2e-rcms-', 'pr50-'),
]
HOST_CHECK = re.compile(r'^\[ "\$\(cat /proc/sys/kernel/random/boot_id\)" = "[0-9a-f-]{36}" \].*\n', re.M)
HEADER = re.compile(r'^# host=dom0 boot_id=\S+ date=(\S+)$')
OTHER_TESTS = re.compile(r'^ - e2e-(?!rcms-)\S+$')
OTHER_LANES = re.compile(r'^\d{4}-\d\d-\d\dT\S+Z (?!RESUBMIT-CODE-mgmt-salt )[A-Z][A-Z0-9]*-\S+ ')
dropped = []

FOLDS = [
    ('Before: qubes-mgmt-salt-admin-tools 4.2.4-1 as shipped, then main (f3619c8a)',
     ['restore-.log', 'arm-stock.log', 'arm-main.log', 'running-main.log']),
    ('After: this PR', ['arm-fix.log', 'running-fix.log', 'removed-fix.log']),
    ('This PR reverted (same file as main)', ['arm-revert.log']),
    ('Normal use with this PR',
     ['normal-fix.log', 'templates-fix.log', 'twice-fix.log', 'pair-fix.log', 'multi-fix.log']),
    ('Failures before and while the DispVM runs, with this PR',
     ['prestart-fix-configure.log', 'prestart-fix-policy.log', 'startfail-fix-unusable-template.log',
      'startfail-fix-no-memory.log', 'startfail-fix-qrexec-timeout.log', 'dies-fix.log']),
    ('Interrupted and killed runs with this PR',
     ['interrupt-fix-while-the-DispVM-is-created.log', 'interrupt-fix-while-the-DispVM-starts.log',
      'interrupt-fix-while-salt-runs.log', 'sigkill-fix.log']),
]
NOT_PUBLISHED = ('startfail-main-dies-at-boot.log', 'swap-log-lines.txt')
NOISE = re.compile(
    r'DeprecationWarning: codecs\.open\(\) is deprecated|with codecs\.open\(template, encoding=SLS_ENCODING\)'
    r'|UserWarning: resource_tracker: There appear to be|^\s*warnings\.warn\($')


def public(text):
    lines = []
    for line in text.splitlines():
        if OTHER_TESTS.match(line) or OTHER_LANES.match(line):
            dropped.append(line)
            continue
        match = HEADER.match(line)
        if match:
            line = '# date=' + match.group(1)
        for old, new in RENAMES:
            line = line.replace(old, new)
        lines.append(line.rstrip())
    return '\n'.join(lines).strip('\n') + '\n'


def without_noise(text):
    return '\n'.join(line for line in text.splitlines() if not NOISE.search(line)) + '\n'


if OUT.exists():
    shutil.rmtree(OUT)
(OUT / 'logs').mkdir(parents=True)
(OUT / 'scripts').mkdir()
(OUT / 'build').mkdir()

published = {}
for path in sorted(LOGS.iterdir()):
    if path.is_dir() or path.name.startswith('chain-') or path.name in NOT_PUBLISHED:
        continue
    text = public(path.read_text(errors='replace'))
    published[path.name] = text
    (OUT / 'logs' / path.name).write_text(text)

parts = []
titles = []
missing = []
for title, names in FOLDS:
    bodies = []
    for name in names:
        if name not in published:
            missing.append(name)
            continue
        bodies.append(without_noise(published[name]).strip('\n'))
    if bodies:
        titles.append(title)
        parts.append('<details><summary>%s</summary>\n\n```\n%s\n```\n\n</details>' % (title, '\n\n'.join(bodies)))
traces = '\n\n'.join(parts) + '\n'
(OUT / 'traces.md').write_text(traces)

for path in sorted((LANE / 'e2e').iterdir()):
    if path.suffix in ('.sh', '.py') or path.name == 'qubes.SaltLinuxVM':
        text = HOST_CHECK.sub('', path.read_text())
        for old, new in SCRIPT_RENAMES:
            text = text.replace(old, new)
        (OUT / 'scripts' / path.name).write_text(text)
        (OUT / 'scripts' / path.name).chmod(path.stat().st_mode & 0o777)
for name in ('build-rpms.sh', 'verify-rpms.sh', 'lint.sh', 'Containerfile'):
    shutil.copy(LANE / 'build' / name, OUT / 'build' / name)
shutil.copy(LANE / 'build' / 'out' / 'verify-rpms.log', OUT / 'build' / 'verify-rpms.log')
for name in ('pylint-main.txt', 'pylint-fix.txt'):
    shutil.copy(LANE / 'work' / 'lint' / 'out' / name, OUT / 'build' / name)
patches = sorted((LANE / 'PR-50').glob('0001-*.patch'))
shutil.copy(patches[0], OUT / 'fix.patch')

print('logs published: %d' % len(published))
print('traces.md: %d characters, %d folds' % (len(traces), len(parts)))
for title, chunk in zip(titles, parts):
    print('  %6d  %s' % (len(chunk), title))
print('lines naming other tests\' qubes dropped: %d' % len(dropped))
if missing:
    print('missing logs:', ' '.join(missing))
everything = ''.join(published.values())
leaks = sorted(set(re.findall(r'e2e-(?!state-ok)[a-z0-9-]+|RESUBMIT[A-Za-z0-9-]*|boot_id=\S+|/root/e2e\S*', everything)))
print('lab names left in the logs:', leaks if leaks else 'none')
