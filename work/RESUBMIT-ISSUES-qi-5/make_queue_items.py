#!/usr/bin/env python3
"""Usage: make_queue_items.py [--write] ISSUE...  (--write also copies each item to the lab host's judge queue)"""
import glob
import hashlib
import json
import os
import re
import subprocess
import sys

LANE = 'RESUBMIT-ISSUES-qi-5'
OUT = f'/srv/lanes/{LANE}/out'
COUNCIL = '/srv/lanes/council'
RUNS = '/srv/qubes-lab/runs/completion-20261212'
AWS_LANE = f'{RUNS}/{LANE}'
SSH = ['ssh', '-n', '-o', 'BatchMode=yes', '-o', 'ControlMaster=no', '-o', 'ControlPath=none', 'aws']
TRACKER = 'https://github.com/faycalbaklouti/qubes-os-security-lab/blob/'

STATIC = {
    '11381': {'pr': 'QubesOS/qubes-video-companion#49',
              'proof': TRACKER + '901b079b0f6b64c76f99fff7d758485fe2fc704a/proofs/QubesOS__qubes-video-companion__49/README.md',
              'verification': 'attribution.json (issue entry: Claude Opus 5.5)',
              'notes': 'The links in the body are tracker permalinks at 901b079b, already public. The two code links point at core3ext/qvc/__init__.py at 59c77ad, the head of release4.3 (tag v4.3.2-1).'},
    '11382': {'pr': 'QubesOS/qubes-antievilmaid#49',
              'proof': TRACKER + '188922135a5ae3c132b8f35b8982ab7b86999a52/proofs/QubesOS__qubes-antievilmaid__49/README.md',
              'verification': 'attribution.json (issue entry: Claude Opus 5.5; PR entry: unknown)',
              'notes': 'The links in the body are tracker permalinks at 18892213, already public. The kind stays [bug:mid]: the cross-family kind review (SEC-KIND-XFAM) found that the security claim needs more evidence.'},
    '11383': {'pr': 'QubesOS/qubes-core-admin-client#545',
              'proof': f'{AWS_LANE}/proof-for-publish/QubesOS__qubes-issues__11383-steps/',
              'verification': 'attribution.json (issue entry: Claude Opus 5.5) and this lane\'s run of the steps on 14 Dec 2026 at 20:44 UTC by Claude Fable 5.2',
              'notes': 'The fold links PROOF_URL: publish proof-for-publish/QubesOS__qubes-issues__11383-steps/ and replace PROOF_URL with the permalink of its README.md. #11383 is the verify-only case of the open QubesOS/qubes-issues#3498 (the body says so); whether to close #11383 in favour of #3498 is for the orchestrator, not part of this edit.'},
    '11384': {'pr': 'QubesOS/qubes-desktop-linux-manager#366',
              'proof': TRACKER + '98b726fe6e5c1d190c8ba163fab9e9e4efdc43c0/proofs/QubesOS__qubes-desktop-linux-manager__366/README.md',
              'verification': 'attribution.json (issue entry: Claude Opus 5.5)',
              'notes': 'The links and the screenshot are tracker permalinks at 98b726fe, already public. The screenshot is a capture of the real screen and shows lab qube names in the menu; a new capture with role-named qubes is a follow-up in SUMMARY.md.'},
    '11386': {'pr': 'QubesOS/qubes-builder-gentoo#15',
              'proof': f'{AWS_LANE}/proof-for-publish/QubesOS__qubes-issues__11386-steps/',
              'verification': 'attribution.json (issue entry: Claude Opus 5.5) and this lane\'s runs of the script on 14 Dec 2026 21:08 UTC and 15 Dec 2026 10:27 UTC by Claude Opus 5.5',
              'grounds': 'Attacker: someone who controls a Gentoo mirror or who can modify network traffic (the build script\'s default download URL is plain http://distfiles.gentoo.org). Boundary: the template build\'s signature check, which should accept only Gentoo-signed hashes for the stage3 tarball that becomes the template. Precondition: a Gentoo template build; neither R4.3 community template repository listed a Gentoo template on 14 Dec 2026. Shown: on 15 Dec 2026 the stock build script (qubes-builder-gentoo at c668a71, on Ubuntu 24.04 with GnuPG 2.4.4) accepted a Gentoo-signed file with an unsigned SHA512 line appended and extracted a dummy tarball; a full template build was not run.',
              'notes': 'The fold links PROOF_URL: publish proof-for-publish/QubesOS__qubes-issues__11386-steps/ and replace PROOF_URL with the permalink of its README.md. The title and the [sec:low] tag were set by the judge JQ-SECKIND-CLOSE on 14 Dec 2026 at 21:05 UTC (with the same tag on the fix PR); this edit replaces the whole body, including the paragraph that judge inserted.'},
    '11387': {'pr': 'QubesOS/qubes-gentoo#41',
              'proof': f'{AWS_LANE}/proof-for-publish/QubesOS__qubes-issues__11387-steps/',
              'verification': 'attribution.json (issue entry: Claude Opus 5.5) and this lane\'s run of the steps on 14 Dec 2026 at 20:53 UTC by Claude Fable 5.2',
              'grounds': 'Attacker: someone who controls the Git server for Qubes sources (the ebuilds fetch from github.com over HTTPS by default). Boundary: the Gentoo overlay\'s signature check, which should bind a trusted signature to the tag the ebuild asks for. Precondition: a Gentoo template (none in the R4.3 community template repositories on 14 Dec 2026) and an older commit that still has a tag with a trusted signature. Shown: on 14 Dec 2026, outside Portage in a plain clone, the stock check (release4.2 at b166e17) accepted v4.2.38 after the tag was moved to the commit of v4.2.26 (rc=0); Portage itself was not run.',
              'notes': 'The fold links PROOF_URL: publish proof-for-publish/QubesOS__qubes-issues__11387-steps/ and replace PROOF_URL with the permalink of its README.md. The title and the [sec:low] tag were set by the judge JQ-SECKIND-CLOSE on 14 Dec 2026 at 21:05 UTC (with the same tag on the fix PR, whose base is release4.2, so GitHub doesn\'t link it to the issue by itself); this edit replaces the whole body, including the paragraph that judge inserted. Follow-up outside this edit: proofs/QubesOS__qubes-gentoo__41/README.md Part 1 claims stock results for cases C and D that its log doesn\'t contain; the body doesn\'t link that record.'},
    '11388': {'pr': 'QubesOS/qubes-gui-agent-wayland#1',
              'proof': TRACKER + 'af08329cb828f14464e5793646a722e92d8b858c/proofs/QubesOS__qubes-gui-agent-wayland__1/README.md',
              'verification': 'attribution.json (issue entry: Gemini 4 Carbon; PR entry: Claude Opus 5.5)',
              'notes': 'The links in the body are tracker permalinks at af08329c, already public. Follow-up outside this edit: that record\'s README says the build used -Dwerror=false, but wl-build.sh, the script that ran, has no such flag.'},
    '11389': {'pr': 'QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101',
              'proof': f'{AWS_LANE}/proof-for-publish/QubesOS__qubes-issues__11389-steps/',
              'verification': 'attribution.json (issue entry: Claude Opus 5.5) and this lane\'s run of the steps on 14 Dec 2026 at 20:50 UTC by Claude Fable 5.2',
              'notes': 'The fold links PROOF_URL: publish proof-for-publish/QubesOS__qubes-issues__11389-steps/ and replace PROOF_URL with the permalink of its README.md. The other links are tracker permalinks at c84ea573, already public.'},
}

