#!/usr/bin/env python3
"""Build coverage-ledger.json and freshness.json from the lane inputs."""
import json
LANE = '/srv/qubes-lab/runs/completion-20261212/A-coverage'
TR = '/srv/qubes-lab/tracker/verification/full-tcb-proof-2026-12-10'
MC = 'runs/master-completion-20261211/'
org = {r['name']: r for r in json.load(open(f'{LANE}/../qubesos-org-repos.json'))}
fresh = json.load(open(f'{LANE}/freshness-raw.json'))
refs = json.load(open(f'{LANE}/review-refs.json'))
census = {r['name']: r for r in json.load(open(f'{TR}/census_238_repos.json'))['repos']}
weak = {r['name']: r for r in json.load(open(f'{TR}/weak_54_verified_inventory.json'))['repos']}
trees = json.load(open(f'{LANE}/missing-trees.json'))
sib = json.load(open(f'{LANE}/siblings-freshness.json'))
sib_by = {}
for s in sib:
    sib_by.setdefault(s['repo'], []).append(s)

A, P, N, X = 'AUDITED', 'PARTIAL', 'NOT_AUDITED', 'NOT_SECURITY_RELEVANT'
R42 = 'only built for R4.2 or older (qubes-builderv2 qubes-os-r4.3.yml does not list it; R4.2 is unsupported since 2026-06-21)'
# QubesOS org repos that are not under /srv/qubes-lab/repos
MISSING = {
    '.github': (X, 'org profile/issue templates only'),
    'build-commands-status': (X, 'empty status repo'),
    'build-issues': (X, 'empty issue tracker'),
    'build-logs': (X, 'build logs, no code'),
    'build-logs-devel': (X, 'build logs, no code'),
    'build-logs-secondary': (X, 'build logs, no code'),
    'build-logs-tertiary': (X, 'build logs, no code'),
    'build-logs42': (X, 'build logs, no code'),
    'build-logs43': (X, 'build logs, no code'),
    'old-qubes-python-u2flib-host': (N, 'obsolete 2018 fork of python-u2flib-host, not shipped; no priority'),
    'openqa-tests-qubesos': (A, MC + 'sub-f1-qubes-installer-and-infra/REPORT.md (infra scope: api/gitlab_api.py, VM setup); advisory 63'),
    'qubes-alsa-lib': (N, '3 build/config patches; not in R4.2 or R4.3 builder configs; low'),
    'qubes-alsa-sof-firmware': (X, 'pure packaging, no patches or code'),
    'qubes-alsa-utils': (X, 'pure packaging (2 systemd units), no patches'),
    'qubes-architecture': (X, 'single markdown document'),
    'qubes-attachment': (X, 'website images/PDFs; the 3 .diff files are old R2 doc attachments'),
    'qubes-builder': (N, 'legacy Builder v1 (R4.1 era): git-tag/key verification and build scripts, about 160 KiB code; supply chain for EOL releases only'),
    'qubes-builder-centos': (N, 'archived CentOS template builder fork; no priority'),
    'qubes-builder-gentoo': (A, MC + 'sub-a2-qubes-extra-repos/REPORT.md; advisory 62; qubes-issues#11386, PR #15'),
    'qubes-builder-github': (N, 'Builder v1 GitHub webhook service (process_comment.py, trigger_build.py): build triggers from GitHub comments; last push 2023'),
    'qubes-builder-windows': (N, 'legacy Windows builder (PowerShell/bat, 3 toolchain patches); superseded by builderv2 windows executor'),
    'qubes-builder-windows-cross': (X, 'archived, README and LICENSE only'),
    'qubes-continuous-integration': (A, MC + 'sub-f1-qubes-installer-and-infra/REPORT.md (CI TOCTOU hardening note)'),
    'qubes-dbus': (N, 'archived 2020 D-Bus bridge, not shipped; no priority'),
    'qubes-desktop-linux-kde-baseapps': (N, 'archived KDE4 packaging patches (R4.0 era); no priority'),
    'qubes-desktop-linux-kde-breeze': (X, 'archived theme packaging'),
    'qubes-desktop-linux-kde-settings': (N, 'archived KDE settings patches (R4.0 era); no priority'),
    'qubes-desktop-linux-xfce4-garcon': (N, 'archived garcon menu patches; no priority'),
    'qubes-diagrams': (X, 'diagram images'),
    'qubes-dnf': (A, MC + 'sub-a2-qubes-extra-repos/REPORT.md (7 Debian build patches, clean)'),
    'qubes-doc': (X, 'documentation (Sphinx conf only)'),
    'qubes-dracut': (A, MC + 'sub-a2-qubes-extra-repos/REPORT.md (10 backport patches, clean)'),
    'qubes-efitools': (A, MC + 'sub-a2-qubes-extra-repos/REPORT.md (packaging only)'),
    'qubes-g2g-report': (N, 'CI report generator (GitLab pipelines to GitHub); infra, no qube input; low'),
    'qubes-gcc': (N, 'archived gcc6 toolchain patches (R3/R4.0); no priority'),
    'qubes-gentoo': (A, MC + 'sub-a2-qubes-extra-repos/REPORT.md; advisory 62; qubes-issues#11387, PR #41'),
    'qubes-gui-agent-wayland': (A, MC + 'sub-a2-qubes-extra-repos/REPORT.md; qubes-issues#11388, PR #1'),
    'qubes-hcl': (X, 'hardware compatibility YAML data'),
    'qubes-infrastructure-mirrors': (A, MC + 'sub-f1-qubes-installer-and-infra/REPORT.md; advisory 63'),
    'qubes-installer-qubes-os': (A, MC + 'sub-f1-qubes-installer-and-infra/REPORT.md (archived, obsolete)'),
    'qubes-issues': (X, 'issue tracker'),
    'qubes-libcomps': (X, '5 build-only patches (CMake, Doxygen, rpath, docs); R4.1 Debian UpdateVM backport; classified from patch names'),
    'qubes-libdnf': (A, MC + 'sub-a2-qubes-extra-repos/REPORT.md (clean)'),
    'qubes-librepo': (A, MC + 'sub-a2-qubes-extra-repos/REPORT.md (clean)'),
    'qubes-libsolv': (A, MC + 'sub-a2-qubes-extra-repos/REPORT.md (clean)'),
    'qubes-libwnck3': (N, '8 dom0 libwnck patches (cairo icon surfaces, invalidate_icons segfault); window icons originate from qubes via gui-daemon; ' + R42),
    'qubes-linux-deb': (N, 'archived Debian repo publishing scripts; server-side; no priority'),
    'qubes-linux-dom0-updates': (X, 'archived, Fedora key + Makefile only'),
    'qubes-linux-repo-archlinux': (N, 'Arch repo publishing scripts (2022), server-side; low'),
    'qubes-linux-yum': (N, 'archived yum repo publishing scripts; server-side; no priority'),
    'qubes-lorax': (A, MC + 'sub-f1-qubes-installer-and-infra/REPORT.md (4 signature-check patches; host-fc37 only)'),
    'qubes-lvm2': (A, MC + 'sub-a2-qubes-extra-repos/REPORT.md (clean)'),
    'qubes-nautilus': (X, '2 UI spinner patches only'),
    'qubes-offline-doc': (X, 'archived offline doc packaging'),
    'qubes-openssh': (N, '65 OpenSSH packaging patches (Fedora set) + host-key migration script; ' + R42 + '; sshd is not a default inter-qube interface'),
    'qubes-plymouth': (N, '9 dom0 boot-splash patches (CSI sequences, display_prompt); dom0-local LUKS prompt only; ' + R42),
    'qubes-policy-control': (X, 'archived design notes'),
    'qubes-posts': (X, 'blog posts'),
    'qubes-pungi': (N, 'archived pungi signature-verification patches (R4.0); no priority'),
    'qubes-python-cffi': (X, 'pure packaging, no patches'),
    'qubes-python-daemon': (X, 'pure packaging, no patches'),
    'qubes-python-lockfile': (X, 'pure packaging, no patches'),
    'qubes-python-pillow': (N, 'archived pillow 2.0 patches (R3 era); no priority'),
    'qubes-python-quamash': (X, 'pure packaging, no patches'),
    'qubes-python-sphinx': (X, 'archived doc toolchain packaging'),
    'qubes-python-u2flib-host': (N, '11 patches (device IDs, write-failure handling); not in R4.2/R4.3 configs (R4.3 uses python-fido2); low'),
    'qubes-python-xcffib': (X, 'pure packaging, no patches'),
    'qubes-roadmap': (X, 'empty'),
    'qubes-rpm': (N, '30 rpm header-parsing hardening backports for dom0 rpm; branches release4.0/4.1 only (EOL); R4.3 dom0 uses Fedora 41 rpm; low'),
    'qubes-system76-firmware': (A, MC + 'sub-a2-qubes-extra-repos/REPORT.md (clean, unshipped)'),
    'qubes-template-configs': (A, MC + 'sub-a8-recent-commits-and-split-apps/REPORT.md (d7a850a5774f, clean)'),
    'qubes-template-kicksecure': (A, MC + 'sub-a8-recent-commits-and-split-apps/REPORT.md (eb78da5864a3); expansion e2 reviews'),
    'qubes-template-whonix': (A, MC + 'sub-a8-recent-commits-and-split-apps/REPORT.md (d2d20ca6afae); expansion e2 reviews'),
    'qubes-tpm2-tools': (A, MC + 'sub-a2-qubes-extra-repos/REPORT.md (packaging only)'),
    'qubes-tpm2-tss': (A, MC + 'sub-a2-qubes-extra-repos/REPORT.md (packaging only)'),
    'qubes-translated': (X, 'translated website text'),
    'qubes-vhost-frontend': (P, MC + 'sub-a1-rust-vmm-xen-vhost/REPORT.md audited 3c14c57 (as xen-vhost-frontend); branch force-pushed/rewritten since (35 new commits incl. guest offset validation); experimental, not shipped'),
    'qubes-vmm-xen-stubdom-legacy': (A, MC + 'sub-a2-qubes-extra-repos/REPORT.md (EOL R4.1 stubdom)'),
    'qubes-vmm-xen-win-pvdrivers-xenbus': (N, 'obsolete 2015 fork of Windows xenbus driver (1.3 MiB C); current QWT uses qubes-vmm-xen-windows-pvdrivers (audited); no priority'),
    'qubes-vmm-xen-win-pvdrivers-xeniface': (N, 'obsolete 2022 fork of Windows xeniface driver; superseded by qubes-vmm-xen-windows-pvdrivers (audited); no priority'),
    'qubes-windows-tools-cross': (N, 'QWT cross-build scaffolding fork (batch/PowerShell, devcon patch), 2023; low'),
    'qubes-xdotool': (X, 'pure packaging, no patches'),
    'qubes-xorg-x11-drv-amdgpu': (N, '8 dom0 X driver backport patches; ' + R42),
    'qubes-xorg-x11-drv-intel': (N, '2 dom0 X driver patches; ' + R42),
    'qubes-zlib': (X, 'pure packaging, no patches'),
    'qubesos.github.io': (X, 'website (Jekyll, maintenance scripts)'),
    'rust-vmm': (A, MC + 'sub-a1-rust-vmm-xen-vhost/REPORT.md (os-handle f811a5d); advisory 62; QubesOS/rust-vmm#1'),
    'rust-vmm-xen': (A, MC + 'sub-a1-rust-vmm-xen-vhost/REPORT.md (virtio-pvh a521dc7); branch rewritten since'),
    'tests-hw-setup': (N, 'Salt states for the hardware test lab (thor testbed_api.py, KVM-over-IP patches); infra only; low'),
    'training-materials': (X, 'slides'),
    'updates-status': (X, 'issue tracker'),
    'updates-status-devel': (X, 'issue tracker'),
    'vhost': (A, MC + 'sub-a1-rust-vmm-xen-vhost/REPORT.md (xen-frontend 4c3ab32); 6 new commits since'),
    'xen': (P, 'QubesOS/xen dev-qubes = upstream staging (Nov 2026) + 56 Qubes commits for the next release. The R4.3 hypervisor (4.19.6 + qubes-vmm-xen patches) and staging xenstored/tools were audited (advisories 00a-00c, 08, 22, 26, 37, 45, 60; ' + MC + 'sub-x1/sub-x2); the dev-qubes Qubes commits themselves have no recorded review'),
}

