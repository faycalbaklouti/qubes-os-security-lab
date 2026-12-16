#!/usr/bin/python3
"""Write the two judge-queue items of this lane as JSON files in argv[1]."""
import json
import os
import sys

LD = '/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-client'
COUNCIL = '/srv/qubes-lab/runs/completion-20261212/COUNCIL'
LANE = 'RESUBMIT-V3-core-admin-client'
TEXT = ('Claude Fable 5.1 (PR body, written by prose_writer.py from FACTS.md, the final patches and three maintainer '
        'PR bodies), shortened by the cut-only prose round (cuts by GPT 6.3 Astra); Claude Opus 5.5 (commit messages, '
        'which give the title, FACTS.md, the disclosure sentence and the proof README)')

ITEMS = {
    '546': {
        'branch': 'qvm-template-regular-files',
        'tree_hash': 'd3341bcf38f82820eb67777a83865f92e9948d75',
        'head_commit': '539765f46e5d6cec7882d915e0ae9b2bf9339b71',
        'pr_head_seen': '1657a8a416281ac38c38d1b0cb4538c6babc99b5',
        'title_suffix': '[sec:low]',
        'models': {
            'finding': 'Gemini 4 Carbon (EXP-U1b, the original finding, per RESUBMIT-ATTRIB/attribution.json). The '
                       'gap in the posted check (a template directory the dom0 user can\'t list) was first recorded by '
                       'lane RESUBMIT-CODE-core-admin-client on Claude Fable 5.2 (its NOTES.md; its transcript is not '
                       'on aws2) and reproduced in this lane by Claude Opus 5.5.',
            'verification': 'Claude Opus 5.5 (EXP-U1b-ver, the 12 Dec live run, per RESUBMIT-ATTRIB); Claude Opus '
                            '5.5 (this lane: tar reproduction, unit arms and CI jobs in the CI image, live run on '
                            'Qubes OS 4.3.2, template header check)',
            'code': 'Claude Opus 5.5 (this lane wrote every line of b81ae05 and 539765f; the posted 1657a8a was '
                    'Claude Opus 5.5, EXP-U1b-ver, per RESUBMIT-ATTRIB)',
            'review': ['Claude Opus 5.5 (judge JQ12-U1b, 12 Dec, per RESUBMIT-ATTRIB)',
                       'GPT 6.3 Astra (this council: plan round 1, patch round 3, shape round on tree d3341bcf, '
                       'prose cut and reader test)',
                       'Gemini 4 Neon (this council: patch round 2; GPT 6.3 Astra failed that round with an empty '
                       'answer)'],
            'text': TEXT,
            'kind judgement': 'Claude Opus 5.5 (judge JQ12-U1b set [sec:low] on 12 Dec, per its done record; this '
                              'lane, Claude Opus 5.5, kept it after checking the four grounds again)',
        },
        'notes': (
            'Rewrite (PR-546/DECISION.md). The posted check missed a template directory the dom0 user can\'t list: '
            'tar keeps the package\'s directory mode, os.walk() skips the directory, and truncate still follows the '
            'symlink inside. That was shown live on Qubes OS 4.3.2 (proof run.log, arm "PR head 1657a8a", hidden-dir) '
            'and by the unit test as gitlab-runner. Two commits: fix b81ae05, then test 539765f (15 Dec rule). '
            'Security grounds, first paragraph of body.md: the attacker is a malicious template package the user '
            'installs, signed by an enabled repository key or installed with --nogpgcheck; it controls file types, '
            'link targets and directory modes; qvm-template installs without running package scripts, yet the '
            'package truncated a dom0 user file to 512 bytes and got a 1 MiB dom0 user file copied into a new '
            'template\'s root volume; shown live on Qubes OS 4.3.2. Kind and priority unchanged: [sec:low]. The '
            'diff grew from 46 to 52 insertions: the 6 lines are the regular-file test case a council critic '
            'asked for, and no maintainer commented on size. No maintainer request on the PR (marmarek\'s '
            'PipelineRetry of 2026-12-15T03:03:49Z only), so no reply_file. Live state re-read at 04:5x UTC: head '
            '1657a8a, 2 comments, 0 review comments. The bundle is unsigned: sign each commit keeping the tree '
            '(push.md), push only tree d3341bcf, and put the README permalink of '
            'proof-for-publish/QubesOS__qubes-core-admin-client__546-r3 where body.md says PROOF_URL. The earlier '
            'rework lanes\' code was not reused (transcripts not on aws2). Style-check WARNs on body.md are answered '
            'in SUMMARY.md.'),
    },
    '541': {
        'branch': 'power-state-from-vm-list',
        'tree_hash': 'c92aa706dd6e84cd215114b7b726b371d6523960',
        'head_commit': '39e87cb717eb894c1bffce2001fcd422ffd32804',
        'pr_head_seen': '873d64a6ba3499640297913fd9977a3a45a88e28',
        'title_suffix': '[perf:low]',
        'models': {
            'finding': 'unknown (RESUBMIT-ATTRIB: found in the 9-12 Dec expansion passes; no record ties it to a '
                       'session)',
            'verification': 'Claude Opus 5.5 (L1-e2e-dom0, the 12 Dec bare-metal run, per RESUBMIT-ATTRIB); Claude '
                            'Opus 5.5 (this lane: unit arms and CI jobs in the CI image, live run on bare-metal '
                            'Qubes OS 4.3.2)',
            'code': 'Claude Opus 5.5 (this lane wrote every line of 84517bc, ed67ba4 and 39e87cb; the posted '
                    '873d64a was Claude Opus 5.5, per RESUBMIT-ATTRIB)',
            'review': ['Claude Opus 5.5 (judge JQ2-L1, 12 Dec, per RESUBMIT-ATTRIB)',
                       'GPT 6.3 Astra (this council: plan round 1, patch rounds 2 and 3, shape round on tree '
                       'c92aa706, prose cut and reader test)'],
            'text': TEXT,
            'kind judgement': 'unknown for the original [perf:low] (RESUBMIT-ATTRIB records no kind step); this '
                              'lane, Claude Opus 5.5, kept it: fewer Admin API calls at reconnect, no functional '
                              'change',
        },
        'notes': (
            'Rewrite (PR-541/DECISION.md). One elif in the existing reconcile loop of VMCollection.refresh_cache() '
            'replaces the posted second loop over the same objects. Three commits: 84517bc is a test that passes '
            'on main, ed67ba4 is the fix, 39e87cb is the test that needs it (15 Dec rule). The diff shrank from 64 '
            'to 40 insertions. Kind and priority unchanged: [perf:low]. The live run used the 4.4 development '
            'packages (qubes-core-dom0 from core-admin main d6f47cb4, client RPMs from main and the branch), '
            'because the cache relies on the power events in main; release 4.3 is not changed. Draft #445 '
            '(hippalectryon-0) conflicts in qubesadmin/app.py and qubesadmin/tests/app.py (proof '
            'logs/merge-tree-445.txt). No maintainer request on the PR (marmarek\'s PipelineRetry of '
            '2026-12-15T03:05:18Z only), so no reply_file. Live state re-read at 04:5x UTC: head 873d64a, 2 '
            'comments, 0 review comments. The bundle is unsigned: sign each commit keeping the tree (push.md), '
            'push only tree c92aa706, and put the README permalink of '
            'proof-for-publish/QubesOS__qubes-core-admin-client__541-r3 where body.md says PROOF_URL. The earlier '
            'rework lanes\' code was not reused (transcripts not on aws2).'),
    },
}


