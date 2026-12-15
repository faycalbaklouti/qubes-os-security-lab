import hashlib
import json
import os
import re
import sys

R = '/srv/qubes-lab/runs/completion-20261212'
L = R + '/RESUBMIT-ISSUES-qi-2'
SNAP = R + '/GITHUB-SNAPSHOT'
LANE_HOST_TRANSCRIPTS = ('lane host aws4 (<lab-host>): /srv/lanes/RESUBMIT-ISSUES-qi-2/attempt-1/out.jsonl '
                         '(14 Dec, Claude Fable 5.2 on the anthropic and ai-gateway-anthropic routes), attempt-4/out.jsonl '
                         '(15 Dec 11:14-13:08 UTC, Claude Opus 5.5) and out.jsonl (15 Dec from 13:34 UTC, Claude Opus 5.5); '
                         'attempt-2 and attempt-3 (Claude Fable 5.1) touched no text. Every tool call that touched a body, '
                         'title or proof README, with its model: ' + L + '/body-writers.txt')

GROUNDS = {
    11350: ("Attacker: whoever controls one of the update mirrors of the community Arch Linux template. Control: the "
            "packages and package databases that mirror serves. Boundary: pacman in the template accepts packages signed "
            "with the pacman master secret key, which ships in the public template RPM, so a package of the attacker's "
            "choice could run as root in the template and every qube based on it. Precondition: a community Arch Linux "
            "template built since qubes-builder-archlinux f077e5e (January 2021), or a clone or standalone made from one; "
            "not installed by default. Shown on Qubes OS 4.3.2 with the published R4.3 template: from a local repository "
            "with SigLevel = Required, pacman installed a package signed with the key copied from the RPM and rejected one "
            "signed with an unrelated key. No attack from a mirror was run."),
    11351: ("Attacker: a malicious qube that controls its GUI agent (root in the qube). Boundary: the dom0 window frame and "
            "title bar, the trust indicator that names the qube and shows its color. Precondition: default GUI settings on "
            "the default Xfce desktop (gui-override-redirect not disabled). Shown on Qubes OS 4.3.2 with qubes-gui-daemon "
            "4.3.18 and 4.3.20, 5 of 5 tries each: a test program in place of the GUI agent made its window "
            "override-redirect inside the xfwm4 frame, covering the qube name and the frame on the left, right and bottom; "
            "a thin band of the qube's color stays at the top. The daemon was started by hand, and no fake title bar was "
            "drawn."),
    11358: ("Attacker: whoever supplies a backup that the user restores in paranoid mode, the mode meant for untrusted "
            "backups. Control: the backup, including the tags it lists for a qube. Boundary: the dom0 Admin API; the "
            "restored qube keeps the restore-only tag backup-restore-mgmt and gets the rights dom0 policy gives it "
            "(listing all qubes, creating qubes). Precondition: qvm-backup-restore --paranoid-mode, which is off by default "
            "and rarely used. Shown on Qubes OS 4.3.2 with the stock client: the restored qube kept the tag, and dom0 "
            "answered its admin.vm.List call. Creating a qube wasn't tested."),
}

NAMES = {'gpt-6.3-astra': 'GPT 6.3 Astra', 'gemini-4-neon': 'Gemini 4 Neon', 'gemini-4-carbon': 'Gemini 4 Carbon',
         'claude-opus-5-5': 'Claude Opus 5.5', 'claude-fable-5-2': 'Claude Fable 5.2'}


def council_rounds(item):
    rows = []
    base = R + '/COUNCIL/' + item
    for r in sorted(int(x.split('-')[1]) for x in os.listdir(base) if x.startswith('round-')):
        s = open('%s/round-%d/SUMMARY.md' % (base, r)).read()
        result = re.search(r'^RESULT: (\w+)', s, re.M).group(1)
        ok = []
        for line in s.splitlines():
            cells = [c.strip() for c in line.strip('|').split('|')]
            if len(cells) >= 2 and cells[1] == 'ok':
                m = re.search(r'\(actual: ([^)]*)\)', cells[0])
                model = (m.group(1) if m and m.group(1) != '-' else cells[0]).split('/')[-1]
                ok.append(NAMES.get(model, model))
        rows.append('round %d %s (%s)' % (r, result, ', '.join(ok) or 'no valid critique'))
    return ', '.join(rows)