# sibling / third-party projects audited outside the lab repo dirs
SIBLINGS = {
    'linuxboot/heads': 'advisory 59; ' + MC + 'sub-a5-heads-and-antievilmaid/REPORT.md; heads#2280',
    'TrenchBoot/grub': 'advisory 65; ' + MC + 'sub-f3-dasharo-trenchboot-trousers/REPORT.md; TrenchBoot/grub#49',
    'TrenchBoot/landing-zone': 'advisory 65; ' + MC + 'sub-f3-dasharo-trenchboot-trousers/REPORT.md; landing-zone#78',
    'TrenchBoot/secure-kernel-loader': MC + 'sub-f3-dasharo-trenchboot-trousers/REPORT.md (hardening only)',
    'Dasharo/dts-scripts': MC + 'sub-f3-dasharo-trenchboot-trousers/REPORT.md (clean)',
    'Dasharo/meta-dts': MC + 'sub-f3-dasharo-trenchboot-trousers/REPORT.md (clean)',
    'Dasharo/coreboot': MC + 'sub-f3-dasharo-trenchboot-trousers/REPORT.md (scoped: measured boot, TPM, vboot, lockdown)',
    'xen-project/xen': 'C xenstored/oxenstored/xenconsoled on staging f0afc445 (' + MC + 'sub-x1, sub-x2); hypervisor via qubes-vmm-xen 4.19.6',
    'arkenoi/qubes-win-idd-driver': 'advisory 64; ' + MC + 'sub-f6-qwt-ng-arkenoi/REPORT.md',
    'arkenoi/qubes-core-agent-windows': 'advisory 64; ' + MC + 'sub-f6-qwt-ng-arkenoi/REPORT.md',
    'arkenoi/qubes-gui-agent-windows': 'advisory 64; ' + MC + 'sub-f6-qwt-ng-arkenoi/REPORT.md',
    'arkenoi/qubes-windows-utils': MC + 'sub-f6-qwt-ng-arkenoi/REPORT.md (clean)',
    'arkenoi/qubes-dispvm-fetch': 'advisory 64; ' + MC + 'sub-f6-qwt-ng-arkenoi/REPORT.md',
    'arkenoi/qubes-top': MC + 'sub-f6-qwt-ng-arkenoi/REPORT.md (clean)',
    'arkenoi/cde-qubes': MC + 'sub-f6-qwt-ng-arkenoi/REPORT.md (clean)',
    'arkenoi/liteqube': 'advisory 64; ' + MC + 'sub-f8-forum-dom0-community-tools/REPORT.md',
    'arkenoi/qvm-create-windows-qube': 'advisory 63; ' + MC + 'sub-f7-qvm-create-windows-qube/REPORT.md',
    'Gizooyx/qubes-os-helper': 'advisory 64; ' + MC + 'sub-f8-forum-dom0-community-tools/REPORT.md',
    'Gizooyx/qubes-formulas': MC + 'sub-f8-forum-dom0-community-tools/REPORT.md',
    'Whonix/Whonix-Installer': 'advisory 65; ' + MC + 'sub-f2-kicksecure-whonix-remaining/REPORT.md',
    'Whonix/Whonix-Starter': MC + 'sub-f2-kicksecure-whonix-remaining/REPORT.md (clean)',
    'Whonix/derivative-maker': MC + 'sub-f2-kicksecure-whonix-remaining/REPORT.md (refuted as security)',
    'palainp/qubes-mirage-dnshole': 'advisory 57/62; ' + MC + 'sub-a4-mirage-and-community-dependents/REPORT.md',
    'robur-coop/qubes-miragevpn': MC + 'sub-a4-mirage-and-community-dependents/REPORT.md',
    'BawdyAnarchist/quBSD': 'advisory 62; ' + MC + 'sub-a4-mirage-and-community-dependents/REPORT.md',
    'robur-coop/dnsvizor': MC + 'sub-a4-mirage-and-community-dependents/REPORT.md (clean)',
}
OTHER_SIBLINGS = [
    {'name': 'TrouSerS (sourceforge trousers.git)', 'status': A, 'audited_commit': '94144b0a1dcef6e31845d6c319e9bd7357208eb9',
     'evidence': 'advisory 65; ' + MC + 'sub-f3-dasharo-trenchboot-trousers/REPORT.md', 'notes': 'freshness not checked (not on GitHub)'},
    {'name': 'tpm-tools (sourceforge)', 'status': A, 'audited_commit': 'fefd57b64cbcf6f8c9b71c3915d96def84519eee',
     'evidence': MC + 'sub-f3-dasharo-trenchboot-trousers/REPORT.md (clean)', 'notes': 'freshness not checked (not on GitHub)'},
    {'name': 'Alpine qports / qubes-builder-alpine (ayakael.net forge)', 'status': A, 'audited_commit': None,
     'evidence': 'advisory 62', 'notes': 'non-GitHub forge; freshness not checked'},
    {'name': 'Linux kernel Xen drivers (as shipped by qubes-linux-kernel 6.12/6.18/7.x)', 'status': A, 'audited_commit': 'see qubes-linux-kernel row',
     'evidence': 'advisories 00d, 00e, 01, 28, 39, 48; tracker/verification/verified-patches/saturation/coverage-ledgers/s3a-linux-kernel-coverage.md, s3b-xen-drivers-line-by-line-coverage.md',
     'notes': 'QSB-129 (2026-12-11) published XSA-544/XSA-546 for blkback/netback; cross-check against advisories 00d and 01'},
    {'name': 'QEMU (stubdomain, via qubes-vmm-xen-stubdom-linux)', 'status': A, 'audited_commit': 'see qubes-vmm-xen-stubdom-linux row',
     'evidence': 'advisories 00b, 30, 38, 46; s2-qemu-stubdom-coverage.md', 'notes': ''},
    {'name': 'James333666999/qubes-core-wg', 'status': A, 'audited_commit': None,
     'evidence': 'tracker/docs/community-qubes-core-wg-audit.md; Trace 63; issue #1, PR #2', 'notes': 'audited commit recorded in the audit doc; freshness not rechecked here'},
    {'name': 'mirage/shared-memory-ring', 'status': A, 'audited_commit': None,
     'evidence': 'mirage/shared-memory-ring#45, PR #46 (tracker docs)', 'notes': 'freshness not rechecked here'},
    {'name': 'fwupd Qubes plugin', 'status': A, 'audited_commit': 'see qubes-fwupd row',
     'evidence': 'advisory 32 (qubes-fwupd in lab repos)', 'notes': 'upstream fwupd daemon itself not audited beyond the Qubes plugin'},
    {'name': 'Qubes Forum NetVM/VPN guides (ranked by views)', 'status': A, 'audited_commit': None,
     'evidence': 'advisories/03-community-vpn-guides-leaks/', 'notes': 'not a git repo'},
]

