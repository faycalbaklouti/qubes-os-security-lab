#!/usr/bin/env python3
import hashlib
import json
import sys

R = '/srv/qubes-lab/runs/completion-20261212'
A2 = f'{R}/EXP-11352-ORDER-FABLE-A2'
OLD = f'{R}/EXP-11352-ORDER-FABLE'
TF = f'{A2}/proof-for-publish/tracker-fix'
COUNTS = 'proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/startup-shutdown-counts.md'
ITEM_ID = 'EXP-11352-ORDER-FABLE-A2-comment-7695607994-edit'
ITEM = f'{R}/JUDGE-QUEUE/items/{ITEM_ID}.json'
THREAD = 'https://github.com/QubesOS/qubes-issues/issues/11352'
PROOF = ('https://github.com/faycalbaklouti/qubes-os-security-lab/blob/43e924645ef1119e4a3bb3b0aa8558bf539245a3/'
         'proofs/QubesOS__qubes-issues__11352__start-up-and-shutdown/README.md')


def sha(path):
    with open(path, 'rb') as f:
        return hashlib.sha256(f.read()).hexdigest()


council = open(sys.argv[1]).read().strip()
snapshot = open(sys.argv[2]).read().strip()
critics = open(sys.argv[3]).read().strip()
reply = f'{A2}/reply.md'
counts = f'{TF}/{COUNTS}'
original = f'{R}/EXP-11352-ORDER/originals/QubesOS__qubes-issues__11352__comment-7695607994.md'
body = open(reply).read()
assert PROOF in body and '<PROOF_URL>' not in body

