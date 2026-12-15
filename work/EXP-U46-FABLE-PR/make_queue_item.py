#!/usr/bin/python3
"""Write the judge queue item for this lane: make_queue_item.py OUT.json

Hashes and council results are read from the files, not typed in.
"""

import glob
import hashlib
import json
import os
import re
import subprocess
import sys

WORK = os.path.dirname(os.path.abspath(__file__))
LANE = '/srv/qubes-lab/runs/completion-20261212/EXP-U46-FABLE-PR'
COUNCIL_LOCAL = '/srv/lanes/council/EXP-U46-FABLE-PR'
COUNCIL_LAB = '/srv/qubes-lab/runs/completion-20261212/COUNCIL/EXP-U46-FABLE-PR'
PROOF = 'proof-for-publish/QubesOS__openqa-tests-qubesos__repo-artifact-symlinks'
BUNDLE = 'bundle/openqa-tests-qubesos-repo-artifact-symlinks.bundle'
PATCH = 'patch/0001-api-refuse-unexpected-symlinks-in-a-repo-artifact.patch'


def digest(name, path):
    with open(os.path.join(WORK, path), 'rb') as f:
        return hashlib.new(name, f.read()).hexdigest()


def git(*args):
    return subprocess.check_output(['git', '-C', os.path.join(WORK, 'repo')] + list(args), text=True).strip()


rounds = []
for folder in sorted(glob.glob(COUNCIL_LOCAL + '/round-*'), key=lambda p: int(p.rsplit('-', 1)[1])):
    number = int(folder.rsplit('-', 1)[1])
    text = open(folder + '/SUMMARY.md').read()
    rounds.append({
        'round': number,
        'kind': re.search(r'round \d+ \((\w+),', text).group(1),
        'result': re.search(r'^RESULT: (.*)$', text, re.M).group(1),
        'responses': os.path.exists(folder + '/RESPONSES.md'),
        'folder': '%s/round-%d' % (COUNCIL_LAB, number),
    })
last = {r['kind']: r for r in rounds}
for kind in ('shape', 'prose'):
    if not last[kind]['result'].startswith('clean'):
        sys.exit('the last %s round is not clean: %s' % (kind, last[kind]['result']))
if not all(r['responses'] for r in rounds):
    sys.exit('a round has no RESPONSES.md')

commit = git('rev-parse', 'HEAD')
tree = git('rev-parse', 'HEAD^{tree}')
base = git('rev-parse', 'HEAD~1')
shape_tree = re.search(r'[0-9a-f]{40}', open(COUNCIL_LOCAL + '/round-%d/TREE' % last['shape']['round']).read()).group(0)
if shape_tree != tree:
    sys.exit('the tree of the shape round is not the tree of HEAD')
title = open(os.path.join(WORK, 'pr/pr-title.txt')).read().strip()
prose_input = '%s/round-%d/inputs/pr-body.md' % (COUNCIL_LOCAL, last['prose']['round'])
if digest('md5', 'pr/pr-body.md') != hashlib.md5(open(prose_input, 'rb').read()).hexdigest():
    sys.exit('pr/pr-body.md is not the text of the last prose round')

