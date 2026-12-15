#!/usr/bin/env python3
"""Download repodata (primary + updateinfo) for the repos an earlier audit lane compares against and
write one TSV per repo: name, epoch, version, release, arch, buildtime, sourcerpm."""
import gzip, lzma, subprocess, sys, os, urllib.request, xml.etree.ElementTree as ET, json, time

REPOS = {
    'f41-release': 'https://archives.fedoraproject.org/pub/archive/fedora/linux/releases/41/Everything/x86_64/os/',
    'f41-updates': 'https://archives.fedoraproject.org/pub/archive/fedora/linux/updates/41/Everything/x86_64/',
    'f42-updates': 'https://archives.fedoraproject.org/pub/archive/fedora/linux/updates/42/Everything/x86_64/',
    'f43-updates': 'https://dl.fedoraproject.org/pub/fedora/linux/updates/43/Everything/x86_64/',
    'f44-updates': 'https://dl.fedoraproject.org/pub/fedora/linux/updates/44/Everything/x86_64/',
    'f45-updates': 'https://dl.fedoraproject.org/pub/fedora/linux/updates/45/Everything/x86_64/',
    'qubes-r4.3-current': 'https://yum.qubes-os.org/r4.3/current/dom0/fc41/',
    'qubes-r4.3-current-testing': 'https://yum.qubes-os.org/r4.3/current-testing/dom0/fc41/',
    'qubes-r4.3-security-testing': 'https://yum.qubes-os.org/r4.3/security-testing/dom0/fc41/',
}
NS = {'r': 'http://linux.duke.edu/metadata/repo', 'c': 'http://linux.duke.edu/metadata/common',
      'rpm': 'http://linux.duke.edu/metadata/rpm'}
OUT = sys.argv[1] if len(sys.argv) > 1 else 'repometa'
os.makedirs(OUT, exist_ok=True)


def fetch(url):
    for attempt in range(4):
        try:
            with urllib.request.urlopen(url, timeout=120) as r:
                return r.read()
        except Exception as e:
            err = e
            time.sleep(3 * (attempt + 1))
    raise err


def decompress(data, href):
    if href.endswith('.gz'):
        return gzip.decompress(data)
    if href.endswith('.xz'):
        return lzma.decompress(data)
    if href.endswith('.zst'):
        return subprocess.run(['zstd', '-dc'], input=data, capture_output=True, check=True).stdout
    return data


log = {}
for name, base in REPOS.items():
    try:
        repomd_raw = fetch(base + 'repodata/repomd.xml')
    except Exception as e:
        log[name] = f'ERROR repomd: {e}'
        continue
    open(f'{OUT}/{name}.repomd.xml', 'wb').write(repomd_raw)
    repomd = ET.fromstring(repomd_raw)
    rev = repomd.findtext('r:revision', namespaces=NS)
    entries = {d.get('type'): d.find('r:location', NS).get('href') for d in repomd.findall('r:data', NS)}
    info = {'base': base, 'revision': rev, 'types': sorted(entries)}
    if 'primary' in entries:
        prim = decompress(fetch(base + entries['primary']), entries['primary'])
        rows = []
        for pkg in ET.fromstring(prim).findall('c:package', NS):
            v = pkg.find('c:version', NS)
            t = pkg.find('c:time', NS)
            fmt = pkg.find('c:format', NS)
            src = fmt.findtext('rpm:sourcerpm', default='', namespaces=NS) if fmt is not None else ''
            rows.append('\t'.join([pkg.findtext('c:name', namespaces=NS), v.get('epoch'), v.get('ver'), v.get('rel'),
                                   pkg.findtext('c:arch', namespaces=NS), t.get('build'), src]))
        open(f'{OUT}/{name}.primary.tsv', 'w').write('\n'.join(sorted(rows)) + '\n')
        info['packages'] = len(rows)
    if 'updateinfo' in entries:
        ui = decompress(fetch(base + entries['updateinfo']), entries['updateinfo'])
        open(f'{OUT}/{name}.updateinfo.xml', 'wb').write(ui)
        info['updateinfo_bytes'] = len(ui)
    log[name] = info
json.dump(log, open(f'{OUT}/repos.json', 'w'), indent=1)
print(json.dumps(log, indent=1))