def lab_status(d):
    c = census.get(d)
    w = weak.get(d)
    if c and c.get('has_strong_tracker_evidence'):
        te = c['tracker_evidence']
        ev = (te.get('advisories') or []) + (te.get('audit_ledgers') or []) + (te.get('verification_examples') or []) + (te.get('patch_files') or [])
        return A, '; '.join(ev[:3]) or 'tracker evidence (census)', c
    if w:
        return A, f"tracker/verification/full-tcb-proof-2026-12-10/weak_54_verified_inventory.json ({w.get('security_verdict')})", c
    if c:
        return P, 'only weak tracker evidence in census', c
    return N, 'no census entry', c

ledger = []
freshness = []
lab_names = set()
for r in fresh:
    d = r['dir']
    lab_names.add(r['origin_url'].rstrip('/').removesuffix('.git').split('/')[-1].lower())
    st, ev, c = lab_status(d)
    rec = {'name': d, 'origin': r['origin_url'], 'location': r['bucket'], 'status': st, 'evidence': ev,
           'tier': c.get('tier') if c else None, 'cross_boundary': c.get('cross_boundary') if c else None,
           'loc': c.get('loc_total') if c else None,
           'audited_commit': (r.get('default') or {}).get('audited_commit'),
           'audited_commit_source': (r.get('default') or {}).get('audited_source'),
           'review_docs_citing_audited_commit': refs.get(f'{d}|default', [])[:5],
           'upstream_heads': {k: v for k, v in r['upstream_heads'].items()},
           'default_ref': r.get('default_ref'),
           'new_commit_count': (r.get('default') or {}).get('new_commit_count'),
           'new_commit_count_release4.3': (r.get('release4.3') or {}).get('new_commit_count'),
           'archived': org.get(r['origin_url'].rstrip('/').removesuffix('.git').split('/')[-1], {}).get('archived'),
           'notes': ''}
    if c and not c.get('has_strong_tracker_evidence') and d in weak:
        rec['notes'] = 'weak-54 set: ' + str(weak[d].get('security_verdict'))
    ledger.append(rec)
    for k in ('default', 'release4.3'):
        e = r.get(k) or {}
        if e.get('new_commit_count'):
            freshness.append({'repo': d, 'origin': r['origin_url'], 'branch': r.get('default_ref') if k == 'default' else 'origin/release4.3',
                              'range': e['range'], 'audited_commit': e['audited_commit'], 'audited_source': e['audited_source'],
                              'head': e['head'], 'new_commit_count': e['new_commit_count'],
                              'commits': e.get('commits', []), 'files': [f['path'] for f in e.get('files', [])]})
    sp = r.get('since_first_pin') or {}
    if sp.get('count'):
        rec['commits_since_first_pin'] = {'pin_date': sp['pin_date'], 'pin_sha': sp['pin_sha'], 'count': sp['count'],
                                          'note': 'delta between the earliest pin and the audited commit; later review docs cite the audited commit'}