TEXT = {
    11350: "Claude Fable 5.2 wrote the draft (14 Dec); Claude Opus 5.5 revised it (15 Dec 11:43-12:17 and 13:46-13:51 UTC).",
    11351: "Claude Fable 5.2 wrote all the prose (14 Dec); Claude Opus 5.5 changed only the model line (15 Dec 14:15 and 15:07 UTC).",
    11354: "Claude Fable 5.2 wrote the draft (14 Dec); Claude Opus 5.5 revised it (15 Dec 11:46-12:14 and 15:40 UTC).",
    11355: "Claude Fable 5.2 wrote the body (14 Dec); Claude Opus 5.5 changed only the model line (15 Dec 15:40 UTC).",
    11356: "Claude Fable 5.2 wrote the draft (14 Dec); Claude Opus 5.5 revised it (15 Dec 11:59, 14:02 and 14:40 UTC).",
    11358: "Claude Fable 5.2 wrote the draft and the corrected proof README (14 Dec); Claude Opus 5.5 revised the body (15 Dec 11:34-12:06 and 15:40 UTC).",
    11359: "Claude Fable 5.2 wrote the draft (14 Dec); Claude Opus 5.5 revised it (15 Dec 11:52 and 15:40 UTC) and the model line (14:15 UTC).",
    11362: "Claude Fable 5.2 wrote the body (14 Dec); nothing changed on 15 Dec.",
}

FIX_PRS = {
    11350: ['QubesOS/qubes-builder-archlinux#83', 'QubesOS/qubes-core-agent-linux#712'],
    11351: ['QubesOS/qubes-gui-daemon#193'],
    11354: ['QubesOS/qubes-vmm-xen#226'],
    11355: ['QubesOS/qubes-notification-proxy#24'],
    11356: ['QubesOS/qubes-gui-daemon#196'],
    11358: ['QubesOS/qubes-core-admin-client#543', 'QubesOS/qubes-core-admin#1032'],
    11359: ['QubesOS/qubes-core-admin-linux#251'],
    11362: ['QubesOS/qubes-core-agent-windows#19', 'QubesOS/qubes-windows-utils#11'],
}

