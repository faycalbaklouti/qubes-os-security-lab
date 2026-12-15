#!/usr/bin/env python3
import hashlib
import json
import os
import shutil
import sys

LANE = 'RESUBMIT-ISSUES-qi-3'
LOCAL = f'/srv/lanes/{LANE}'
RUNS = '/srv/qubes-lab/runs/completion-20261212'
REMOTE = f'{RUNS}/{LANE}'
STAGE = f'{LOCAL}/stage'
SNAP_TAKEN = '2026-12-15T11:00:23Z'
OWN_PROOF = f'{REMOTE}/proof-for-publish'
PROOF = {
    '11363': 'https://github.com/faycalbaklouti/qubes-os-security-lab/blob/65c536021bf3a05a4cc87363cf525475de549c21/proofs/QubesOS__qubes-core-agent-windows__20/README.md',
    '11364': 'https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0d5031a459726f832f57aa89424d7d95289a023d/proofs/QubesOS__qubes-core-agent-windows__21/README.md',
    '11365': f'{OWN_PROOF}/QubesOS__qubes-issues__11365-same-ip-firewall/',
    '11366': f'{OWN_PROOF}/QubesOS__qubes-issues__11366-split-gpg2-signing-prompt/',
    '11368': 'https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7f99c9eb6469e9253d7a97e394a8cd45b6699d3c/proofs/QubesOS__qubes-gui-daemon__198/README.md',
    '11369': f'{RUNS}/EXP-U57/proof-for-publish/QubesOS__qubes-issues__11369-recheck/',
    '11371': f'{OWN_PROOF}/QubesOS__qubes-issues__11371-disposable-tags/',
    '11372': 'https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/09-live-preloaded-disposables-keep-old-firewall.txt',
}
EXTRA = {
    '11364': 'Keep the Expected behavior sentence word for word: Atrate quoted its first half on 10 Dec.',
    '11368': 'The tag [sec:high] is unchanged and left to the priority judge (maintainers set P: default); see SUMMARY.md.',
    '11369': ('PROOF_URL is the re-check record of lane EXP-U57, the same folder that EXP-U57-comment-7690500383-edit publishes: publish it once '
              'and use that permalink here. Our comment 7690500383 still says the performance preset closes the frequency channel, which this body '
              'and the re-check correct, so apply this edit together with that comment edit. The kind stays feat next to the maintainers\' security '
              'label: the issue asks to evaluate defaults; the runs show activity signals and a channel between cooperating qubes, not data of another qube being read.'),
    '11372': 'The live body has the grounds paragraph that SEC-KIND-XFAM inserted on 14 Dec 21:05 UTC; this body replaces the whole text and opens with the four grounds.',
}


def sha(path):
    return hashlib.sha256(open(path, 'rb').read()).hexdigest()


def main(issue, last_round):
    work = f'{LOCAL}/work/ISSUE-qubes-issues-{issue}'
    council = f'/srv/lanes/council/{LANE}-{issue}'
    summary = open(f'{council}/round-{last_round}/SUMMARY.md').read()
    if 'RESULT: clean' not in summary:
        sys.exit(f'{issue}: round {last_round} is not clean')
    if open(f'{council}/round-{last_round}/inputs/body.md', 'rb').read() != open(f'{work}/body.md', 'rb').read():
        sys.exit(f'{issue}: body.md differs from the input of round {last_round}')
    out = f'{STAGE}/ISSUE-qubes-issues-{issue}'
    os.makedirs(out, exist_ok=True)
    for name in ('body.md', 'PLAN.md', 'CHANGES-since-round-1.md', 'style-check.txt', 'title.current.txt', 'title.proposed-round1.txt'):
        if os.path.exists(f'{work}/{name}'):
            shutil.copy(f'{work}/{name}', f'{out}/{name}')
    snap = json.load(open(f'{LOCAL}/snap2/QubesOS__qubes-issues__{issue}.json'))
    live_body = snap['body'].replace('\r\n', '\n')
    live_sha = hashlib.sha256(live_body.encode()).hexdigest()
    rounds = sorted(int(d.split('-')[1]) for d in os.listdir(council) if d.startswith('round-') and d.split('-')[1].isdigit())
    item = {
        'id': f'{LANE}-qubes-issues-{issue}',
        'lane': LANE,
        'kind': 'issue-edit',
        'target': f'QubesOS/qubes-issues#{issue}',
        'target_url': f'https://github.com/QubesOS/qubes-issues/issues/{issue}',
        'planned': [f'{REMOTE}/ISSUE-qubes-issues-{issue}/body.md'],
        'planned_sha256': sha(f'{out}/body.md'),
        'proof': PROOF[issue],
        'not_before': '',
        'council': {
            'record': f'{RUNS}/COUNCIL/{LANE}-{issue}/',
            'rounds': rounds,
            'last_round': last_round,
            'author_round_1': 'anthropic/claude-fable-5-2',
            'author_later_rounds': 'anthropic/claude-opus-5-5',
        },
        'model_line_sources': [
            f'{RUNS}/RESUBMIT-ATTRIB/attribution.json (item QubesOS/qubes-issues#{issue}: finding, verification, earlier review and text)',
            'GitHub rename events of the issue (title writer)',
            f'{REMOTE}/SUMMARY.md (proof runs of this lane by Claude Fable 5.2; text by Claude Fable 5.2 and Claude Opus 5.5)',
            f'{RUNS}/COUNCIL/{LANE}-{issue}/round-*/SUMMARY.md (review: critics that returned, by actual model)',
        ],
        'live_check': {
            'snapshot_taken_at': SNAP_TAKEN,
            'snapshot_updated_at': snap['updatedAt'],
            'live_title': snap['title'],
            'live_body_sha256': live_sha,
        },
        'notes': ' '.join(filter(None, [
            'Replace the issue body in place with body.md; no title change (title.current.txt is the live title; the brief allows a title change only with a kind change, and those are live since 14 Dec 21:05 UTC).',
            f'Before the PATCH, re-read the live issue: stop if its body no longer hashes to live_check.live_body_sha256 or a new comment quotes the body (snapshot {SNAP_TAKEN}).',
            'Where body.md says PROOF_URL, put the tracker permalink of the proof folder named in "proof" (publish it first, with its README unchanged).' if 'PROOF_URL' in open(f'{out}/body.md').read() else '',
            EXTRA.get(issue, ''),
            'Writer: Claude Fable 5.2 (round-1 draft) and Claude Opus 5.5 (later rounds, writer gate). Duplicate check: no other open queue item edits this body (JUDGE-QUEUE items, claimed, done and held; docs/submissions.md; issue timeline), 15 Dec.',
        ])),
    }
    json.dump(item, open(f'{out}/queue-item.json', 'w'), indent=1)
    print(f'{issue}: staged {out}, item {item["id"]}, body sha256 {item["planned_sha256"][:12]}, rounds {rounds}')


if __name__ == '__main__':
    main(sys.argv[1], int(sys.argv[2]))
