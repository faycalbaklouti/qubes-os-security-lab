#!/usr/bin/env python3
"""Freshness for sibling / non-lab repos audited from run dirs, via GitHub compare API (read-only)."""
import json, urllib.request, urllib.error
tok = open('/home/user/ghub').read().strip()
EV = 'runs/master-completion-20261211/'
S = [
    # owner/repo, branch (None = default), audited sha, evidence
    ('QubesOS/rust-vmm', 'os-handle', 'f811a5d05cef9c483b822960f82fd4dee334ad01', EV + 'sub-a1-rust-vmm-xen-vhost/REPORT.md'),
    ('QubesOS/vhost', 'xen-frontend', '4c3ab320fafc7f9654d32813d01aa2971c1b0dea', EV + 'sub-a1-rust-vmm-xen-vhost/REPORT.md'),
    ('QubesOS/rust-vmm-xen', 'virtio-pvh', 'a521dc7f11d6ffeda73ab1e04a0dc70e97cb82a8', EV + 'sub-a1-rust-vmm-xen-vhost/REPORT.md'),
    ('QubesOS/qubes-vhost-frontend', 'xenbus', '3c14c57b16212d9c722d40b24cc9ad788ed2be03', EV + 'sub-a1-rust-vmm-xen-vhost/REPORT.md (as xen-vhost-frontend)'),
    ('QubesOS/qubes-gui-agent-wayland', 'for-review', 'f1d8c106146e45b3fee1aeae6f934f1e077a1935', EV + 'sub-a2-qubes-extra-repos/REPORT.md'),
    ('QubesOS/qubes-gentoo', 'release4.2', 'b166e1731e5b38e12c57035559d253662f65448b', EV + 'sub-a2-qubes-extra-repos/REPORT.md'),
    ('QubesOS/qubes-builder-gentoo', 'main', 'c668a7141f33dcf48314ce69541f9b95260cad68', EV + 'sub-a2-qubes-extra-repos/REPORT.md'),
    ('QubesOS/qubes-vmm-xen-stubdom-legacy', 'main', '63ae2dadc418c53239ad7e1bb928a25f92866846', EV + 'sub-a2-qubes-extra-repos/REPORT.md'),
    ('QubesOS/qubes-system76-firmware', 'main', 'eb9f06d8c998b35bf35713d8f5538af2e337cff0', EV + 'sub-a2-qubes-extra-repos/REPORT.md'),
    ('QubesOS/qubes-lvm2', 'main', '71e3c838dfdd5c344e0d60a99a037ae571d5d418', EV + 'sub-a2-qubes-extra-repos/REPORT.md'),
    ('QubesOS/qubes-dracut', 'main', 'c695d135c9fd987ebb7e129b040963932b2f1f86', EV + 'sub-a2-qubes-extra-repos/REPORT.md'),
    ('QubesOS/qubes-dnf', 'master', 'e55a7f6d605c33406de82957f2da3419a126af27', EV + 'sub-a2-qubes-extra-repos/REPORT.md'),
    ('QubesOS/qubes-libdnf', 'master', '3419064f55b336ba43c162c3ff285a6b4371a6cd', EV + 'sub-a2-qubes-extra-repos/REPORT.md'),
    ('QubesOS/qubes-librepo', 'master', '7ff285bae906818161cc70fcd57576196c30437d', EV + 'sub-a2-qubes-extra-repos/REPORT.md'),
    ('QubesOS/qubes-libsolv', 'master', 'ea7cffc5dbc5cffa47a1dff5be59178a3777f397', EV + 'sub-a2-qubes-extra-repos/REPORT.md'),
    ('QubesOS/qubes-tpm2-tools', 'main', 'bb36e809fbf160894ee51ba232d8ac85a6073395', EV + 'sub-a2-qubes-extra-repos/REPORT.md'),
    ('QubesOS/qubes-tpm2-tss', 'main', '04828457f5b1ab2869b50d281f2bfd4e2655e1f1', EV + 'sub-a2-qubes-extra-repos/REPORT.md'),
    ('QubesOS/qubes-efitools', 'main', '9cb0b287ea869e5f11613a960d71c71e9e0d3e0b', EV + 'sub-a2-qubes-extra-repos/REPORT.md'),
    ('QubesOS/qubes-installer-qubes-os', None, 'd642d8a03ba6707be1d6e7d61b51ee2a9eafffe2', EV + 'sub-f1-qubes-installer-and-infra/REPORT.md'),
    ('QubesOS/qubes-lorax', None, '9960cef2165ffea6429c7e748c66c794a7ce3ae6', EV + 'sub-f1-qubes-installer-and-infra/REPORT.md'),
    ('QubesOS/qubes-infrastructure-mirrors', None, '3832a0ad5f7ff2610da456822671c60741a1fdad', EV + 'sub-f1-qubes-installer-and-infra/REPORT.md'),
    ('QubesOS/qubes-continuous-integration', None, '47b178b862fb52a1a0890ede14534676cf133589', EV + 'sub-f1-qubes-installer-and-infra/REPORT.md'),
    ('QubesOS/openqa-tests-qubesos', None, '75ca7bdbab520b1d09b50c30da3a412c19de3ac1', EV + 'sub-f1-qubes-installer-and-infra/REPORT.md'),
    ('QubesOS/qubes-template-whonix', None, 'd2d20ca6afae', EV + 'sub-a8-recent-commits-and-split-apps/REPORT.md'),
    ('QubesOS/qubes-template-kicksecure', None, 'eb78da5864a3', EV + 'sub-a8-recent-commits-and-split-apps/REPORT.md'),
    ('QubesOS/qubes-template-configs', None, 'd7a850a5774f', EV + 'sub-a8-recent-commits-and-split-apps/REPORT.md'),
    ('linuxboot/heads', 'master', 'b03f445903af364115efa5327f07d76d65397cb3', EV + 'sub-a5-heads-and-antievilmaid/REPORT.md'),
    ('TrenchBoot/grub', 'master', 'bd7fe35fcccae102cc00a5bc9a05bf45bef30f72', EV + 'sub-f3-dasharo-trenchboot-trousers/REPORT.md'),
    ('TrenchBoot/grub', 'aem-qubes-4.2.3-rebase', 'b3fd590653b67a9ce650456118117e7b3fcf02ef', EV + 'sub-f3-dasharo-trenchboot-trousers/REPORT.md'),
    ('TrenchBoot/grub', 'grub-sl-2.12-v16', '3be2ffd73c70fef4e0df785782ab68cac874f332', EV + 'sub-f3-dasharo-trenchboot-trousers/REPORT.md'),
    ('TrenchBoot/landing-zone', None, '60bba229ae5dd12f29d205e02197313139d8ae3f', EV + 'sub-f3-dasharo-trenchboot-trousers/REPORT.md'),
    ('TrenchBoot/secure-kernel-loader', None, '1cc0a75191ed0309a6cc660533a8e044f40019d3', EV + 'sub-f3-dasharo-trenchboot-trousers/REPORT.md'),
    ('Dasharo/dts-scripts', None, '3b6df51a62c78b6b89ec84d53ccd47c87454b34c', EV + 'sub-f3-dasharo-trenchboot-trousers/REPORT.md'),
    ('Dasharo/meta-dts', None, '70e691f1e3198d009b05d877ce694f59950c332f', EV + 'sub-f3-dasharo-trenchboot-trousers/REPORT.md'),
    ('Dasharo/coreboot', None, 'a57f984ef3c8d042da051a46ef544e7d6e980e95', EV + 'sub-f3-dasharo-trenchboot-trousers/REPORT.md'),
    ('xen-project/xen', 'staging', 'f0afc445e94540f0ebc60905225b11b28da822c6', EV + 'sub-x1-c-xenstored-deep-audit/REPORT.md'),
    ('arkenoi/qubes-win-idd-driver', 'main', '6fc6741511b38c9985ee9a3f18dcf1bfce5c1025', EV + 'sub-f6-qwt-ng-arkenoi/REPORT.md'),
    ('arkenoi/qubes-core-agent-windows', 'main', '9d1d5982eb019f9c70bf5f76a08626007091ef73', EV + 'sub-f6-qwt-ng-arkenoi/REPORT.md'),
    ('arkenoi/qubes-gui-agent-windows', 'main', '9788983a5b1ce8b37e7a3c987b38d3810996e18b', EV + 'sub-f6-qwt-ng-arkenoi/REPORT.md'),
    ('arkenoi/qubes-windows-utils', 'qwt-4.3', '5e9eef1042e331c04c9a3e5974d9d61c4d08ad63', EV + 'sub-f6-qwt-ng-arkenoi/REPORT.md'),
    ('arkenoi/qubes-dispvm-fetch', 'main', '1cb87db8c9d99a9aa984a6075c7d78198fe61e3a', EV + 'sub-f6-qwt-ng-arkenoi/REPORT.md'),
    ('arkenoi/qubes-top', 'cde', '60621fdc9ccfa08359280df224191d588b2a4bf7', EV + 'sub-f6-qwt-ng-arkenoi/REPORT.md'),
    ('arkenoi/cde-qubes', 'main', '191833c504026833cb22899eb35871eb69afccee', EV + 'sub-f6-qwt-ng-arkenoi/REPORT.md'),
    ('arkenoi/liteqube', 'main', '2ebfb2f5fabb456f75fb4b2e9238ae20d851fd1f', EV + 'sub-f8-forum-dom0-community-tools/REPORT.md'),
    ('arkenoi/qvm-create-windows-qube', None, '12900c883a2f97d0b6c9aadf6a76b20e447d2946', EV + 'sub-f7-qvm-create-windows-qube/REPORT.md'),
    ('Gizooyx/qubes-os-helper', None, '53da352311b1644cb6a540229494e5bfd26d3c6c', EV + 'sub-f8-forum-dom0-community-tools/REPORT.md'),
    ('Gizooyx/qubes-formulas', None, '35ab91f75a1ac1f62df2164b4d29b27657556f5f', EV + 'sub-f8-forum-dom0-community-tools/REPORT.md'),
    ('Whonix/Whonix-Installer', None, '44fea807192570900bbb8ceccac0596f7cdd807f', EV + 'sub-f2-kicksecure-whonix-remaining/REPORT.md'),
    ('Whonix/Whonix-Starter', None, '72bd2508bf048ccc53ee9e25198e4bccc80b403c', EV + 'sub-f2-kicksecure-whonix-remaining/REPORT.md'),
    ('Whonix/derivative-maker', None, '525d0ddd5f29a0cf953b744975e47790dadcdaeb', EV + 'sub-f2-kicksecure-whonix-remaining/REPORT.md'),
    ('palainp/qubes-mirage-dnshole', None, '2ea93b74cb2dd6fb74af8bd25fe31c52959c3883', EV + 'sub-a4-mirage-and-community-dependents/REPORT.md'),
    ('robur-coop/qubes-miragevpn', None, '102878042f24c46479b418c4f2f0127b1fe9524d', EV + 'sub-a4-mirage-and-community-dependents/REPORT.md'),
    ('BawdyAnarchist/quBSD', None, '7e92efc69bdbbfa0ba85d0460dd0c0c7353f7cdf', EV + 'sub-a4-mirage-and-community-dependents/REPORT.md'),
    ('robur-coop/dnsvizor', None, '83b32596c4a08c080067e1cd36fe5788b90cdd78', EV + 'sub-a4-mirage-and-community-dependents/REPORT.md'),
    ('mirage/shared-memory-ring', None, None, 'tracker docs (mirage/shared-memory-ring#45/#46)'),
    ('James333666999/qubes-core-wg', None, None, 'tracker/docs/community-qubes-core-wg-audit.md'),
    ('fwupd/fwupd', None, None, 'qubes-fwupd in lab repos; upstream fwupd not separately audited?'),
    ('freedomofpress/securedrop-workstation', None, 'b7f8edbd553f5f133546ec22c94fc290dfacb87e', 'community-repos'),
]

