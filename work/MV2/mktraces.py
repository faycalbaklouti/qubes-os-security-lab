#!/usr/bin/python3
# Builds traces.md for each MV2 proof folder from the raw run logs (verbatim).
import os, re
L = '/srv/qubes-lab/runs/completion-20261212/MV2/proof'
ANSI = re.compile(r'\x1b\[[0-9;]*m')

def block(summary, cmd, files):
    out = ['<details><summary>%s</summary>' % summary, '', '```text']
    if cmd:
        out.append('$ ' + cmd)
    for f in files:
        t = ANSI.sub('', open(f, errors='replace').read()).replace('\r', '')
        out.append(t.rstrip('\n'))
    out += ['```', '', '</details>', '']
    return '\n'.join(out)

def write(name, blocks):
    p = os.path.join(L, name, 'traces.md')
    with open(p, 'w') as fh:
        fh.write('\n'.join(blocks))
    print(name, os.path.getsize(p))

n = 'mirage__qubes-mirage-firewall__242-mv2'; o = os.path.join(L, n, 'raw/out')
b = []
for k, lab in (('base', 'main 1c582c8 (a2be6be5)'), ('new', 'this branch 39f771f (1dca37bb)')):
    b.append(block('#238 rules, %s' % lab,
                   'case.sh e2e-mv2-fw-%s A-238-%s rules-A 0 $PROBES_A    # accept proto=udp specialtarget=dns; drop' % (k, k),
                   [os.path.join(o, 'A-238-%s/run.txt' % k)]))
for k, lab in (('base', 'main'), ('new', 'this branch')):
    b.append(block('Unresolved drop rule, DNS silent (unchanged), %s' % lab,
                   'case.sh e2e-mv2-fw-%s B-dnsdown-%s rules-B 1 $PROBES_B    # drop dsthost=evil.example; accept' % (k, k),
                   [os.path.join(o, 'B-dnsdown-%s/run.txt' % k)]))
for k, lab in (('base', 'main'), ('new', 'this branch')):
    b.append(block('Regression: default rules and live qvm-firewall reload, %s' % lab,
                   'case.sh e2e-mv2-fw-%s C-normal-%s - 0 $PROBES_C; reload.sh C-normal-%s' % (k, k, k),
                   [os.path.join(o, 'C-normal-%s/run.txt' % k), os.path.join(o, 'C-normal-%s/reload.txt' % k)]))
write(n, b)

n = 'palainp__qubes-mirage-dnshole__13-mv2'; o = os.path.join(L, n, 'raw/out')
write(n, [block('main 2ea93b7 (59ae6ee6)', 'run_dnshole.sh   # pass base', [os.path.join(o, 'base/run.txt')]),
          block('this branch 2be745d (3810301c)', 'run_dnshole.sh   # pass new', [os.path.join(o, 'new/run.txt')])])

n = 'reynir__qubes-mirage-ssh-agent__20-mv2'; o = os.path.join(L, n, 'raw/out')
write(n, [block('master d25eb2a (55e9580e)', 'run_ssh.sh   # pass base', [os.path.join(o, 'base/run.txt')]),
          block('this branch 4ca0c4d (93d37a92)', 'run_ssh.sh   # pass new', [os.path.join(o, 'new/run.txt')])])

n = 'mirage__mirage-qubes__84-mv2'; o = os.path.join(L, n, 'raw/out')
if os.path.isdir(o):
    b = []
    for k, lab in (('base', 'main 9196ab9'), ('new', 'this branch bd97c03')):
        b.append(block('QubesDB and GUI cases, %s' % lab, 'run_mq84.sh   # db/gui cases, pass %s' % k,
                       [os.path.join(o, k, f) for f in ('db_nonul64.txt', 'db_neg.txt', 'gui_clipboard.txt', 'gui_neg.txt')]))
        b.append(block('qrexec cases, %s' % lab, 'run_rexec.sh   # rexec cases, pass %s' % k,
                       [os.path.join(o, k, f) for f in ('rexec_readlines.txt', 'rexec_negframe.txt')]))
    for k, lab in (('base', 'main'), ('new', 'this branch')):
        b.append(block('Regression: qubes-mirage-firewall as ProxyVM, built against %s' % lab,
                       'run_mq84.sh   # part 2, pass %s' % k, [os.path.join(o, 'fw-regression-%s/run.txt' % k)]))
    write(n, b)
