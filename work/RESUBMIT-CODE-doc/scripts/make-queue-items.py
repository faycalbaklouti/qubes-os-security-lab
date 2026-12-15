#!/usr/bin/python3
import json
import os
import subprocess
import sys

L = '/srv/lanes/RESUBMIT-CODE-doc'
LD = '/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-doc'
R = '/srv/qubes-lab/runs/completion-20261212'
mix = sys.argv[1]
read_at = sys.argv[2]

COMMON_MODELS = {
    'finding': "recorded only as 'Claude models' for lane EXP-U28 (JUDGE-QUEUE/done record: 'audit and verification by Claude models (EXP-U28, EXP-U28-ver, Fable 5.2)'); the lane's own files name no model and its transcript is not on aws2 or the lab host, so the judge reads the exact model from the workstation's session store before the Models used line is written",
    'verification': "Claude Fable 5.2 (EXP-U28-ver SUMMARY.md, 14 Dec) and Claude Fable 5.2 (this lane's runs of 14 Dec)",
    'patch_commit_message': 'Claude Fable 5.2 (this lane)',
    'decision_plan_facts_push_proof_readme_item': 'Claude Fable 5.2 (this lane)',
    'lane_transcript': 'aws2 /srv/lanes/RESUBMIT-CODE-doc/out.jsonl: ' + mix,
    'text': 'to be written by the prose step from FACTS.md; the body now on the PR is by Claude Opus 5.5 (judge session JQ-EXP-U28-DOC)',
}

ITEMS = [
    {
        'n': '1787', 'branch': 'doc-connecttcp-port', 'old_head': 'fb42d7b38ba70d4f84b9d0c5f9e79048d8737ec6',
        'commit': 'a7918c812f266cea01c90695e00db3c5a89345bb', 'tree': 'a21020259af9b1281331ed85d577d952d69df073',
        'subject': 'Limit qubes.ConnectTCP examples to one port', 'before': '4 insertions, 2 deletions', 'after': '2 insertions, 2 deletions',
        'patch': '0001-Limit-qubes.ConnectTCP-examples-to-one-port.patch', 'proof': 'QubesOS__qubes-doc__1787-connecttcp-one-port',
        'old_title': 'Firewall: limit the qubes.ConnectTCP examples to port 444 [sec:low]',
        'grounds': "Security grounds: a compromised client qube (the page calls it untrusted), which controls only its own qrexec calls, reaches every service that listens on 127.0.0.1 in the target qube through a dom0 qrexec policy rule that was meant to open one port. Precondition: the user followed the firewall page's recipe 'Opening a single TCP port to other network-isolated qube', and the target qube runs a second local service. Shown on bare-metal Qubes OS 4.3.2: port 8443, named in no rule, answered with the page's * rule and was refused by dom0 with +444; nothing beyond that was demonstrated. Kind and priority stay sec:low.",
        'change': "One commit replaces the PR's only commit. It keeps the two policy lines (* becomes +444 in examples 1 and 2) and drops the two explanatory sentences of the earlier head.",
        'not_kept': 'the two sentences after example 1 in the earlier head: one was reworded by Gemini 4 Neon in its review (EXP-U28-DOC-GEMINI-REVIEW) and committed by the Claude Opus 5.5 judge session',
        'extra': "Wording nits of the same page that are not part of the fix are in the lane's TRACKER-NOTES.md, item 2.",
    },
    {
        'n': '1788', 'branch': 'doc-emergency-restore-verify', 'old_head': '5a2771e98b55146be282f0da6d1f7cfddbf63c28',
        'commit': '8fd757e103c1065026e206fa4858e3090180e784', 'tree': '3f3e1257c7e07ff2a71bfd1fc1ed93860aee9a83',
        'subject': 'Emergency restore v4: extract only verified parts', 'before': '16 insertions, 1 deletion', 'after': '6 insertions, 2 deletions',
        'patch': '0001-Emergency-restore-v4-extract-only-verified-parts.patch', 'proof': 'QubesOS__qubes-doc__1788-extract-only-verified-parts',
        'old_title': 'Emergency restore v4: verify every part before extracting it [sec:low]',
        'grounds': "Security grounds: an attacker who can change the stored backup file (the drive, server or qube that holds it), without the passphrase, gets changed data into the private.img or qubes.xml that the manual emergency restore extracts. The boundary is the integrity of the backup. Precondition: the owner restores by hand with the v4 emergency restore page, which is rare; scrypt still prints an error line. Shown on backups made by Qubes OS 4.3.2: single flipped bits ended up in the extracted files in 53 of 56 runs with the page's commands and in none with the change; no targeted change was tried. Kind and priority stay sec:low.",
        'change': "One commit replaces the PR's only commit. Steps 6 and 8 keep the page's commands; scrypt decrypts each part to a file from mktemp, and gzip and tar get it only if scrypt succeeded. The second verification loop, its message and the two sentences of the earlier head are gone, and so is the fixed file name that step 6 of the earlier head wrote in the working directory.",
        'not_kept': "the verification loop of the earlier head, written by Gemini 4 Neon in its review (EXP-U28-DOC-GEMINI-REVIEW) and committed with two sentences by the Claude Opus 5.5 judge session; none of those lines is in the new commit",
        'extra': "The body now on the PR gives numbers from an earlier run (55 of 56) and links the proof folder of the earlier head (proofs/QubesOS__qubes-doc__emergency-restore-verify-first/); the new text takes every number from the new proof folder and links only that one. An unconfirmed security lead about steps 1 and 7 of the same page (they extract the backup's unauthenticated outer tar) is in the lane's TRACKER-NOTES.md, item 1: it is not part of this item, needs its own verifier lane, and nothing about it goes into the PR text.",
    },
]