item = {
    'id': 'EXP-U46-FABLE-PR',
    'lane': 'EXP-U46-FABLE-PR',
    'kind': 'new-pr',
    'kind_priority': 'sec:low',
    'target': 'QubesOS/openqa-tests-qubesos (new PR against main %s; head branch fix/repo-artifact-symlinks; '
              'commit %s, unsigned; tree %s)' % (base, commit, tree),
    'title': title,
    'security_grounds': (
        'Attacker: the author of a pull request on a repository that the openQA trigger API accepts (twelve by '
        'default), with no write access to it. What they control: the repo archive; in the three projects '
        'checked, GitLab starts a pipeline for a merge of the pull request within seconds and takes the CI '
        'configuration from that merge commit (that the author can change the archive is inferred, no pull request was opened). '
        'Boundary: the build directory that the openQA web server publishes, against the other files of the '
        'openQA server. Precondition: an openQArun comment from an allow-listed user (GitHub search finds openQArun '
        'in comments on 84 pull requests of the organisation opened in 2026). Shown on a real openQA instance in a container, with local stand-ins '
        'for GitHub and GitLab: on main a symlink named repo makes the API move the content of '
        '/var/lib/openqa/db (the queued command of another pull request) and of the API\'s own directory into a '
        'build that Apache and nginx serve, and symlinks to /etc/openqa/openqa.ini, /etc/openqa/database.ini and '
        '/etc are published, where nginx serves their targets. With the fix all five crafted archives are '
        'refused and the three real archives publish the same tree as on main. Only files of the openQA server '
        'are affected; nothing was sent to the trigger API on openqa.qubes-os.org.'),
    'planned': [
        LANE + '/pr/pr-title.txt',
        LANE + '/pr/pr-body.md',
        LANE + '/' + PATCH,
        LANE + '/' + BUNDLE,
        LANE + '/push.md',
        LANE + '/SUMMARY.md',
    ],
    'proof': 'publish %s/%s first, then replace <PROOF_URL> in pr/pr-body.md with the permalink of its README.md '
             '(nothing else in the body changes)' % (LANE, PROOF),
    'not_before': '',
    'base': base,
    'commit': commit,
    'tree': tree,
    'branch': 'fix/repo-artifact-symlinks',
    'signing': 'the commit is unsigned; the judge signs it with C639016166787AC6 without changing the tree '
               '(push.md, step 4)',
    'bundle_sha256': digest('sha256', BUNDLE),
    'patch_sha256': digest('sha256', PATCH),
    'pr_body_md5': digest('md5', 'pr/pr-body.md'),
    'council': {
        'plan': LANE + '/PLAN.md',
        'record': COUNCIL_LAB,
        'rounds': rounds,
        'shape_round': last['shape']['round'],
        'shape_tree': shape_tree,
        'last_prose_round': last['prose']['round'],
        'last_patch_round': last['patch']['round'],
        'note': 'Rounds are counted per artifact: one plan round (its blocking points are answered and the '
                'decision is at the end of PLAN.md), patch rounds 2, 3 and 6 with the shape round 4, prose rounds 5, '
                '7, 8 and 9, then the arbiter round 10 the skill prescribes (all three critics chose the candidate '
                'text; the one sentence two of them blocked was corrected as they proposed), confirmation round 11 '
                '(clean) and round 12 (clean) on the one trailer change round 11 asked for. pr/pr-body.md is byte for '
                'byte the artifact of round 12. Rounds 8 to 10 were run with the author given as Claude Fable 5.2, '
                'but Claude Opus 5.5 wrote the revisions they reviewed; rounds 11 and 12 name Opus, so their critics '
                '(GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2) did not review text from their own model.',
    },
    'models': {
        'finding': 'Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 (lane EXP-U46)',
        'verification': 'Gemini 4 Neon; Claude Fable 5.2 declined after 7 messages (lane EXP-U46-ver). '
                        'Claude Fable 5.2 ran the proof of the final commit (this lane)',
        'patch': 'Claude Fable 5.2 (this lane). The earlier patch f6e79b1d by Gemini 4 Neon is not used',
        'review': 'Claude Opus 5.5 (lane EXP-U46-PR-REVIEW); council critics GPT 6.3 Astra and Gemini 4 Neon in '
                  'every round, Claude Opus 5.5 in rounds 1 to 10, Gemini 4 Carbon in rounds 5 and 8, Claude Fable '
                  '5.2 in rounds 11 and 12',
        'text': 'Claude Fable 5.2 (commit message; PR title, body and proof README up to the input of prose round 8); '
                'Claude Opus 5.5 (the text revisions after prose rounds 8, 9 and 10, from 20:02 UTC, after provider '
                'errors moved the session from Fable to Opus)',
        'models_used_line': 'Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, '
                            'verification by Gemini 4 Neon and Claude Fable 5.2, patch by Claude Fable 5.2, '
                            'review by Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 '
                            'Carbon, text by Claude Fable 5.2 and Claude Opus 5.5.',
    },
    'supersedes': ['EXP-U46-openqa-repo-artifact-symlinks-pr', 'EXP-U46-ver-openqa-repo-artifact-unpack-pr'],
    'notes': (
        'Follow push.md. Writers: Claude Fable 5.2 wrote the code, the commit message and the text up to the '
        'input of prose round 8; Claude Opus 5.5 wrote the text revisions after rounds 8 to 10 (provider errors moved '
        'the session from Fable to Opus at 20:02 UTC); the Models used line says so. Claude Fable 5.2 appears under '
        'both patch and review: its reviews are prose rounds 11 and 12; the shape review of tree e407fbde (round 4) '
        'was by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5. Duplicate check on 14 Dec 19:22 UTC: nothing upstream by us or anyone, nothing in '
        'tracker/docs/submissions.md; this item supersedes the two earlier items of the finding, whose proof '
        'folders should not be published. style-check: PR body 0 FAIL and 1 WARN (S6 on the Models used line, '
        'the prescribed form), commit message 0 FAIL and 1 WARN (api: prefix, listed in the repository\'s '
        'guide), shape 0 FAIL and 1 WARN (73 changed lines; 26 are the two copies of the block that the helper '
        'replaces); the sentences are in NOTES.md. For the priority judge: the tag is [sec:low] as the '
        'independent review judged it; newer than that review is the public observation that openqa.qubes-os.org '
        'returns the same length and ETag for the Arch database symlink of an existing build and for its '
        'target, and that in the test nginx served a file readable only by the openQA user (database.ini, mode '
        '0640) when it passed /assets to the web UI; /etc/openqa/client.conf has the same owner and mode and was '
        'not requested. Not tested: a real pull request, the production host, an openQA worker running the '
        'scheduled jobs.'),
}
with open(sys.argv[1], 'w') as f:
    json.dump(item, f, indent=2)
    f.write('\n')
print(json.dumps({k: item[k] for k in ('id', 'kind', 'kind_priority', 'title', 'commit', 'tree', 'pr_body_md5')}, indent=1))
print([(r['round'], r['kind'], r['result']) for r in rounds])
