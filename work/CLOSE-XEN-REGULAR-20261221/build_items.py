#!/usr/bin/env python3
import hashlib
import json
import os

R = '/srv/qubes-lab/runs/completion-20261212'
LANE = 'CLOSE-XEN-REGULAR-20261221'
LD = f'{R}/{LANE}'
HERE = os.path.dirname(os.path.abspath(__file__))

ISSUES = {
    '11432': ('PV domain can crash Xen 4.19 with a grant-table cache flush at a page offset [bug:low]',
              'Host crash (denial of service) from a PV qube or stub domain; upstream fix 5642a6055c is in Xen 4.21 and later '
              '(PLAN.tsv row 80: already fixed). Link: the upstream commit.',
              'https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xenproject__xen__gnttab-cache-flush-page-overrun/README.md',
              '2026-12-21T09:06:10Z'),
    '11434': ('Qube that provides a block device can crash the qube using it [bug:low]',
              'Linux xen-blkfront BUG; only the frontend qube crashes. Not xen.git, so no PLAN.tsv row. Link: our RFC 0/2 on '
              'xen-devel (2026-12/msg00904, Cc linux-block).',
              'https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/linux__xen-blk__e2e-2026-12-12/README.md',
              '2026-12-21T09:27:59Z'),
    '11436': ('Compromised stub domain can crash Xen when its qube has an MSI-only PCI device [bug:low]',
              'Host crash (denial of service) needing a compromised stub domain. PLAN.tsv row 49: stubdom: pending user, so the '
              'text names no xen-devel report. Link: our proof page.',
              'https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xenproject__xen__pt-irq-msi-type-checks/README.md',
              '2026-12-21T10:05:33Z'),
    '11439': ('Compromised stub domain can crash Xen with a zero-vector multi-MSI request [bug:low]',
              'Host crash (denial of service) needing a compromised stub domain. PLAN.tsv row 47: stubdom: pending user, so the '
              'text names no xen-devel report. Link: our proof page.',
              'https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xenproject__xen__multi-msi-explicit-pirq-crash/README.md',
              '2026-12-21T12:16:52Z'),
}


def main():
    os.makedirs(os.path.join(HERE, 'items'), exist_ok=True)
    for n, (title, why, proof, last_event) in ISSUES.items():
        name = f'comment-{n}.md'
        body = open(os.path.join(HERE, name), 'rb').read()
        item = {
            'id': f'CLOSE-XEN-{n}',
            'lane': LANE,
            'kind': 'close-with-comment',
            'target': f'QubesOS/qubes-issues#{n}',
            'target_url': f'https://github.com/QubesOS/qubes-issues/issues/{n}',
            'title_seen': title,
            'state_reason': 'not_planned',
            'planned': [f'{LD}/{name}'],
            'planned_sha256': hashlib.sha256(body).hexdigest(),
            'council': {
                'record': f'{R}/COUNCIL/{LANE} (copy on aws2 /srv/lanes/council/{LANE})',
                'plan': f'{LD}/PLAN.md',
                'rounds': [
                    'round-1 (plan): GPT 6.3 Astra, 0 blocking, 7 non-blocking points answered in round-1/RESPONSES.md; RESULT: clean',
                    'round-2 (prose, cut + reader): cuts by GPT 6.3 Astra (11432, 11436, 11439) and Gemini 4 Neon (11434); '
                    'readers likewise; RESULT: blocking (11434 reader: change not stated); answered in round-2/RESPONSES.md',
                    'round-3 (prose, cut + reader): see round-3/SUMMARY.md and RESPONSES.md; RESULT: clean',
                ],
                'posted_text': (f'byte for byte round-3/inputs/{name}: the round-3 cut was rejected, reason in round-3/RESPONSES.md'
                                if n == '11439' else f'byte for byte round-3/cut-{name}; no change after round 3'),
            },
            'style_check': f'{LD}/style-check.txt (style-check --kind comment --repo QubesOS/qubes-issues: 0 failures, 0 warnings)',
            'proof': proof,
            'models': {
                'fact check, plan, comment text, queue item': 'Claude Opus 5.5 (anthropic/claude-opus-5-5, this lane; no fallback)',
                'plan critique (round 1)': 'GPT 6.3 Astra (openai/gpt-6.3-astra)',
                'cut and reader review (rounds 2 and 3)': 'GPT 6.3 Astra; Gemini 4 Neon (ai-gateway/gemini/gemini-4-neon) for comment-11434 in round 2',
            },
            'security_grounds': 'none: closing our own [bug:low] issue; the text states there is no security impact under the Qubes OS threat model',
            'target_state_seen': 'open',
            'last_other_activity_seen': 'none: 0 comments; the only timeline events are our own labels and issue type at filing, '
                                        f'last {last_event} (anonymous API, read 2026-12-21 ~12:45Z)',
            'priority': '',
            'not_before': '',
            'notes': (
                f'Close our own issue #{n} as not planned, on the user\'s 21 Dec decision ("avoid flooding qubes os issue tracker '
                'with regular xen bugs", "close any issues that were a mistake"). ' + why + ' '
                '1. Re-read the whole thread (comments, timeline, labels, state) right before posting. If anyone other than '
                'faycalbaklouti has commented, reviewed, labelled, assigned, cross-referenced or closed it since filing, or a maintainer '
                'asked for something, post nothing and hold the item with what changed. Labels set by maintainers before the read '
                'above: none. 2. Post the planned comment once, byte for byte (sha256 above), then close the issue with state_reason '
                'not_planned. Leave the title and body as they are. 3. No Matrix note beyond the usual digest. The disclosure line '
                'names the writer (Claude Opus 5.5) and the reviewer (GPT 6.3 Astra); for 11434 Gemini 4 Neon also reviewed in '
                'round 2 (see models). QubesOS/qubes-issues#11403 is not part of this lane\'s close set: its bug is in a Qubes OS '
                'QEMU patch, not upstream (NOTES.md).'
            ),
        }
        out = os.path.join(HERE, 'items', f'CLOSE-XEN-{n}.json')
        with open(out, 'w') as f:
            json.dump(item, f, indent=1, ensure_ascii=False)
            f.write('\n')
        print(out, item['planned_sha256'])


if __name__ == '__main__':
    main()
