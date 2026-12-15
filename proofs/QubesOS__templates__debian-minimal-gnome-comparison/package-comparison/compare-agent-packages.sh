#!/bin/bash
# Compare the files of the published qubes-core-agent packages for Debian 13
# (trixie) and Fedora 44 from the Qubes OS R4.3 repositories.
# Needs: curl, dpkg-deb, rpm2cpio, cpio, zstd, python3. Runs anywhere; no qube needed.
set -euo pipefail
VER=${VER:-4.3.48}
W=${W:-$PWD/work}
mkdir -p "$W/deb" "$W/rpm" "$W/x-deb" "$W/x-rpm"
date -u +'run %Y-%m-%dT%H:%M:%SZ'

DEB=https://deb.qubes-os.org/r4.3/vm
for dist in trixie trixie-testing trixie-securitytesting; do
    curl -fsS -m 120 -o "$W/Packages-$dist.gz" "$DEB/dists/$dist/main/binary-amd64/Packages.gz" || { echo "no index for $dist"; continue; }
    curl -fsS -m 60 "$DEB/dists/$dist/Release" | grep -E '^(Codename|Date):' | tr '\n' ' '; echo
done

python3 - "$W" "$VER" <<'PY'
import gzip, glob, os, sys
w, ver = sys.argv[1], sys.argv[2]
pick = {}
for f in sorted(glob.glob(os.path.join(w, 'Packages-*.gz'))):
    dist = os.path.basename(f)[len('Packages-'):-3]
    for stanza in gzip.open(f, 'rt', errors='replace').read().split('\n\n'):
        d = dict(l.split(': ', 1) for l in stanza.splitlines() if ': ' in l and not l.startswith(' '))
        n, v = d.get('Package', ''), d.get('Version', '')
        if n.startswith('qubes-core-agent') and not n.endswith('-dbgsym') and v.startswith(ver + '-'):
            pick.setdefault(n, (dist, v, d['Filename'], d['SHA256']))
with open(os.path.join(w, 'deb-list.tsv'), 'w') as out:
    for n in sorted(pick):
        out.write('\t'.join((n,) + pick[n]) + '\n')
print('deb packages at', ver, ':', len(pick))
PY

while IFS=$'\t' read -r name dist ver file sha; do
    out="$W/deb/$(basename "$file")"
    [ -s "$out" ] || curl -fsS -m 300 -o "$out" "$DEB/$file"
    got=$(sha256sum "$out" | cut -d' ' -f1)
    if [ "$got" = "$sha" ]; then ok=index-sha256-ok; else ok=INDEX-SHA256-MISMATCH; fi
    echo "deb $name $ver ($dist) $got $ok"
    dpkg-deb -x "$out" "$W/x-deb"
done < "$W/deb-list.tsv"

YUM=https://yum.qubes-os.org/r4.3
: > "$W/rpm-list.tsv"
for repo in current current-testing security-testing; do
    base="$YUM/$repo/vm/fc44"
    primary=$(curl -fsS -m 60 "$base/repodata/repomd.xml" | tr '\n' ' ' | grep -o -E 'repodata/[0-9a-f]+-primary\.xml\.[a-z0-9]+' | head -1) || true
    [ -n "$primary" ] || { echo "no primary index in $repo"; continue; }
    curl -fsS -m 120 -o "$W/primary-$repo" "$base/$primary"
    case "$primary" in *.zst) zstd -dc "$W/primary-$repo" ;; *.gz) gzip -dc "$W/primary-$repo" ;; *.xz) xz -dc "$W/primary-$repo" ;; esac > "$W/primary-$repo.xml"
    python3 - "$W/primary-$repo.xml" "$VER" "$repo" "$base" >> "$W/rpm-list.tsv" <<'PY'
import re, sys
xml, ver, repo, base = open(sys.argv[1], errors='replace').read(), sys.argv[2], sys.argv[3], sys.argv[4]
for pkg in re.findall(r'<package type="rpm">.*?</package>', xml, re.S):
    name = re.search(r'<name>([^<]+)</name>', pkg).group(1)
    arch = re.search(r'<arch>([^<]+)</arch>', pkg).group(1)
    v = re.search(r'<version epoch="[^"]*" ver="([^"]+)" rel="([^"]+)"', pkg)
    if not name.startswith('qubes-core-agent') or 'debug' in name or arch == 'src' or v.group(1) != ver:
        continue
    href = re.search(r'<location href="([^"]+)"', pkg).group(1)
    sha = re.search(r'<checksum type="sha256"[^>]*>([0-9a-f]+)<', pkg).group(1)
    print('\t'.join((name, repo, v.group(1) + '-' + v.group(2), base + '/' + href, sha)))