def main():
    out = sys.argv[1]
    for number, spec in ITEMS.items():
        pr_dir = f'{LD}/PR-{number}'
        item = {
            'id': f'{LANE}-PR-{number}',
            'lane': LANE,
            'kind': 'pr-revision',
            'target': f'QubesOS/qubes-core-admin-client#{number}',
            'branch': spec['branch'],
            'base': 'main',
            'tree_hash': spec['tree_hash'],
            'head_commit': spec['head_commit'],
            'pr_head_seen': spec['pr_head_seen'],
            'planned': [f'{pr_dir}/qubes-core-admin-client-{number}.bundle', f'{pr_dir}/push.md',
                        f'{pr_dir}/body.md'],
            'body_file': f'{pr_dir}/body.md',
            'title_file': f'{pr_dir}/title.txt',
            'title_suffix': spec['title_suffix'],
            'council_record': [f'{COUNCIL}/{LANE}-PR-{number}', f'{COUNCIL}/{LANE}-PR-{number}-shape',
                               f'{COUNCIL}/{LANE}-PR-{number}-prose'],
            'proof': f'{LD}/proof-for-publish/QubesOS__qubes-core-admin-client__{number}-r3',
            'models': spec['models'],
            'not_before': '',
            'notes': spec['notes'],
        }
        with open(os.path.join(out, f'{LANE}-PR-{number}.json'), 'w', encoding='utf-8') as f:
            json.dump(item, f, indent=1)
            f.write('\n')


if __name__ == '__main__':
    main()
