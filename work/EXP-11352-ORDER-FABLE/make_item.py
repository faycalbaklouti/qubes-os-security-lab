#!/usr/bin/env python3
import hashlib
import json
import sys

R = '/srv/qubes-lab/runs/completion-20261212'
L = f'{R}/EXP-11352-ORDER-FABLE'
PF = f'{L}/proof-for-publish'
COUNTS = 'proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/startup-shutdown-counts.md'
ITEM_ID = 'EXP-11352-ORDER-FABLE-comment-7695607994-edit'
ITEM = f'{R}/JUDGE-QUEUE/items/{ITEM_ID}.json'
THREAD = 'https://github.com/QubesOS/qubes-issues/issues/11352'


def sha(path):
    with open(path, 'rb') as f:
        return hashlib.sha256(f.read()).hexdigest()


council = open(sys.argv[1]).read().strip()
snapshot = open(sys.argv[2]).read().strip()
reply = f'{L}/reply.md'
readme = f'{PF}/QubesOS__qubes-issues__11352__start-up-and-shutdown/README.md'
counts = f'{PF}/tracker-fix/{COUNTS}'
original = f'{R}/EXP-11352-ORDER/originals/QubesOS__qubes-issues__11352__comment-7695607994.md'

item = {
    'id': ITEM_ID,
    'lane': 'EXP-11352-ORDER-FABLE',
    'kind': 'comment',
    'action': 'Post ONE new comment on QubesOS/qubes-issues#11352, answering ryrona2. Do not edit or delete comment '
              '7695607994.',
    'id_note': 'The id keeps the name the orchestrator gave this lane. The council chose a new comment (choice N, '
               'every critic of rounds 4 to 14) because ryrona2 answered 7695607994, and an edit would change what '
               'they answered. PLAN.md records the choice and the options.',
    'target': 'QubesOS/qubes-issues#11352',
    'target_ref': THREAD,
    'answers': f'{THREAD}#issuecomment-7728618887',
    'answers_sha256': 'a879587b6604f06f65f2ee3f56fbcd396fe5dd65b01ec5a144073e10d3e66244',
    'team_comment': f'{THREAD}#issuecomment-7734980171',
    'team_comment_sha256': '9f3a51249159669c62cce813fe7ea5e9dfa09cd09dd8abcedba8336b333187f2',
    'last_comment': f'{THREAD}#issuecomment-7736553689',
    'last_comment_sha256': '2d3ad92bf99d5c02de7a8ca99195056b963b09470cde5d043979f6abb925636d',
    'last_comment_note': 'andrewdavidwong (Qubes team) answered ryrona2 at 12:30:36Z, quoting the docs ("Firewalling '
                         'in Qubes is not intended to be a leak-prevention mechanism"). emanruse (the reporter) '
                         'answered him at 13:27:50Z about the wording of that docs page and asked him whether an '
                         'issue is open about it. Neither comment is addressed to us. The reply mentions neither and '
                         'takes no side (choice K in PLAN.md, rounds 10 to 14).',
    'planned': [reply],
    'planned_sha256': sha(reply),
    'original': original,
    'original_sha256': sha(original),
    'original_note': 'Comment 7695607994 stays as it is. The reply links it and takes back one of its sentences, so '
                     'its live body must still have original_sha256 when the reply is posted.',
    'supersedes': 'EXP-11352-ORDER-comment-7695607994-edit (held since 14 Dec 19:58 UTC). Its in-place edit is no '
                  'longer planned; never post it.',
    'snapshot': snapshot,
    'api': 'POST https://api.github.com/repos/QubesOS/qubes-issues/issues/11352/comments {"body": <the planned file '
           'with <PROOF_URL> replaced, after conditions 1 to 4>}',
    'proof': f'publish first (publish_and_push.py): {PF}/QubesOS__qubes-issues__11352__start-up-and-shutdown as '
             'proofs/QubesOS__qubes-issues__11352__start-up-and-shutdown; <PROOF_URL> = the commit permalink of its '
             'README.md',
    'proof_readme_sha256': sha(readme),
    'tracker_fix': f'{counts} replaces the file at the same path in the tracker (gate_push.py), after the proof '
                   'folder is on main. It changes the first paragraph, the paragraph on connected qubes (the unshown '
                   '"No connected qube can cause this failure" is taken back) and adds a last Models line. Diff '
                   f'against tracker main dc221b98: {PF}/tracker-fix/DIFF.txt',
    'tracker_fix_sha256': sha(counts),
    'tracker_fix_base_sha256': '5ea2289806044d047db8725f5e921eda8381f0aa6bffdfc63b8414c0b25d2fd1',
    'council': council,
    'models': {
        'code analysis and main tests': 'anthropic/claude-opus-5-5 (lane EXP-11352-ORDER)',
        'Debian 13 and IPv6 tests, verification of the 77 runs and 27 code links':
            'ai-gateway/gemini/gemini-4-neon:xhigh (lane EXP-11352-ORDER-ver, all records)',
        'recount of the 77 runs in this lane': 'anthropic/claude-fable-5-2 (attempt 3, recount.py, RECOUNT.txt)',
        'text': 'anthropic/claude-fable-5-2 (attempts 1 and 3, 14 Dec 19:58 to 15 Dec 10:08 UTC) and '
                'anthropic/claude-opus-5-5 (attempts 4 and 6, and the session from 15 Dec 13:13 UTC through '
                'ai-gateway-anthropic). anthropic/claude-fable-5-1 appears only in failed turns of attempts 4 and 5 '
                '(503, upstream unavailable) and wrote nothing. No Gemini turn in any attempt.',
        'review': 'openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, ai-gateway/gemini/gemini-4-carbon, '
                  'anthropic/claude-opus-5-5 and anthropic/claude-fable-5-2; per round in council',
        'disclosure line': 'code analysis by Claude Opus 5.5, tests by Claude Opus 5.5 and Gemini 4 Neon, '
                           'verification by Gemini 4 Neon and Claude Fable 5.2, text by Claude Fable 5.2 and Claude '
                           'Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and '
                           'Claude Fable 5.2',
    },
    'writer': 'Claude Fable 5.2 wrote the drafts; Claude Opus 5.5 revised them from 15 Dec 10:13 UTC under the '
              'workspace rule of 15 Dec (Fable 5.2 access constrained; the writer gate found Fable 5.1 failing too). '
              'Both writers are named in every disclosure. No Gemini model wrote any part.',
    'answer': f'{R}/EXP-11352-ORDER/ANSWER.md',
    'facts': f'{L}/FACTS.md and {L}/RECOUNT.txt',
    'plan': f'{L}/PLAN.md',
    'posting_conditions': [
        '1 PROOF, before any push. (a) The planned file has planned_sha256, the staged README has '
        'proof_readme_sha256, the staged counts page has tracker_fix_sha256, and the counts page on tracker main '
        'still has tracker_fix_base_sha256 (otherwise hold: DIFF.txt no longer applies). (b) '
        '~/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue --repo '
        'faycalbaklouti/qubes-os-security-lab gives 0 failures on the README and on the counts page. Expected '
        'warnings: the README\'s one S6 is its required Models line; of the counts page\'s 9, one is its Models line '
        'and 8 are in paragraphs this item leaves unchanged. (c) In the staged folder a grep for '
        'e2e-11352o|perf3bm|EXP-[0-9A-Z]|u27v|e2e-[a-z0-9]+|/root/e2e finds nothing, and no lab host name, instance '
        'ID, lane ID or address of a lab host or the workstation appears. Expected addresses: 198.51.100.77, '
        '198.51.100.78, 203.0.113.10, 192.0.2.1 and the qubes\' 10.137.x, 10.138.x and 10.139.1.1. The boot_id lines '
        'are per-boot UUIDs of test qubes and stay. (d) The earlier comparison the README cites still counts 29 '
        'pcap-check.txt files under proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall at '
        'c890846c, all with "RECORDS AGREE" and "only in the pcap: 0". Then publish the proof folder with '
        'publish_and_push.py, and after that apply the counts page with gate_push.py; both commit messages name '
        'Claude Fable 5.2 and Claude Opus 5.5 as the writers. After the pushes, open the README permalink logged '
        'out. Check that it shows the facts the reply relies on (rows 8 and 9 with the start requests during boot '
        'and both qvm-start results, row 10, the Debian 13 runs, the IPv6 state check) and that every relative link '
        'resolves at that commit. Check that the counts page on main links the new README.',
        '2 REPLY. Check again that the planned file has planned_sha256. Replace <PROOF_URL> with the commit '
        'permalink of the published README.md; that is the only byte change allowed. Run style-check with --kind '
        'comment and with --kind reply, both --repo QubesOS/qubes-issues, and paste the output into the judge note: '
        '0 failures; the one S6 warning is the required disclosure sentence. Then run one council round on the '
        'resolved bytes (--kind reply --repo QubesOS/qubes-issues --author anthropic/claude-opus-5-5), as the '
        'council skill requires for a judge change, and go on only if it says RESULT: clean; otherwise hold.',
        '3 DISCLOSURE. The disclosure names every model by the step it did. After the council round of condition 2, '
        'check the model of each critic session that gave a valid critique. If one holds a model the disclosure '
        'does not name under review, do not change the text: hold and tell the orchestrator, so the reply and the '
        'Models line of the published README are corrected together.',
        '4 THREAD, the last step before the POST: re-read the live thread. Post only if all of these hold: the issue '
        'is open and not locked; 7736553689 is still the last comment (nobody, us included, has commented after '
        'it); 7728618887 still has answers_sha256, 7734980171 team_comment_sha256 and 7736553689 '
        'last_comment_sha256; 7695607994 still exists with original_sha256; ACTIONS.md shows no reply of ours on '
        '#11352 after 7695607994. Otherwise hold and tell the orchestrator, so the lane re-checks the reply against '
        'the new comment. The published proof folder and counts page stay, because they are correct on their own.',
        '5 POST once, with the api above. Fetch the comment back and check the body is byte for byte the resolved '
        'text. Log it with log_action.sh. Never PATCH or delete 7695607994.',
    ],
    'not_before': '',
    'notes': 'Non-security answer to a user question: no attacker in the cases where blocked packets passed (a failed '
             'qubes-firewall start needs a fault in the firewall qube itself; a stop or restart by hand needs root '
             'in the firewall qube). The reply answers ryrona2\'s follow-up, says that the failed starts of '
             '7695607994 kept the connected qube running, and takes back that comment\'s unshown sentence. It '
             'addresses only ryrona2; the reporter (emanruse) refuses replies written with AI (7691049352). It takes '
             'no position on blocking forwarding by default, points to #2248, and doesn\'t mention or argue with the '
             'Qubes team comment 7734980171 or the reporter\'s answer to it, 7736553689 (both about the docs page). '
             'Untested scope stated in the reply: a real system shutdown, IPv6 traffic. Kind and priority: none, a '
             'reply we owe, not a new submission.',
}
with open(ITEM, 'w') as f:
    f.write(json.dumps(item, indent=1, ensure_ascii=False) + '\n')
print(ITEM)
print(item['planned_sha256'], item['proof_readme_sha256'], item['tracker_fix_sha256'], item['original_sha256'])
