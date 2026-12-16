#!/usr/bin/env python3
"""Print the fix state of XSA-533..541 for Qubes OS R4.3 and R4.4 from public sources.

Sources: the Qubes package repositories, the qubes-vmm-xen and qubes-secpack
branches, and the Qubes XSA tracker page. Needs python3 and the zstd tool.
"""
import datetime
import json
import re
import subprocess
import urllib.request
import xml.etree.ElementTree as ET

NS = {'r': 'http://linux.duke.edu/metadata/repo',
      'c': 'http://linux.duke.edu/metadata/common'}
REPOS = ['r4.3/current/dom0/fc41', 'r4.3/security-testing/dom0/fc41',
         'r4.3/current-testing/dom0/fc41', 'rdevel/current-testing/host/fc41']
RAW = 'https://raw.githubusercontent.com/QubesOS/'


def get(url):
    with urllib.request.urlopen(url, timeout=60) as resp:
        return resp.read()


def utc(ts):
    return datetime.datetime.fromtimestamp(int(ts), datetime.UTC).strftime('%Y-%m-%d %H:%M')


print('checked', datetime.datetime.now(datetime.UTC).strftime('%Y-%m-%dT%H:%M:%SZ'))

print('\n=== xen-hypervisor in the Qubes package repositories (newest three)')
for repo in REPOS:
    base = 'https://yum.qubes-os.org/' + repo + '/'
    root = ET.fromstring(get(base + 'repodata/repomd.xml'))
    primary = [d for d in root.findall('r:data', NS) if d.get('type') == 'primary'][0]
    href = primary.find('r:location', NS).get('href')
    data = get(base + href)
    if href.endswith('.zst'):
        data = subprocess.run(['zstd', '-dc'], input=data, capture_output=True, check=True).stdout
    found = []
    sums = []
    for pkg in ET.fromstring(data).findall('c:package', NS):
        if pkg.find('c:name', NS).text == 'xen-hypervisor':
            ver = pkg.find('c:version', NS)
            found.append('%s-%s' % (ver.get('ver'), ver.get('rel')))
            sums.append('    %s  %s' % (pkg.find('c:checksum', NS).text,
                                       pkg.find('c:location', NS).get('href').split('/')[-1]))
    print('%-34s metadata %s  %s' % (repo, utc(primary.find('r:timestamp', NS).text),
                                      ', '.join(found[-3:]) or '(none)'))
    if repo == 'r4.3/security-testing/dom0/fc41':
        print('\n'.join(sums[-3:]))

print('\n=== branch heads')
for repo, refs in (('qubes-vmm-xen', ['refs/heads/release4.3', 'refs/heads/main']),
                   ('qubes-secpack', ['refs/heads/main'])):
    out = subprocess.run(['git', 'ls-remote', 'https://github.com/QubesOS/%s.git' % repo] + refs,
                         capture_output=True, text=True, check=True).stdout
    for line in out.splitlines():
        print(repo, line)

print('\n=== XSA patch lines in xen.spec.in')
for branch in ('release4.3', 'main'):
    spec = get(RAW + 'qubes-vmm-xen/%s/xen.spec.in' % branch).decode()
    lines = [l for l in spec.splitlines() if re.match(r'Patch\d+: .*xsa5(3[3-9]|4[01]|52)', l)]
    print(branch, lines or '(no patch line for XSA-533..541 or XSA-552)')

print('\n=== QSB-130 and QSB-131 (qubes-secpack main)')
for qsb in ('qsb-130-2026.txt', 'qsb-131-2026.txt'):
    text = get(RAW + 'qubes-secpack/main/QSBs/' + qsb).decode()
    body = [l.strip() for l in text.splitlines() if l.strip()]
    print(qsb, '|', body[1], '|', body[2])
    for l in body:
        if l.startswith('- Xen packages'):
            print('   ', l)

print('\n=== public_time in https://xenbits.xen.org/xsa/xsa.json')
xsas = {int(e['xsa']): e for e in json.loads(get('https://xenbits.xen.org/xsa/xsa.json'))[0]['xsas']}
for num in (533, 534, 536, 537, 538, 539, 540, 541, 552):
    print('XSA-%d %s UTC  version %s  %s' % (num, xsas[num]['public_time'], xsas[num]['version'],
                                            xsas[num]['title']))

print('\n=== Qubes XSA tracker rows (https://www.qubes-os.org/security/xsa/)')
page = get('https://www.qubes-os.org/security/xsa/').decode()
for num, row in re.findall(r'<tr[^>]*id="(\d+)"[^>]*>(.*?)</tr>', page, re.S):
    if 533 <= int(num) <= 552:
        cells = re.sub(r'\s+', ' ', re.sub(r'<[^>]+>|&nbsp;', ' ', row)).strip()
        print(cells)