EXTRA_NOTES = {
    11350: (" The fold is the whole raw log of the 12 Dec test (186 lines) with two stated changes: the run's test name "
            "became `test`, and the host's KSM setting was dropped from line 1. The first sentence and the scope sentence "
            "follow the grounds paragraph posted on 14 Dec (JQ-SECKIND-11350); this edit replaces that paragraph with the "
            "new Brief summary. Round 5 was the arbiter round of the council skill for the points open after round 4."),
    11351: (" marmarek reviewed QubesOS/qubes-gui-daemon#193 on 15 Dec 11:53 UTC with a design question about the fix; it "
            "doesn't dispute this issue, and the body names #193 only as the proposed fix and says what its test does. "
            "Re-check that thread before posting: if #193 has changed the way its test starts the daemon, hold the item."),
    11356: (" The steps keep the order of the published run. Round 2 rejected a critic's claim that they don't reproduce "
            "when typed one at a time, with evidence from xside.c at v4.3.20 (lines 716, 2608-2612, 508-511) and the "
            "before-trace of QubesOS/qubes-gui-daemon#196; rounds 3 and 4 confirmed it."),
    11358: (" Title change: only the tag, [bug:mid] to [sec:low], as SEC-KIND-XFAM decided; QubesOS/qubes-core-admin#1032 "
            "carries [sec:low] already. Order: (1) proof_step.py publishes the proof folder named in proof. It is a full "
            "copy of the tracker folder proofs/QubesOS__qubes-core-admin-client__543 (13 files, identical apart from one "
            "sentence of README.md: the 'Not covered' line becomes 'Not tried: a restore with a modified restore "
            "disposable.', the text the hold of SEC-KIND-XFAM names). It replaces the two tokens in body.md: PROOF_URL with "
            "the README permalink and PROOF_BASE with its folder, so 'Full log: PROOF_BASE/raw/run-c543c.log' becomes the raw "
            "log at the same corrected commit (the file is unchanged since fd4738b). planned_body_sha256 is the hash before "
            "that; proof_step.py records the new hash in proof_placeholders_replaced. (2) Check that the README at the new "
            "commit has the corrected sentence, then run one council round on the exact substituted body (plan decision 8; "
            "python3 /srv/lanes/council.py --item RESUBMIT-ISSUES-qi-2-11358 --round <next> --kind prose --repo "
            "QubesOS/qubes-issues on aws2) and post only on RESULT: clean. (3) The publication meets the hold_until of "
            "SEC-KIND-XFAM-QubesOS-qubes-core-admin-client-543, the retitle of #543 to [sec:low] with its new paragraph and "
            "permalink. Apply this item and that one together, so the issue and its fix PRs share the tag. This item carries "
            "the title change of SEC-KIND-XFAM-QubesOS-qubes-issues-11358 and replaces its paragraph insertion, so that held "
            "item must not be applied after this one. Check the live title and open state too."),
    11359: (" The fold links the proof folder of QubesOS/qubes-core-admin-linux#251 at c654971 and names the log by its "
            "ending, because the file name trips the style checker's lab-name rule (plan decision 6); nothing needs "
            "publishing."),
    11362: (" The fold and steps come from the 12 Dec run in a Windows 11 qube with the shipped Qubes Windows Tools "
            "4.3.0-1 (tracker 7a5375e); the earlier Wine run is dropped."),
}


def sha(b):
    return hashlib.sha256(b).hexdigest()


def first_proof_link(body):
    m = re.search(r'^Full (?:log|output): .*?(https://github\.com/faycalbaklouti/qubes-os-security-lab/(?:blob|tree)/[0-9a-f]{40}/[^\s)]+)', body, re.M)
    return m.group(1) if m else None