PY
done
sort -u -k1,1 "$W/rpm-list.tsv" > "$W/rpm-list.uniq.tsv"
echo "rpm packages at $VER: $(wc -l < "$W/rpm-list.uniq.tsv")"
while IFS=$'\t' read -r name repo ver url sha; do
    out="$W/rpm/$(basename "$url")"
    [ -s "$out" ] || curl -fsS -m 300 -o "$out" "$url"
    got=$(sha256sum "$out" | cut -d' ' -f1)
    if [ "$got" = "$sha" ]; then ok=index-sha256-ok; else ok=INDEX-SHA256-MISMATCH; fi
    echo "rpm $name $ver ($repo) $got $ok"
    (cd "$W/x-rpm" && rpm2cpio "$out" | cpio -idm --quiet 2>/dev/null)
done < "$W/rpm-list.uniq.tsv"

python3 - "$W/x-deb" "$W/x-rpm" <<'PY'
import os, re, sys
deb, rpm = sys.argv[1], sys.argv[2]

def files(root):
    out = {}
    for d, _, fs in os.walk(root):
        for f in fs:
            p = os.path.join(d, f)
            rel = '/' + os.path.relpath(p, root)
            # merged /usr: Fedora ships /usr/lib/systemd, Debian /lib/systemd, and so on
            for a, b in (('/lib/', '/usr/lib/'), ('/bin/', '/usr/bin/'), ('/sbin/', '/usr/sbin/'), ('/usr/sbin/', '/usr/bin/')):
                if rel.startswith(a):
                    rel = b + rel[len(a):]
            # one name for the Python module directory: dist-packages on Debian, python3.N/site-packages on Fedora
            rel = re.sub(r'^/usr/lib/python3(\.\d+)?/(dist|site)-packages/', '/usr/lib/python3/<site>/', rel)
            rel = re.sub(r'(qubesagent-[0-9.]+)(-py3\.\d+)?\.egg-info/', r'\1.egg-info/', rel)
            if '/__pycache__/' in rel or rel.startswith('/usr/lib/.build-id/'):
                continue
            if os.path.islink(p):
                out[rel] = ('link', os.readlink(p))
            elif os.path.isfile(p):
                out[rel] = ('file', open(p, 'rb').read())
    return out

A, B = files(deb), files(rpm)
shared = sorted(set(A) & set(B))
same, first_line_only, other_text, binary, links = [], [], [], [], []
for p in shared:
    a, b = A[p], B[p]
    if a == b:
        same.append(p)
    elif a[0] == 'link' or b[0] == 'link':
        links.append(p)
    elif b'\0' in a[1][:4096] or b'\0' in b[1][:4096]:
        binary.append(p)
    elif a[1].split(b'\n', 1)[1:] == b[1].split(b'\n', 1)[1:]:
        first_line_only.append((p, a[1].split(b'\n', 1)[0], b[1].split(b'\n', 1)[0]))
    else:
        other_text.append(p)
print('paths in the Debian packages:', len(A))
print('paths in the Fedora packages:', len(B))
print('shared paths:', len(shared))
print('  identical:', len(same))
print('  text, differ in the first line only:', len(first_line_only))
print('  text, differ beyond the first line:', len(other_text))
print('  binary, differ:', len(binary))
print('  symlink on one side or different target:', len(links))
pairs = {}
for p, x, y in first_line_only:
    pairs.setdefault((x.decode(errors='replace'), y.decode(errors='replace')), []).append(p)
print('first-line pairs (Debian | Fedora): count')
for (x, y), ps in sorted(pairs.items(), key=lambda kv: -len(kv[1])):
    print(f'  {x!r} | {y!r}: {len(ps)}')
for label, lst in (('text, differ beyond the first line', other_text), ('binary, differ', binary), ('symlink differences', links)):
    print(label + ':')
    for p in lst:
        print('  ' + p)
print('only in the Debian packages:')
for p in sorted(set(A) - set(B)):
    print('  ' + p)
print('only in the Fedora packages:')
for p in sorted(set(B) - set(A)):
    print('  ' + p)
PY
