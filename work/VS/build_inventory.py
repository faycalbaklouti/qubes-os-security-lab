import csv, json, os, re, subprocess, glob, sys

LANE = '/srv/qubes-lab/runs/completion-20261212/VS'
TR = '/srv/qubes-lab/tracker'
os.chdir(TR)
SHA = subprocess.run(['git', 'rev-parse', 'HEAD'], capture_output=True, text=True).stdout.strip()
BASE = f'https://github.com/faycalbaklouti/qubes-os-security-lab/blob/{SHA}/'

arts = json.load(open(f'{LANE}/gh_audit.json'))
links = json.load(open(f'{LANE}/links.json'))
RANK = {'bare-metal live': 0, 'nested-lab live': 1, 'real other-OS or VM live': 2,
        'harness or unit only': 3, 'source reading only': 4}

# proof folder tiers (regex pass + manual spot-check overrides)
ptier = {}
for line in open(f'{LANE}/proof_tiers.tsv'):
    d, t, _ = line.rstrip('\n').split('\t', 2)
    ptier[d] = 'harness or unit only' if t == 'unclear' else t
ptier.update({
    'QubesOS__qubes-vmm-xen__224': 'nested-lab live',
    'gnu-grub__grub__multiboot-xen-cmdline': 'real other-OS or VM live',
    'QubesOS__qubes-issues__11373': 'harness or unit only',
    'QubesOS__qubes-issues__11383': 'harness or unit only',
    'QubesOS__qubes-antievilmaid__49': 'real other-OS or VM live',
    'Whonix__onion-grater__16': 'real other-OS or VM live',
    'Whonix__kloak__60': 'real other-OS or VM live',
})
TIER_OVERRIDE = {  # artifacts whose live evidence is a numbered trace rather than a proof folder
    'QubesOS/qubes-issues#11322': 'nested-lab live',      # Traces 26 and 44
    'QubesOS/qubes-issues#11367': 'bare-metal live',      # Trace 59
    'QubesOS/qubes-issues#11357': 'nested-lab live',      # live dom0 qvm-pci attach + virsh dumpxml
    'QubesOS/qubes-issues#11323': 'source reading only',  # retracted 19
    'QubesOS/qubes-issues#11326': 'source reading only',  # retracted 00b
    'QubesOS/qubes-issues#11327': 'source reading only',  # retracted 00c/00f
    'QubesOS/qubes-issues#11329': 'source reading only',  # retracted 00e
}

def key(r): return f"{r['repo']}#{r['num']}"
bykey = {key(r): r for r in arts}

# union-find over linked artifacts
par = {k: k for k in bykey}
def f(k):
    while par[k] != k:
        par[k] = par[par[k]]; k = par[k]
    return k
for k, v in links.items():
    for ref in v['refs']:
        if ref in bykey: par[f(k)] = f(ref)
groups = {}
for k in bykey: groups.setdefault(f(k), []).append(k)

# advisory text index
advf = sorted(glob.glob('advisories/0[123]-*/*.md'))
advf = [a for a in advf if not a.endswith('README.md')]
advtext = {a: open(a, encoding='utf-8').read() for a in advf}
def refpat(k):
    repo, num = k.split('#'); short = repo.split('/')[1]
    if short == 'qubes-issues':
        return rf'(qubes-issues#{num}\b|issues/{num}\b|`#{num}`|\[#{num}\])'
    return rf'({re.escape(short)}#{num}\b|{re.escape(short)}/(pull|issues)/{num}\b)'
def advid(a):
    fold = a.split('/')[1][:2]; base = os.path.basename(a)
    return f"{fold}/{base.split('-')[0]}"
def adv_for(k):
    p = refpat(k)
    return [a for a in advf if re.search(p, advtext[a])]