def main(numbers):
    index = json.load(open(SNAP + '/INDEX.json'))
    out = []
    for n in numbers:
        d = L + '/ISSUE-qubes-issues-%d' % n
        body = open(d + '/body.md', 'rb').read()
        snap = json.load(open(SNAP + '/QubesOS__qubes-issues__%d.json' % n))
        rounds = sorted(int(x.split('-')[1]) for x in os.listdir(R + '/COUNCIL/RESUBMIT-ISSUES-qi-2-%d' % n) if x.startswith('round-'))
        last = rounds[-1]
        summary = open(R + '/COUNCIL/RESUBMIT-ISSUES-qi-2-%d/round-%d/SUMMARY.md' % (n, last)).read()
        result = re.search(r'^RESULT: (\w+)', summary, re.M).group(1)
        last_input = open(R + '/COUNCIL/RESUBMIT-ISSUES-qi-2-%d/round-%d/inputs/body.md' % (n, last), 'rb').read()
        text = body.decode('utf-8')
        model_line = next(l for l in text.splitlines() if l.startswith('Models used:'))
        title_now = snap['title']
        new_title = open(d + '/title.txt').read().strip() if os.path.exists(d + '/title.txt') else None
        item = {
            'id': 'RESUBMIT-ISSUES-qi-2-qubes-issues-%d' % n,
            'lane': 'RESUBMIT-ISSUES-qi-2',
            'kind': 'issue-edit',
            'target': 'QubesOS/qubes-issues#%d' % n,
            'target_url': 'https://github.com/QubesOS/qubes-issues/issues/%d' % n,
            'planned': [d + '/body.md'],
            'planned_body_sha256': sha(body),
            'last_round_body_sha256': sha(last_input),
            'current_title': title_now,
            'current_title_sha256': sha(title_now.encode('utf-8')),
            'current_body_sha256_at_snapshot': sha(snap['body'].encode('utf-8')),
            'snapshot_taken_at': index.get('taken_at'),
            'snapshot_updated_at': snap.get('updatedAt'),
            'tag': re.search(r'\[(\w+:\w+)\]$', new_title or title_now).group(1),
            'council_record': R + '/COUNCIL/RESUBMIT-ISSUES-qi-2-%d' % n,
            'last_round': last,
            'council_result': result,
            'council_rounds': council_rounds('RESUBMIT-ISSUES-qi-2-%d' % n),
            'plan': L + '/PLAN.md',
            'plan_council_record': R + '/COUNCIL/RESUBMIT-ISSUES-qi-2-plan',
            'responses': sorted(d + '/' + f for f in os.listdir(d) if f.startswith('RESPONSES-round-')),
            'facts': d + '/FACTS.md',
            'style_check': d + '/style-check.txt',
            'linked_fix_prs': FIX_PRS[n],
            'proof': first_proof_link(text),
            'not_before': '',
            'model_line': model_line,
            'model_line_sources': {
                'history': R + '/RESUBMIT-ATTRIB/attribution.json, entry https://github.com/QubesOS/qubes-issues/issues/%d '
                           '(copy: %s/context/%d/attribution-%d.json)' % (n, L, n, n),
                'council': 'SUMMARY.md and RESPONSES.md of every round under council_record, named by the model that '
                           'actually answered: ' + council_rounds('RESUBMIT-ISSUES-qi-2-%d' % n) + '. Plan council '
                           '(covers all eight issues): ' + council_rounds('RESUBMIT-ISSUES-qi-2-plan'),
                'text': TEXT[n] + ' Transcripts: ' + LANE_HOST_TRANSCRIPTS,
            },
            'notes': ('Edit in place of the issue body. Re-read the live issue (title, open state, body, edit history, '
                      'comments) right before the PATCH, and hold the item if the body hash differs from '
                      'current_body_sha256_at_snapshot, the title from current_title, or if a comment quotes the body. The snapshot shows no comment quoting a body sentence and no maintainer '
                      'disputing the finding; all fix PRs in linked_fix_prs are open. Style check: 0 failures; the WARN '
                      'S6 on the single-line Models used record stays, and a title-prefix WARN, where present, stays '
                      'because the brief allows a title change only with a new kind tag.' + EXTRA_NOTES.get(n, '')),
        }
        if new_title and new_title != title_now:
            item['title'] = new_title
            item['notes'] = 'New title: %r (was %r). ' % (new_title, title_now) + item['notes']
        if n in GROUNDS:
            item['security_grounds'] = GROUNDS[n]
        if n == 11358:
            item['proof'] = L + '/proof-for-publish/QubesOS__qubes-core-admin-client__543'
            item['proof_author_lane'] = 'RESUBMIT-ISSUES-qi-2'
            item['raw_log'] = ('PROOF_BASE/raw/run-c543c.log, replaced at publication; today the same file is at '
                               'https://github.com/faycalbaklouti/qubes-os-security-lab/blob/fd4738b4c79bb6e577852dd62aece31ed8cc2d2c/'
                               'proofs/QubesOS__qubes-core-admin-client__543/raw/run-c543c.log')
        if 'PROOF_URL' in text and n != 11358:
            raise SystemExit('unexpected PROOF_URL in %d' % n)
        if sha(body) != sha(last_input):
            raise SystemExit('body of %d differs from the input of its last round %d' % (n, last))
        if result != 'clean':
            raise SystemExit('last round of %d is %s' % (n, result))
        path = L + '/queue-drafts/%s.json' % item['id']
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, 'w') as f:
            json.dump(item, f, indent=1, ensure_ascii=False)
            f.write('\n')
        out.append((n, last, result, sha(body)[:16], item.get('title', '-'), item['proof']))
    for row in out:
        print(*row)


if __name__ == '__main__':
    main([int(a) for a in sys.argv[1:]])