os.makedirs(L + '/queue', exist_ok=True)
for it in ITEMS:
    n = it['n']
    council = '%s/COUNCIL/RESUBMIT-doc-%s' % (R, n)
    planned = ['%s/PR-%s/%s' % (LD, n, f) for f in (
        'push.md', 'qubes-doc-%s.bundle' % n, 'FACTS.md', 'traces.md', 'DECISION.md', 'PLAN.md', 'commit-msg.txt', it['patch'],
        'style-commit-msg.txt', 'style-shape.txt', 'style-proof-readme.txt')]
    planned += ['%s/round-%d/%s' % (council, r, f) for r in (1, 2, 3) for f in ('SUMMARY.md', 'RESPONSES.md')]
    planned += ['%s/round-3/TREE' % council, '%s/SUMMARY.md' % LD, '%s/NOTES.md' % LD]
    for p in planned:
        local = p.replace(LD, L).replace('%s/COUNCIL' % R, '/srv/lanes/council')
        if not (p.endswith('/SUMMARY.md') and p.startswith(LD + '/SUMMARY')):
            assert os.path.exists(local), local
    tree = open('/srv/lanes/council/RESUBMIT-doc-%s/round-3/TREE' % n).read().strip()
    assert tree == it['tree'], (tree, it['tree'])
    got = subprocess.run(['git', '-C', L + '/qubes-doc', 'rev-parse', it['branch'], it['branch'] + '^{tree}'], capture_output=True, text=True).stdout.split()
    assert got == [it['commit'], it['tree']], got
    models = dict(COMMON_MODELS)
    models['review'] = ('council RESUBMIT-doc-%s, three rounds, each by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5: round 1 (plan) blocking and answered, round 2 (patch) clean, round 3 (shape, on tree %s) clean with three ship verdicts; GPT 6.3 Astra and Gemini 4 Neon are the reviews from other model families than the author. Earlier: Gemini 4 Neon reviewed the first head (EXP-U28-DOC-GEMINI-REVIEW)' % (n, it['tree'][:8]))
    models['not_kept'] = it['not_kept']
    notes = ' '.join([
        it['grounds'],
        'What changes: ' + it['change'] + ' Diff against main 43dfee9c: %s on the PR head, %s after. Reasons: DECISION.md.' % (it['before'], it['after']),
        "What the judge does: push.md, step by step. In short: re-read the PR; fetch the bundle; check the tree hash and the identity; sign with C639016166787AC6 and check that the tree is unchanged; push with --force-with-lease on %s; publish the proof folder; have the prose step write the body from FACTS.md (folds ready in traces.md) with the Models used line and the disclosure line; set the title to '%s [sec:low]' (now: '%s'); one body edit; no comment, nobody asked anything." % (it['old_head'][:8], it['subject'], it['old_title']),
        'Timing: read anonymously at %s, the PR was open with head %s, no review, no review comment, no comment and no label by anyone, so not_before is empty. If somebody has written since, the 24-hour rule counts from their text.' % (read_at, it['old_head'][:8]),
        'Council: plan, patch and shape rounds, last round clean; every point answered in the RESPONSES.md files. The patch file of the shape round is the commit in the bundle (tree %s, also in round-3/TREE and in style-shape.txt).' % it['tree'],
        'Checks: Read the Docs build with warnings as errors, 0 warnings on main and on the commit; sphinx-lint clean; style-check commit-msg and shape 0 failures and 0 warnings; proof README with --kind issue 0 failures and 1 warning (the length of the Models used line). End-to-end runs (page as written, changed, reverted, normal use) are in the proof folder.',
        "Open for the judge: the finder's exact model for the Models used line (see models.finding); the proof README says it in words until then.",
        it['extra'],
    ])
    item = {
        'id': 'RESUBMIT-CODE-doc-%s' % n,
        'lane': 'RESUBMIT-CODE-doc',
        'kind': 'pr-revision',
        'target': 'QubesOS/qubes-doc#%s' % n,
        'planned': planned,
        'proof': '%s/proof-for-publish/%s/ (not published yet: the judge publishes it as proofs/%s/ and puts its permalink where FACTS.md says <PROOF>)' % (LD, it['proof'], it['proof']),
        'not_before': '',
        'branch': it['branch'],
        'base': 'main',
        'base_commit': '43dfee9c459220c6460312505deecd9e7cc1e681',
        'replaces_head': it['old_head'],
        'head_commit': it['commit'],
        'tree_hash': it['tree'],
        'commit_subject': it['subject'],
        'title_suffix': '[sec:low]',
        'diff_shortstat': {'pr_head': it['before'], 'revision': it['after']},
        'council_record': council,
        'models': models,
        'notes': notes,
    }
    path = '%s/queue/RESUBMIT-CODE-doc-%s.json' % (L, n)
    with open(path, 'w') as f:
        json.dump(item, f, indent=1, ensure_ascii=True)
        f.write('\n')
    json.load(open(path))
    print(path, len(open(path).read()), 'bytes;', len(planned), 'planned paths; notes', len(notes), 'characters')