def proof_for(k):
    repo, num = k.split('#')
    o, n = repo.split('/')
    hits = []
    for d in ptier:
        if d.startswith(f'{o}__{n}__'):
            tail = d[len(o) + len(n) + 4:]
            if re.fullmatch(rf'(issue-)?{num}', tail) or re.search(rf'(^|-){num}(-|$)', tail):
                hits.append(d)
    return hits

PERF_OTHER = {'QubesOS/qubes-core-admin#1008', 'QubesOS/qubes-linux-kernel#1422',
              'QubesOS/qubes-issues#11310', 'QubesOS/qubes-core-qrexec#258',
              'QubesOS/qubes-desktop-linux-manager#364', 'QubesOS/qubes-linux-utils#155',
              'QubesOS/qubes-core-admin-client#542', 'QubesOS/qubes-core-admin#1018'}

def suffix(t):
    m = re.search(r'\[(\w+):(\w+)\]\s*$', t); return m.group(0) if m else ''

rows = []
adv_count = {a: 0 for a in advf}
for g, ks in groups.items():
    ks.sort(key=lambda k: (bykey[k]['pr'], k))
    titles = [bykey[k]['title'] for k in ks]
    claim = re.sub(r'\s*\[(\w+):(\w+)\]\s*$', '', titles[0])
    sufs = sorted(set(filter(None, map(suffix, titles))))
    scope = 'audit'
    if any(k in PERF_OTHER for k in ks) or (sufs and all(re.match(r'\[(perf|feat):', s) for s in sufs)):
        scope = 'perf/feature/maintenance (not an audit finding)'
    # tier
    tiers, proofs = [], []
    for k in ks:
        for d in proof_for(k):
            tiers.append(ptier[d]); proofs.append(f'proofs/{d}/README.md')
        for p in links.get(k, {}).get('tracker', []):
            m = re.match(r'proofs/([^/]+)/', p)
            if m and m.group(1) in ptier:
                tiers.append(ptier[m.group(1)]); proofs.append(f'proofs/{m.group(1)}/README.md')
            elif p.startswith('traces/'):
                proofs.append(p)
                if re.search(r'baremetal', p): tiers.append('bare-metal live')
                elif re.search(r'live', p): tiers.append('nested-lab live')
    advs = sorted({a for k in ks for a in adv_for(k)})
    for a in advs: adv_count[a] += 1
    if not tiers:
        if any('/01-in-qubes' in a for a in advs):
            tiers.append('bare-metal live' if any('05-HIGH-pacat' in a for a in advs) else 'nested-lab live')
        else:
            tiers.append('harness or unit only')
    ov = [TIER_OVERRIDE[k] for k in ks if k in TIER_OVERRIDE]
    if ov: tiers = ov
    tier = min(tiers, key=lambda t: RANK[t])
    proofs = list(dict.fromkeys(proofs))
    states = []
    for k in ks:
        r = bykey[k]
        st = 'merged' if r['merged'] else (r['state'] + (f" ({r['state_reason']})" if r['state'] == 'closed' and r['state_reason'] else ''))
        states.append(f"{k} {'PR' if r['pr'] else 'issue'} {st}")
    allst = {('merged' if bykey[k]['merged'] else bykey[k]['state']) for k in ks}
    if 'merged' in allst: status = 'submitted; fix merged upstream'
    elif allst == {'closed'}: status = 'submitted; closed upstream'
    else: status = 'submitted; open'
    if scope != 'audit': status = 'out of audit scope: ' + status
    rows.append({
        'id': ';'.join(advid(a) for a in advs) or 'unmapped',
        'component': ', '.join(sorted({k.split('#')[0] for k in ks})),
        'claim': claim,
        'evidence_tier': tier,
        'proof_permalink': ' '.join(BASE + p for p in proofs[:2]),
        'upstream_artifacts': '; '.join(states),
        'title_suffix': ' '.join(sufs),
        'status': status,
    })