NAMES = {'openai/gpt-6.3-astra': 'GPT 6.3 Astra', 'ai-gateway/gemini/gemini-4-neon': 'Gemini 4 Neon',
         'ai-gateway/gemini/gemini-4-carbon': 'Gemini 4 Carbon', 'anthropic/claude-opus-5-5': 'Claude Opus 5.5',
         'anthropic/claude-fable-5-2': 'Claude Fable 5.2', 'gemini-4-carbon': 'Gemini 4 Carbon', 'gemini-4-neon': 'Gemini 4 Neon',
         'gpt-6.3-astra': 'GPT 6.3 Astra', 'claude-fable-5-2': 'Claude Fable 5.2', 'claude-opus-5-5': 'Claude Opus 5.5'}


def sha(path):
    return hashlib.sha256(open(path, 'rb').read()).hexdigest()


def rounds(n):
    out = []
    dirs = [p for p in glob.glob(f'{COUNCIL}/{LANE}-{n}/round-*') if re.fullmatch(r'round-\d+', os.path.basename(p))]
    for d in sorted(dirs, key=lambda p: int(p.rsplit('-', 1)[1])):
        summ = os.path.join(d, 'SUMMARY.md')
        if not os.path.exists(summ):
            out.append((int(d.rsplit('-', 1)[1]), 'no SUMMARY.md', [], d))
            continue
        text = open(summ).read()
        res = re.search(r'RESULT: (\w+)', text).group(1)
        ok = []
        for m in re.finditer(r'^\| (\S+)(?: \(actual: ([^)]*)\))? \| ok \|', text, re.M):
            actual = [a.strip() for a in (m.group(2) or '').split(',') if a.strip() and a.strip() != '-']
            names = sorted({NAMES.get(a, NAMES.get('ai-gateway/' + a, a)) for a in actual} or {NAMES.get(m.group(1), m.group(1))})
            ok.append(' with '.join(names) if len(names) > 1 else names[0])
        out.append((int(d.rsplit('-', 1)[1]), res, ok, d))
    return out


