#!/usr/bin/env python3
import json
import os
import subprocess

R = '/srv/qubes-lab/runs/completion-20261212'
L = R + '/EXP-U33-F01-FABLE'
C = R + '/COUNCIL'
OUT = '/srv/lanes/EXP-U33-F01-FABLE/work/queue-after-grant'

listing = subprocess.run(
    ['ssh', 'aws', 'for i in EXP-U33-F01 EXP-U33-F01-issue; do for d in %s/$i/round-*; do '
     'r=$(grep -m1 "^RESULT:" $d/SUMMARY.md); [ -f $d/RESPONSES.md ] && resp=true || resp=false; '
     'echo "$i|$(basename $d)|$(head -1 $d/SUMMARY.md)|$r|$resp|$d"; done; done' % C],
    capture_output=True, text=True, check=True).stdout

rounds = {}
for line in listing.splitlines():
    item, rnd, head, res, resp, d = line.split('|')
    kind = head.split('(', 1)[1].split(',', 1)[0]
    rounds.setdefault(item, []).append({'round': rnd, 'kind': kind, 'result': res, 'responses': resp == 'true', 'dir_aws': d})


def order(r):
    num = r['round'].split('-')[1]
    return (int(num), r['round'])


for k in rounds:
    rounds[k].sort(key=order)

GROUNDS = ("SECURITY GROUNDS (Qubes OS threat model): the attacker is a compromised qube that provides a block device to a Windows qube. "
           "It controls its own XenStore backend entry for that disk and can raise sector-size while the disk is attached. Boundary: qube "
           "isolation; the Windows qube's xenvbd frontend then sends pages of unrelated guest memory to that qube. Precondition: Qubes Windows "
           "Tools 4.3.0-1 (xenvbd 9.1.0.0, built from the pin db1af4dede92) and a block device from another qube attached to the Windows qube, "
           "which is not the default setup. Shown live on Qubes OS 4.3.2 on real hardware (Xen 4.19.6, KSM off, Windows 11, Driver Verifier "
           "off): one 4 KiB raw write reached the backend as 32 KiB at 8 times the offset, with 20,495 bytes of other guest memory, one page of "
           "it from another process's buffer; the control run and the reference build leaked nothing. Xen's SUPPORT.md (master, lines 559-563) "
           "says the Windows frontend trusts its backend, so upstream gets a normal bug report; Qubes OS treats a device-providing qube as "
           "untrusted (the same class as QSB-082 for XSA-403).")
PENDING = ("NOT QUEUED YET: council.py stops councils after round 3, and this item's next round needs the orchestrator's grant file. "
           "After the grant, run the runner script named here, take the cut text as the final text, and queue this item with that file "
           "and its council record.")
PROOF_MAIN = L + '/proof-for-publish/xenproject__xenvbd__live-sector-size-memory-leak'
PROOF_DV = L + '/proof-for-publish/xenproject__xenvbd__sector-size-and-sg-bounds'

mail = {
    'id': 'EXP-U33-F01-mail', 'lane': 'EXP-U33-F01-FABLE', 'kind': 'mail',
    'target': 'win-pv-devel@lists.xenproject.org (new thread, no In-Reply-To)',
    'planned': [L + '/work/out/mail-r9.txt'], 'proof': '', 'not_before': '',
    'notes': (PENDING + ' Grant: /srv/lanes/council/EXP-U33-F01/GRANT-ROUND-9 on aws2; runner: bash '
              '/srv/lanes/EXP-U33-F01-FABLE/work/run_mail_r9.sh. ' + GROUNDS +
              ' Format: a bug report without a patch, as Tu Dinh asked for the project (win-pv-devel 2026-12 msg00075 and msg00082): no '
              'Signed-off-by, no Tested-by, no diff and no pointer to one. From is set by the judge. Replace PROOF_URL with the permalink '
              'of the published README of xenproject__xenvbd__live-sector-size-memory-leak before sending.'),
    'to': ['win-pv-devel@lists.xenproject.org'],
    'cc': ['Owen Smith <owen.smith@citrix.com>', 'Tu Dinh <ngoc-tu.dinh@vates.tech>'],
    'recipient_sources': ['xenvbd MAINTAINERS lines 46 and 48 at master df4cd2c55715 (Owen Smith, Tu Dinh)',
                          'win-pv-devel 2026-12 msg00075 and msg00082: Tu Dinh answers our reports for the project'],
    'subject': 'xenvbd: raising sector-size on a live disk can leak guest pages to the backend',
    'mail_sha256_candidate': '2d6639c3ed5549d1f055f475b3063d2dcc9f163ec2f993f946263e6af33a2399',
    'council': rounds['EXP-U33-F01'] + [{'round': 'round-9', 'kind': 'mail', 'result': 'not run: COUNCIL-ROUND-CAP, needs GRANT-ROUND-9',
                                         'responses': False, 'dir_aws': ''}],
    'proof_published_from': [PROOF_MAIN, PROOF_DV],
    'supersedes': ['EXP-U33-ver-xenvbd-sector-size-report', 'EXP-U33-xenvbd-sector-size-sg-rfc'],
}

issue = {
    'id': 'EXP-U33-F01-issue', 'lane': 'EXP-U33-F01-FABLE', 'kind': 'new-issue', 'target': 'QubesOS/qubes-issues',
    'title': 'Windows qube can leak memory to its block device provider [sec:mid]',
    'template': 'Bug report (Markdown template)',
    'planned': [L + '/work/out/issue-r6.md', L + '/work/out/issue-r6-title.txt'], 'proof': '', 'not_before': '',
    'depends_on': 'EXP-U33-F01-mail: post only after that mail is in the win-pv-devel archive',
    'notes': (PENDING + ' Grant: /srv/lanes/council/EXP-U33-F01-issue/GRANT-ROUND-6 on aws2; runner: bash '
              '/srv/lanes/EXP-U33-F01-FABLE/work/run_issue_r6.sh, after the mail round so that its context has the final mail. '
              'SECURITY ITEM [sec:mid]; the security grounds are the first sentences of the Brief summary. ' + GROUNDS +
              ' Post only after EXP-U33-F01-mail is in the win-pv-devel archive: replace UPSTREAM_ARCHIVE_URL with its archive link and '
              'PROOF_URL with the README permalink. Regular Bug report template (priority mid). No @ben-grande mention: the issue is about '
              'the Windows PV storage driver, not disposables, deferred templates or his code.'),
    'council': rounds['EXP-U33-F01-issue'] + [{'round': 'round-6', 'kind': 'issue', 'result': 'not run: COUNCIL-ROUND-CAP, needs GRANT-ROUND-6',
                                               'responses': False, 'dir_aws': ''}],
    'proof_published_from': [PROOF_MAIN],
}

os.makedirs(OUT, exist_ok=True)
for name, obj in (('EXP-U33-F01-mail.json', mail), ('EXP-U33-F01-issue.json', issue)):
    path = os.path.join(OUT, name)
    with open(path, 'w') as fh:
        json.dump(obj, fh, indent=1, ensure_ascii=False)
        fh.write('\n')
    json.load(open(path))
    print(path, len(obj['council']), 'rounds')