def get(url):
    req = urllib.request.Request(url, headers={'Authorization': 'token ' + tok, 'Accept': 'application/vnd.github+json'})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.load(r)

out = []
for slug, br, sha, ev in S:
    rec = {'repo': slug, 'branch': br, 'audited_commit': sha, 'evidence': ev}
    try:
        meta = get(f'https://api.github.com/repos/{slug}')
        rec['full_name'] = meta['full_name']
        rec['archived'] = meta['archived']
        rec['default_branch'] = meta['default_branch']
        b = br or meta['default_branch']
        rec['branch'] = b
        bh = get(f'https://api.github.com/repos/{meta["full_name"]}/branches/{b}')
        rec['upstream_head'] = bh['commit']['sha']
        if sha:
            c = get(f'https://api.github.com/repos/{meta["full_name"]}/compare/{sha}...{rec["upstream_head"]}?per_page=100')
            rec['status'] = c['status']
            rec['ahead_by'] = c['ahead_by']
            rec['behind_by'] = c['behind_by']
            rec['commits'] = [{'sha': x['sha'], 'date': x['commit']['committer']['date'], 'subject': x['commit']['message'].split('\n')[0]} for x in c.get('commits', [])][-100:]
            rec['files'] = [f['filename'] for f in c.get('files', [])][:300]
            rec['range'] = f'{sha[:12]}..{rec["upstream_head"][:12]}'
    except urllib.error.HTTPError as e:
        rec['error'] = f'{e.code} {e.reason}'
    except Exception as e:
        rec['error'] = str(e)[:200]
    out.append(rec)
    print(slug, rec.get('branch'), rec.get('status'), rec.get('ahead_by'), rec.get('error', ''))
json.dump(out, open('/tmp/opencode/completion-20261212/A/siblings-freshness.json', 'w'), indent=1)