# mailing-list threads and direct mails
for r in csv.DictReader(open(f'{LANE}/mails.tsv'), delimiter='\t'):
    rows.append({'id': r['advisory'] + ' ' + r['id'], 'component': r['component'], 'claim': r['claim'],
                 'evidence_tier': r['tier'], 'proof_permalink': '', 'upstream_artifacts': r['artifacts'],
                 'title_suffix': '', 'status': r['status']})

# "Not sent upstream, and why" ledger rows from the manifest
man = open('docs/audit-completion-and-submission-manifest-2026-12-11.md', encoding='utf-8').read()
sec = man.split('## Not sent upstream, and why', 1)[1].split('\n## ', 1)[0]
SENT_LATER = {
    'qubes-app-yubikey': 'submitted 12 Dec: QubesOS/qubes-app-yubikey#25 open (bare-metal pamtester proof)',
    'qubes-app-linux-split-gpg': 'submitted 12 Dec: QubesOS/qubes-issues#11398 open (issue only, patch linked)',
    'qubes-keepass': 'submitted 12 Dec: codewhitesec/qubes-keepass#14 open',
    'qubes-screenshooter': 'submitted 12 Dec: nil0x42/qubes-screenshooter#4 open',
}
for line in sec.splitlines():
    m = re.match(r'\| `([^`]+)`( \((\d+)\))? \| (.*) \|$', line)
    if not m: continue
    target, reason = m.group(1), m.group(4)
    if re.match(r'(Already contacted|Sent )', reason): continue  # covered by artifact or mail rows
    st = SENT_LATER.get(target)
    if not st:
        if reason.startswith('Pending'): st = 'pending (no upstream artifact yet): ' + reason
        else: st = 'not sent: ' + re.sub(r'\[`?([^\]`]+)`?\]\([^)]*\)', r'\1', reason)
    rows.append({'id': 'ledger ' + target, 'component': target, 'claim': f'patch target {target} ({m.group(3) or 1} file(s))',
                 'evidence_tier': 'harness or unit only' if not st.startswith('submitted') else 'bare-metal live',
                 'proof_permalink': '', 'upstream_artifacts': '', 'title_suffix': '', 'status': st[:600]})

# forum guides (folder 03/01-02): no upstream repo; the forum account is the user's
rows.append({'id': '03/01;03/02', 'component': 'Qubes forum VPN / sys-dns guides',
             'claim': 'four popular forum NetVM guides leak DNS/traffic when the tunnel stops or netvm changes',
             'evidence_tier': 'nested-lab live',
             'proof_permalink': BASE + 'traces/45-live-forum-guide-13749-sys-dns-and-3354-openvpn-tcpdump.txt',
             'upstream_artifacts': '', 'title_suffix': '',
             'status': 'not sent: forum guides have no repository; the forum account is the user\'s and agents have no forum credentials (fail-closed drop-ins published in WORKAROUNDS §8/§21)'})

# retracted
for a in sorted(glob.glob('advisories/retracted/RETRACTED-*.md')):
    rows.append({'id': 'retracted/' + os.path.basename(a).split('-')[1], 'component': '', 'claim': open(a, encoding='utf-8').readline().strip('# \n')[:160],
                 'evidence_tier': 'source reading only', 'proof_permalink': BASE + a, 'upstream_artifacts': '',
                 'title_suffix': '', 'status': 'retracted (kept visible)'})

cols = ['id', 'component', 'claim', 'evidence_tier', 'proof_permalink', 'upstream_artifacts', 'title_suffix', 'status']
with open(f'{LANE}/inventory.csv', 'w', newline='') as fh:
    w = csv.DictWriter(fh, cols); w.writeheader()
    for r in sorted(rows, key=lambda r: (r['status'].startswith('out of'), r['id'])): w.writerow(r)

json.dump({advid(a): n for a, n in adv_count.items()}, open(f'{LANE}/adv_artifact_counts.json', 'w'), indent=0)
print('sha', SHA, 'rows', len(rows))
print('advisories with 0 GitHub artifacts:', [advid(a) + ' ' + os.path.basename(a)[:60] for a, n in adv_count.items() if n == 0])