def snapshot(n):
    code = ("import json,hashlib;j=json.load(open('%s/GITHUB-SNAPSHOT/QubesOS__qubes-issues__%s.json'));"
            "i=json.load(open('%s/GITHUB-SNAPSHOT/INDEX.json'));c=j.get('comments');"
            "print(json.dumps({'taken_at':i.get('taken_at'),'sha':hashlib.sha256((j.get('body') or '').encode()).hexdigest(),"
            "'title':j.get('title'),'state':j.get('state'),'comments':(len(c) if isinstance(c,list) else (c or {}).get('totalCount', len((c or {}).get('nodes',[]))))}))") % (RUNS, n, RUNS)
    return json.loads(subprocess.run(SSH + ['python3', '-c', json.dumps(code)], capture_output=True, text=True, check=True).stdout)


def build(n):
    d = f'{OUT}/ISSUE-qubes-issues-{n}'
    body = f'{d}/body.md'
    rs = rounds(n)
    last_n, last_res, last_ok, last_dir = rs[-1]
    same = sha(f'{last_dir}/inputs/body.md') == sha(body)
    if last_res != 'clean' or not same:
        return None, f'{n}: not queued (last round {last_n}: {last_res}, input identical: {same})'
    text = open(body).read()
    model_line = [l for l in text.splitlines() if l.startswith('Models used:')][-1]
    snap = snapshot(n)
    title = open(f'{d}/title.current.txt').read().strip()
    if snap['title'] != title:
        return None, f'{n}: live title changed: {snap["title"]!r}'
    sc = sorted(glob.glob(f'{d}/style-check-r*.txt'))[-1]
    s = STATIC[n]
    council = '; '.join(f'round {r}: {res}, valid critiques by ' + ', '.join(ok) for r, res, ok, _ in rs)
    council += ('. Round 3 first ran on 15 Dec 2026 from 10:39 UTC and was cut off at 10:44 UTC when the lane\'s run ended; '
                'it is kept as round-3-interrupted-20261215T1044Z with a RESPONSES.md, and round 3 was run again.')
    item = {
        'id': f'{LANE}-qubes-issues-{n}', 'lane': LANE, 'kind': 'body-edit',
        'target': f'QubesOS/qubes-issues#{n}', 'target_url': f'https://github.com/QubesOS/qubes-issues/issues/{n}',
    }
    if 'grounds' in s:
        item['security_grounds'] = s['grounds']
    item.update({
        'planned': [f'{AWS_LANE}/ISSUE-qubes-issues-{n}/body.md'],
        'planned_body_sha256': sha(body),
        'current_body_sha256_at_snapshot': snap['sha'], 'snapshot_taken_at': snap['taken_at'],
        'title': f'unchanged: {title}',
        'council_record': f'{RUNS}/COUNCIL/{LANE}-{n}',
        'last_round': last_n, 'council_result': last_res,
        'style_check': f'{AWS_LANE}/ISSUE-qubes-issues-{n}/{os.path.basename(sc)}',
        'proof': s['proof'],
        'linked_fix_pr': 'https://github.com/' + s['pr'].replace('#', '/pull/'),
        'not_before': '',
        'model_line': model_line,
        'model_line_sources': {
            'history': f'{RUNS}/RESUBMIT-ATTRIB/attribution.json, entries for QubesOS/qubes-issues#{n} and {s["pr"]} '
                       f'(copy: {AWS_LANE}/ISSUE-qubes-issues-{n}/ctx/attribution-{n}.json). Finding: as recorded there. '
                       f'Verification: {s["verification"]}.',
            'council': f'Each round\'s SUMMARY.md and RESPONSES.md under council_record: {council}',
            'text': 'Writer transcripts on aws2: /root/.omo/agent/sessions/--srv-lanes-RESUBMIT-ISSUES-qi-5--/ (sessions of 14 Dec 19:44, '
                    '15 Dec 10:03 and 15 Dec 11:17 UTC) and /srv/lanes/RESUBMIT-ISSUES-qi-5/attempt-1/out.jsonl, attempt-2/out.jsonl. '
                    'Claude Fable 5.2 wrote the first draft (14 Dec 2026, 20:18-20:19 UTC); Claude Opus 5.5 (anthropic and '
                    'ai-gateway-anthropic routes) made every later edit (14 Dec from 21:00 UTC, including a memory-reflection fork on '
                    'Opus 5.5 that edited 11381-11383 between 20:55 and 21:02 UTC, and 15 Dec). GPT 6.3 Astra (14 Dec 21:10 UTC) and '
                    'Claude Fable 5.1 (15 Dec 10:41-10:44 UTC) answered only turns that ended in an error, with no text and no tool call. '
                    'The title wording credit (where the line has one) is the title history in title-history.json.',
        },
        'notes': ('Kind body-edit: an edit in place of the issue body only (the posting format\'s issue-edit without a title). '
                  f'Keep the existing title and tag; the brief allows a new title only where the kind tag changed, and it did not change in this lane. '
                  f'Check the live body against current_body_sha256_at_snapshot and re-read the comments: the snapshot of {snap["taken_at"]} '
                  f'has {snap["comments"]} comments on the issue, so no sentence is quoted. Fix PR {s["pr"]} is open. '
                  'Style check: 0 failures; WARN lines are the title prefix (outside this brief), the lead naming the command, path or '
                  'qube the user meets, and S6 on the fixed-form Models used line, answered in NOTES.md. ' + s['notes']),
    })
    return item, f'{n}: ready (round {last_n} clean, sha {item["planned_body_sha256"][:12]})'


def main():
    write = '--write' in sys.argv
    for n in [a for a in sys.argv[1:] if a.isdigit()]:
        item, msg = build(n)
        print(msg)
        if item and write:
            path = f'{OUT}/queue/{item["id"]}.json'
            os.makedirs(os.path.dirname(path), exist_ok=True)
            open(path, 'w').write(json.dumps(item, indent=2, ensure_ascii=False) + '\n')
            subprocess.run(['scp', '-q', '-o', 'BatchMode=yes', path, f'aws:{RUNS}/JUDGE-QUEUE/items/'], check=True)
            print(f'   queued {RUNS}/JUDGE-QUEUE/items/{item["id"]}.json')


if __name__ == '__main__':
    main()