for n, (st, note) in MISSING.items():
    t = trees.get(n, {})
    o = org.get(n, {})
    rec = {'name': n, 'origin': f'https://github.com/QubesOS/{n}', 'location': 'not in lab repos', 'status': st,
           'evidence': note if st in (A, P) else None, 'notes': note if st not in (A,) else '',
           'archived': o.get('archived'), 'fork': o.get('fork'), 'pushed_at': o.get('pushed_at'),
           'default_branch': o.get('default_branch'),
           'upstream_heads': {'default': t.get('head'), **({'release4.3': t['release4.3']} if t.get('release4.3') else {})},
           'patch_count': t.get('patch_count'), 'code_files': t.get('code_files'), 'code_kib': (t.get('code_bytes') or 0) // 1024}
    for s in sib_by.get(f'QubesOS/{n}', []):
        rec['audited_commit'] = s.get('audited_commit')
        rec['audited_branch'] = s.get('branch')
        rec['new_commit_count'] = s.get('ahead_by')
        rec['compare_status'] = s.get('status')
        if s.get('ahead_by'):
            freshness.append({'repo': n, 'origin': rec['origin'], 'branch': s['branch'], 'range': s['range'],
                              'compare_status': s['status'], 'behind_by': s.get('behind_by'),
                              'audited_commit': s['audited_commit'], 'head': s['upstream_head'], 'new_commit_count': s['ahead_by'],
                              'commits': s['commits'], 'files': s['files']})
    ledger.append(rec)

missing_org = [n for n in org if n not in MISSING and n.lower() not in lab_names]
assert not missing_org, missing_org

for slug, ev in SIBLINGS.items():
    for s in sib_by.get(slug, []):
        rec = {'name': slug + (f"@{s['branch']}" if slug == 'TrenchBoot/grub' else ''), 'origin': f'https://github.com/{slug}',
               'location': 'sibling (run dirs)', 'status': A, 'evidence': ev, 'audited_commit': s.get('audited_commit'),
               'audited_branch': s.get('branch'), 'upstream_heads': {'default': s.get('upstream_head')},
               'new_commit_count': s.get('ahead_by'), 'compare_status': s.get('status'), 'notes': s.get('error', '')}
        ledger.append(rec)
        if s.get('ahead_by'):
            freshness.append({'repo': slug, 'origin': rec['origin'], 'branch': s['branch'], 'range': s['range'],
                              'compare_status': s['status'], 'audited_commit': s['audited_commit'], 'head': s['upstream_head'],
                              'new_commit_count': s['ahead_by'], 'commits': s['commits'], 'files': s['files']})
for o in OTHER_SIBLINGS:
    ledger.append(dict(o, location='sibling'))

json.dump(ledger, open(f'{LANE}/coverage-ledger.json', 'w'), indent=1)
json.dump(freshness, open(f'{LANE}/freshness.json', 'w'), indent=1)
from collections import Counter
print(len(ledger), Counter(r['status'] for r in ledger))
print(Counter((r['location'], r['status']) for r in ledger))
print('freshness entries', len(freshness))
for f in freshness:
    print(' ', f['repo'], f['branch'], f['range'], f['new_commit_count'])