item = {
    'id': ITEM_ID,
    'lane': 'EXP-11352-ORDER-FABLE-A2',
    'moved_from': 'EXP-11352-ORDER-FABLE (its runner lanes4 has been unreachable since about 19:59 UTC)',
    'kind': 'comment',
    'action': 'Post ONE new comment on QubesOS/qubes-issues#11352, answering ryrona2. Do not edit or delete comment '
              '7695607994.',
    'id_note': 'The short name keeps the one the orchestrator gave this work. It is a new comment (choice N, every '
               'critic since round 4), because ryrona2 answered 7695607994 and an edit would change what they '
               'answered.',
    'supersedes': 'EXP-11352-ORDER-FABLE-comment-7695607994-edit (held by the pre-judge at 15 Dec 16:58 UTC; its '
                  'thread condition names 7736553689 as the last comment, which can no longer hold) and '
                  'EXP-11352-ORDER-comment-7695607994-edit (held since 14 Dec 19:58 UTC). Never post either of them.',
    'target': 'QubesOS/qubes-issues#11352',
    'target_ref': THREAD,
    'answers': f'{THREAD}#issuecomment-7728618887',
    'answers_sha256': 'a879587b6604f06f65f2ee3f56fbcd396fe5dd65b01ec5a144073e10d3e66244',
    'pinned_comments_sha256': {
        '7695607994': '85ddc414653fb5167c5e664e6e94bc35519c5e4f171716dbbbc11abdafd9c695',
        '7728618887': 'a879587b6604f06f65f2ee3f56fbcd396fe5dd65b01ec5a144073e10d3e66244',
        '7734980171': '9f3a51249159669c62cce813fe7ea5e9dfa09cd09dd8abcedba8336b333187f2',
        '7736553689': '2d3ad92bf99d5c02de7a8ca99195056b963b09470cde5d043979f6abb925636d',
        '7739812232': '4f5b8d84096b6484f5dcc3adf5438d80805eb62c4877ff5d4a64b88c9b9211e9',
    },
    'last_comment': f'{THREAD}#issuecomment-7739812232',
    'last_comment_sha256': '4f5b8d84096b6484f5dcc3adf5438d80805eb62c4877ff5d4a64b88c9b9211e9',
    'last_comment_note': 'andrewdavidwong (Qubes team) answered ryrona2 at 12:30:36Z with the docs sentence '
                         '"Firewalling in Qubes is not intended to be a leak-prevention mechanism" (7734980171). '
                         'emanruse answered him at 13:27:50Z about the wording of that docs page and asked whether an '
                         'issue is open about it (7736553689). He answered at 15:18:14Z: "Not that I\'m aware of. '
                         'Feel free to open one." (7739812232). None of the three is addressed to us. The reply '
                         'mentions none of them and takes no side (choice K). 7734980171 shows updated_at '
                         '17:37:14Z with its pinned body; the watcher event of about 21:10 UTC was that timestamp, '
                         'not a new comment.',
    'snapshot': snapshot,
    'planned': [reply],
    'planned_sha256': sha(reply),
    'proof': PROOF,
    'proof_readme_sha256': '64ef07ef4adf9dae38b029f2be0a789c039cf35bae14e44d72a72d931a6908c3',
    'proof_note': 'Published on tracker main at 43e92464 (15 Dec 16:50 UTC); the reply already carries that '
                  'permalink, so no placeholder is left and the README stays as published.',
    'original': original,
    'original_sha256': sha(original),
    'original_note': 'Comment 7695607994 stays as it is. The reply links it and takes back one of its sentences.',
    'tracker_fix': f'{counts} replaces {COUNTS} on tracker main (gate_push.py). It rewrites the first paragraph, '
                   'which now links the published start-up and shutdown page, and the paragraph on connected qubes '
                   '(the unshown "No connected qube can cause this failure" is taken back), and adds a Models line. '
                   f'Diff against the current page: {TF}/DIFF.txt',
    'tracker_fix_sha256': sha(counts),
    'tracker_fix_base_sha256': '5ea2289806044d047db8725f5e921eda8381f0aa6bffdfc63b8414c0b25d2fd1',
    'api': 'POST https://api.github.com/repos/QubesOS/qubes-issues/issues/11352/comments {"body": <the planned file, '
           'unchanged>}',
    'council': council,
    'critic_models_checked': critics,
    'models': {
        'code analysis and main tests': 'anthropic/claude-opus-5-5 (lane EXP-11352-ORDER)',
        'Debian 13 and IPv6 tests, verification of the 77 runs and 27 code links':
            'ai-gateway/gemini/gemini-4-neon:xhigh (lane EXP-11352-ORDER-ver, all records)',
        'recount of the 77 runs': 'anthropic/claude-fable-5-2 (EXP-11352-ORDER-FABLE attempt 3, RECOUNT.txt)',
        'text': 'anthropic/claude-fable-5-2 (EXP-11352-ORDER-FABLE attempts 1 and 3, 14 Dec 19:58 to 15 Dec 10:08 '
                'UTC) and anthropic/claude-opus-5-5 (EXP-11352-ORDER-FABLE from 15 Dec 10:13 UTC, and this lane, '
                'which cut the reply to its short form). No Gemini model wrote any part.',
        'review': 'openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, ai-gateway/gemini/gemini-4-carbon, '
                  'anthropic/claude-opus-5-5 and anthropic/claude-fable-5-2; per round in council',
        'disclosure line': 'code analysis by Claude Opus 5.5, tests by Claude Opus 5.5 and Gemini 4 Neon, '
                           'verification by Gemini 4 Neon and Claude Fable 5.2, text by Claude Fable 5.2 and Claude '
                           'Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and '
                           'Claude Fable 5.2',
    },
    'writer': 'Claude Fable 5.2 wrote the first drafts; Claude Opus 5.5 revised them from 15 Dec 10:13 UTC under the '
              'workspace rule of 15 Dec (Fable 5.2 access constrained), and this lane (Claude Opus 5.5, chosen by '
              'the writer gate) cut the reply to its short form. Both writers are named in every disclosure.',
    'plan': f'{A2}/PLAN.md (section A2 at the end)',
    'facts': f'{A2}/FACTS.md, {A2}/RECOUNT.txt and the published README',
    'posting_conditions': [
        '1 TRACKER FIX, independent of the reply: apply it even if a later condition holds the reply. The staged '
        'counts page has tracker_fix_sha256 and the page on tracker main still has tracker_fix_base_sha256 '
        '(otherwise hold: DIFF.txt no longer applies). ~/.omo/agent/skills/qubes-description-quality/tools/'
        'style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab gives 0 failures on it; the 9 '
        'warnings expected are one on its Models line and 8 in paragraphs the update leaves unchanged. Apply it '
        'with gate_push.py, with a commit message that names Claude Fable 5.2 and Claude Opus 5.5 as the writers, '
        'and check that the page on main links the published start-up and shutdown README.',
        '2 REPLY BYTES. The planned file has planned_sha256 and contains the proof permalink, whose README on '
        'tracker main still has proof_readme_sha256. Run style-check with --kind comment and with --kind reply, '
        'both --repo QubesOS/qubes-issues, and paste the output into the judge note: 0 failures; the one S6 warning '
        'is the required disclosure sentence. The lane ran the council on these exact bytes (council field); post '
        'them unchanged. If the judge changes any byte, run one council round on the changed file (--kind reply '
        '--repo QubesOS/qubes-issues --author <the judge model>) and go on only with RESULT: clean.',
        '3 DISCLOSURE. Every valid critique in the council record ran on a model the disclosure names under review '
        '(critic_models_checked). If a later round adds a critic model it doesn\'t name, don\'t change the text: '
        'hold and tell the orchestrator.',
        '4 THREAD, the last step before the POST: re-read the live thread. Post only if all of these hold: the issue '
        'is open and not locked; 7739812232 is still the last comment (nobody, us included, has commented after '
        'it); each comment in pinned_comments_sha256 still has that body sha256 (compare the body bytes, not '
        'updated_at); ACTIONS.md shows no reply of ours on #11352 after 7695607994. Otherwise hold and tell the '
        'orchestrator, so a lane re-checks the reply against the new state.',
        '5 POST once, with the api above. Fetch the comment back and check that the body is byte for byte the '
        'planned file. Log it with log_action.sh. Never PATCH or delete 7695607994.',
    ],
    'not_before': '',
    'notes': 'Non-security answer to a user question, a reply we owe: we promised ryrona2 the start-up result '
             '(7688371138), and our comment 7695607994 holds a sentence the tests never showed. No attacker in the '
             'cases where blocked packets passed: a failed qubes-firewall start needs a fault in the firewall qube '
             'itself, and a stop or restart by hand needs root there. The reply answers ryrona2\'s restatement and '
             'their ordering question, takes back the unshown sentence, points to #2248 and takes no position on '
             'blocking forwarding by default. It addresses only ryrona2; the reporter (emanruse) refuses replies '
             'written with AI (7691049352). This lane shortened the round-14 text under the 15 Dec rule that '
             'replies stay short and keep testing information folded (PLAN.md, section A2): the visible text is the '
             'answer, and the test scope (Fedora 44 and Debian 13, the IPv6 state check, the untested system '
             'shutdown) is in one bold Testing and verification fold with the proof link. Kind and priority: none, '
             'not a new submission.',
}
with open(ITEM, 'w') as f:
    f.write(json.dumps(item, indent=1, ensure_ascii=False) + '\n')
print(ITEM)
print(item['planned_sha256'], item['tracker_fix_sha256'], item['original_sha256'])
