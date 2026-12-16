import hashlib
import json
import os
import sys
from datetime import datetime, timezone

W = '/srv/lanes/PREJUDGE-20261216-0708-2/w'
OUT = os.path.join(W, 'verdicts')
os.makedirs(OUT, exist_ok=True)
NOW = datetime.now(timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')
JUDGE = 'anthropic/claude-opus-5-5 (Claude Opus 5.5; this session has no fallback messages)'
SNAP = 'GITHUB-SNAPSHOT taken 2026-12-16T07:20:38Z, PR web page and git ls-remote read at 07:24Z (anonymous API quota was used up)'


def sha(path):
    with open(os.path.join(W, path), 'rb') as f:
        return hashlib.sha256(f.read()).hexdigest()


def title(path):
    with open(os.path.join(W, path)) as f:
        return f.read().strip()


def chk(result, note):
    return {'result': result, 'note': note}


CAC_HOLD = (
    'The proof page that the body links (tracker 135db2a, proofs/QubesOS__qubes-core-admin-client__{n}-rework/README.md) '
    'opens with a commit list that has lost its hashes, followed by the stray shell error line "/bin/sh: 1: %h: not found"; '
    'maintainers reach that page from the Testing fold, so it must not show unfiltered script output. Lane RESUBMIT-V3-core-admin-client-2 '
    '(Claude) should restore the short hashes and remove that line in its proof-for-publish READMEs for 543, 544, 545 and 547, the publisher '
    'should republish them and models_step.py repoint the proof links; everything else passed and the item can then be re-judged unchanged.'
)

verdicts = {}

verdicts['RESUBMIT-V3-app-yubikey-PR-25'] = {
    'decision': 'post',
    'reason': ('Body-only edit (pr-keep): the code stays at 429312e, tree 3e48ad9f, already shape-reviewed as ship by GPT 6.3 Astra; the new '
               'body is the clean round-2 cut text with four recorded post-cut changes (two restored facts, one word-order fix for a high '
               'style-check WARN, one sentence join with no fact added or removed) and the pipeline proof-link repoint, and every fold line '
               'is in traces.md on the proof page.'),
    'tree_hash': '3e48ad9fe616c628a8219cf43c0a499038790912',
    'body_sha256': sha('RESUBMIT-V3-app-yubikey/PR-25/body.md'),
    'title': title('RESUBMIT-V3-app-yubikey/PR-25/title.txt'),
    'pr_head_seen': '429312ef25010e092ad0ba5ae96047b1c69873f3',
    'last_other_activity_seen': 'none (0 comments, 0 reviews by anyone; ' + SNAP + ')',
    'checks': {
        '1_maintainers_latest_word': chk('pass', 'No comment or review by anyone; PR open, head 429312e unchanged (snapshot 07:20:38Z, git ls-remote).'),
        '2_timing': chk('pass', 'No fixed wait; nothing to answer.'),
        '3_council': chk('pass', 'Code: plan round 1 (5 blocking, all answered in RESPONSES.md), shape round 2 ship on tree 3e48ad9f (GPT 6.3 Astra), reviewed diff equals the shipped diff. Body (-body): cut-only rounds 1 and 2 clean; body.md = round-2 cut text plus 4 changes each recorded in round-2/RESPONSES.md: restored limitation sentence and the word "real" (required facts), condition moved after the main clause (answers style-check T1 [high] WARN on the cut text), two testing sentences joined (same words, no fact added or removed; the "three to five sentences" rule it cites does not exist, noted as a deviation that changes nothing a reader learns), and the models_step.py proof-link repoint c8e93807 -> 135db2a4 (body with the old link has the queued sha 842df0db). No ORCHESTRATOR-DECISIONS.md needed.'),
        '4_authorship': chk('pass', 'Kept code by Claude Opus 5.5 (K1a-sub, DEEP-ATTRIB transcript evidence), stated honestly. Lane transcript /srv/lanes/RESUBMIT-V3-app-yubikey/out.jsonl on aws2: 265 assistant messages, all anthropic/claude-opus-5-5. prose_writer WRITER-OUT model=claude-opus-5-5. No Gemini span on a submitted file.'),
        '5_code': chk('pass', 'pr-keep, nothing pushed. Bundle head 429312e tree 3e48ad9f = tree_hash; 1 file +4; author/committer faycalbaklouti noreply, no trailers; no unit tests in the repo (guide), so no test commit. style-check commit-msg: 0 FAIL, 1 WARN prefix (maintainer subjects use rpm:/ci:; rewording would need a re-signed force push). shape: 0 FAIL, 0 WARN.'),
        '6_text': chk('pass', 'style-check pr-body: 0 FAIL, 0 WARN (120 visible words). Title ends [bug:mid] (SEC-KIND-SWEEP and SEC-KIND-XFAM: stays bug); no security-grounds paragraph (D4.9). Testing fold is plain sentences; decisive lines Y1/Y5/Y7/N1/N3/N5 and exit status 0/1 are verbatim in traces.md at 135db2a. Proof page has the per-step model table, matching attribution.json and the transcripts. Disclosure sentence last.'),
        '7_duplicates': chk('pass', 'Open PRs in the repo: #24 (marmarek, renamed password file) and #25; submissions.md lists only #25 from us.'),
        '8_reply': chk('n/a', 'No reply_file.'),
    },
}

verdicts['RESUBMIT-V3-builder-gentoo-PR-15'] = {
    'decision': 'post',
    'reason': ('The Gemini-written head is replaced by one Claude Opus 5.5 commit (tree b6937a1, shape round 2 ship) that verifies the stage3 '
               'against Gentoo\'s detached signature; body and title are the clean prose round with two recorded security-grounds restorations '
               'and one further deletion, the reply is its cut text byte for byte and answers DemiMarie\'s Sequoia question with the choice and '
               'its reason, and every claim is on the published proof page.'),
    'tree_hash': 'b6937a1adf93d5292b611e054cf9538627e04ef4',
    'body_sha256': sha('RESUBMIT-V3-builder-gentoo/PR-15/body.md'),
    'title': title('RESUBMIT-V3-builder-gentoo/PR-15/title.txt'),
    'pr_head_seen': '5c2610a7e874e20bcc5ab2759721cc1f8283ed2c',
    'last_other_activity_seen': '2026-12-14T16:53:26Z (DemiMarie, "Should Sequoia be used instead?"; ' + SNAP + ')',
    'reply_sha256': sha('RESUBMIT-V3-builder-gentoo/PR-15/reply.txt'),
    'checks': {
        '1_maintainers_latest_word': chk('pass', 'Latest other activity is DemiMarie\'s question (14 Dec 16:53Z); our 19:20Z comment offered sqv or gpg with the detached signature and she has not chosen. The revision takes the gpg option (needs nothing outside this repo), the plan and council weighed the sqv option, and the reply states the choice with its reason. No review, no newer comment; head 5c2610a unchanged.'),
        '2_timing': chk('pass', 'No fixed wait; the revision and reply answer the only open comment.'),
        '3_council': chk('pass', 'Plan round 1 (3 blocking, answered), patch round 2 clean, shape round 1 shrink (Gemini 4 Neon, dash-name bypass, fixed), shape round 2 ship on b6937a1 (GPT 6.3 Astra; TREE file recorded; reviewed patch equals shipped diff). Prose round 1 clean: body = cut text + 2 restored required facts ("I showed this" = what was shown; "must also work at all" = precondition) + 1 deleted sentence + PROOF_URL permalink, all recorded in RESPONSES.md; title equals cut-title. Reply round 1 clean: reply.txt equals cut-reply-r1.txt byte for byte.'),
        '4_authorship': chk('pass', 'Code and commit message by Claude Opus 5.5 (lane transcript on aws2: 950 assistant messages, all anthropic/claude-opus-5-5); no line of the Gemini 4 Neon/Carbon patch kept. Body and reply written by Claude Fable 5.1 (prose_writer logs model=claude-fable-5-1), cuts by GPT 6.3 Astra, restorations and disclosures by Claude Opus 5.5. Gemini 4 Neon only critiqued (shape round 1).'),
        '5_code': chk('pass', 'Bundle (sha256 ef9e865e = planned) head b13bab7, tree b6937a1 = tree_hash; one commit on main c668a71, 1 file +2/-8, no test framework in the repo (no test commit). Author/committer faycalbaklouti noreply, no Co-authored-by. style-check commit-msg 0 FAIL 0 WARN; shape (--last-review 2026-12-14T16:53:26Z) 0 FAIL 0 WARN.'),
        '6_text': chk('pass', 'style-check pr-body: 0 FAIL, 2 WARN: W12 possessive ("root\'s GnuPG home ... Ubuntu\'s", both plain and needed for the precondition) and W11 identifier density (GENTOO_DISTFILES, .asc, .DIGESTS are what a mirror operator must know). Title [sec:low] = SEC-KIND-XFAM confirmation and the same tag as QubesOS/qubes-issues#11386. The first paragraph gives attacker, control, boundary and what was shown, and the second the precondition. Decisive lines are verbatim in attack-B1/B4 and qb-fix-gnupg-home logs on the proof page (timestamps trimmed); latest-stage3 list has no SHA512 section (checked). Proof page has the per-step model table matching attribution.json and transcripts. Disclosure sentence last.'),
        '7_duplicates': chk('pass', 'Open PRs in the repo: #12, #13, #14 (unrelated), #15; submissions.md lists only #15 and issue #11386 from us.'),
        '8_reply': chk('pass', 'style-check reply: 0 FAIL, 1 WARN W11 (sqv, keys/, sequoia-sqv are what the switch would touch). It answers the Sequoia question in three sentences without repeating the body, and its last line starts "Written with AI assistance (". reply_sha256 is the file read.'),
    },
}

verdicts['RESUBMIT-V3-codewhitesec-qubes-keepass-PR-14'] = {
    'decision': 'post',
    'reason': ('Same tree b6f631db as the real-hardware run, now in a commit written in a readable Claude Opus 5.5 transcript with shape round 3 '
               'ship; the body is the clean round-2 cut text byte for byte apart from the PROOF_URL permalink, and every fold line is on the '
               'linked proof pages, with lab qube names mapped to role names.'),
    'tree_hash': 'b6f631db44fa219bae7886f1387b2f9e5ae2d1f7',
    'body_sha256': sha('RESUBMIT-V3-codewhitesec-qubes-keepass/PR-14/body.md'),
    'title': title('RESUBMIT-V3-codewhitesec-qubes-keepass/PR-14/title.txt'),
    'pr_head_seen': 'd87d050357629761b77222aaae93372883ad894d',
    'last_other_activity_seen': 'none (0 comments, 0 reviews by anyone; ' + SNAP + ')',
    'checks': {
        '1_maintainers_latest_word': chk('pass', 'No comment or review on the PR; head d87d050 unchanged. It fixes the user report codewhitesec/qubes-keepass#10.'),
        '2_timing': chk('pass', 'No fixed wait; nothing to answer.'),
        '3_council': chk('pass', 'Code: plan round 1 (3 blocking, answered), patch round 2 clean, shape round 3 ship on b6f631db (TREE recorded; reviewed patch equals shipped diff), GPT 6.3 Astra. Body: cut-only rounds 1-2 clean; body.md = round-2 cut-body.md with only PROOF_URL replaced by the 135db2a permalink. Title unchanged.'),
        '4_authorship': chk('pass', 'Commit and message rewritten by Claude Opus 5.5 (transcript on aws2: 300 assistant messages, all anthropic/claude-opus-5-5), giving the same tree as the tested patch. Body by Claude Opus 5.5 (prose_writer WRITER-OUT model=claude-opus-5-5), cuts by GPT 6.3 Astra. Gemini 4 Carbon appears only in the earlier verification record.'),
        '5_code': chk('pass', 'Bundle head 6e48f02, tree b6f631db = tree_hash = old head tree; 1 file +3/-1; no tests in the repo, so no test commit. Author/committer faycalbaklouti noreply, no trailers. style-check commit-msg 0 FAIL 0 WARN; shape 0 FAIL 0 WARN.'),
        '6_text': chk('pass', 'style-check pr-body: 0 FAIL, 0 WARN (81 visible words). [bug:mid], no security claim. Fold lines are verbatim in kp-run.log / out/*-trace.log (5b3e3b4) and wm-check-options.log (135db2a), with lab names e2e-k1a-kpvault/kpapp shown as vault/work and the password value as <test password> (C4.4 role names). The recheck page has the per-step model table matching attribution.json and transcripts. Disclosure sentence last.'),
        '7_duplicates': chk('pass', 'Open PRs in the repo: #11 (TOTP, unrelated) and #14; no other PR for #10.'),
        '8_reply': chk('n/a', 'No reply_file.'),
    },
}

cac = {
    543: dict(tree='36c8d59d6852214ecad7e39ea513dfbcc4f01a2f', head='8df821b6cb0ebf9f9be50eca0ad51c50d522e22e',
              last='none (0 comments, 0 reviews by anyone; ' + SNAP + ')',
              council='Plan round 1 (4 blocking, answered), patch round 2 clean, shape round 1 ship on 36c8d59d (TREE recorded; reviewed mbox equals shipped diff), GPT 6.3 Astra. Prose round 1 clean: body = cut text + restored "This was shown" (security ground) + whitespace + permalink, recorded in RESPONSES.md; title equals cut-title.',
              auth='All changed lines by Claude Opus 5.5 (lane transcript on aws2: 1395 assistant messages, all anthropic/claude-opus-5-5); body draft by Claude Opus 5.5 via prose_writer. Gemini 4 Neon/Carbon appear only in the earlier finding and review records.',
              code='Bundle head d995287, tree 36c8d59d = tree_hash, on main e0746d6: fix commit (dispvm.py only) then test commit; my run: dispvm tests 17/17 OK on main, on the fix commit and on the head; test_060 fails with the fix reverted. Author/committer faycalbaklouti noreply, no trailers. commit-msg: fix 1 WARN prefix "backup:" (used by merged commits on the file), test 0 WARN; shape 0 FAIL 0 WARN.',
              text='style-check pr-body: 0 FAIL, 1 WARN S6 on the one-sentence disclosure line (the rule requires one sentence). Title [sec:low] = SEC-KIND-XFAM and the live tag of QubesOS/qubes-issues#11358. The first paragraph gives the four grounds. Claims and the admin.vm.List lines are on the proof page. FAIL: that page shows "/bin/sh: 1: %h: not found" and commit entries without hashes.',
              dup='Open PRs in the repo checked (#457-#555): none other touches finalize_tags; submissions.md has only #543 and #11358.'),
    544: dict(tree='9b6534d2e73bbbe617ddc56a038ec62ce7d42058', head='9b36a8a3d863c0791b70cabcb91929a39e2519b4',
              last='2026-12-15T03:33:33Z (codecov bot report; the newest by a person is marmarek 2026-12-15T03:05:04Z "PipelineRetry"; ' + SNAP + ')',
              council='Plan round 1 (4 blocking, answered), patch round 2 clean, shape round 1 ship on 9b6534d2 (TREE recorded; reviewed mbox equals shipped diff), GPT 6.3 Astra. Prose round 1 clean (body = cut text + whitespace + permalink, no word changed); round 2 on the title clean, title equals its cut-title.',
              auth='Fix lines kept byte-identical from the posted commit by Claude Opus 5.5 (attribution.json); tests, split and messages by Claude Opus 5.5 in this lane (1395 messages, all Claude). Body by Claude Fable 5.1 via prose_writer, cut by GPT 6.3 Astra; the earlier Gemini 4 Neon body is replaced.',
              code='Bundle head ef8a939, tree 9b6534d2 = tree_hash, on main e0746d6: test that passes on main, fix, test that needs the fix. My run: test_043 fails with the fix reverted and passes on the branch; test_013/test_071 error on main and every commit alike (no X display). Author/committer faycalbaklouti noreply, no trailers. commit-msg 0 WARN on all three; shape (--last-review 2026-12-15T03:05:04Z) 0 FAIL 0 WARN.',
              text='style-check pr-body: 0 FAIL, 1 WARN S6 on the one-sentence disclosure line. [bug:low], no security paragraph. The policy-log lines and the notification claim are on the proof pages (role names mapped there). FAIL: the proof page shows "/bin/sh: 1: %h: not found" and commit entries without hashes.',
              dup='Open PR #533 also touches qvm-start-daemon but changes GUI start on guivm changes, not the audio-only spawn path; no duplicate.'),
    545: dict(tree='00e97786f274ffc44ec1f58fa4b49ca8b2bc3360', head='553dbb362dc94ef022c9aefdc61b8afabb26e695',
              last='none (0 comments, 0 reviews by anyone; ' + SNAP + ')',
              council='Plan round 1 (4 blocking, answered), patch rounds 2 (1 blocking, answered) and 3 clean, shape round 1 (1 blocking, answered) and round 2 ship on 00e97786 (TREE recorded; reviewed mbox equals shipped diff), GPT 6.3 Astra. Prose round 1 clean: body = cut text + whitespace + permalink; the title cut "exit nonzero" was rejected in RESPONSES.md because the PR title is the fix commit subject (D2.1), which went through patch rounds 2-3.',
              auth='All code and tests rewritten by Claude Opus 5.5 in this lane (all-Claude transcript); body by Claude Fable 5.1 and Claude Opus 5.5 via prose_writer, cut by GPT 6.3 Astra; the earlier Gemini 4 Neon body is replaced.',
              code='Bundle head 25f939e, tree 00e97786 = tree_hash, on main e0746d6: fix commit (restore.py only) then test commit. My run: restore tests 7/7 OK on main and the fix commit, 9/9 on the head; test_030 and test_031 fail with the fix reverted. Every cleanup_tar2() caller uses wait=True, so the import exit code is read after join. Author/committer faycalbaklouti noreply, no trailers. commit-msg: fix 1 WARN prefix "backup/restore:" (used on this file before), test 0 WARN; shape 0 FAIL, 1 WARN old-tests (the extended import line).',
              text='style-check pr-body: 0 FAIL, 1 WARN S6 on the one-sentence disclosure line. Title [bug:low] matches PRIORITY-qubes-issues-11402 ("tag: [bug:low]"). Decisive lines are on the proof page. FAIL: that page shows "/bin/sh: 1: %h: not found" and commit entries without hashes. Follow-up after the push: QubesOS/qubes-issues#11383 and #11401 still name #545 as their fix.',
              dup='Open PR #553 (others) adds backup test helpers, not this fix; no duplicate.'),
}
for n, c in cac.items():
    d = f'RESUBMIT-V3-core-admin-client-2/PR-{n}'
    verdicts[f'RESUBMIT-V3-core-admin-client-2-PR-{n}'] = {
        'decision': 'hold',
        'reason': CAC_HOLD.format(n=n),
        'tree_hash': c['tree'],
        'body_sha256': sha(f'{d}/body.md'),
        'title': title(f'{d}/title.txt'),
        'pr_head_seen': c['head'],
        'last_other_activity_seen': c['last'],
        'checks': {
            '1_maintainers_latest_word': chk('pass', 'No maintainer request open' + (' (marmarek\'s only comment is "PipelineRetry", a CI retrigger)' if n == 544 else '') + '; PR open, head unchanged.'),
            '2_timing': chk('pass', 'No fixed wait; nothing to answer.'),
            '3_council': chk('pass', c['council']),
            '4_authorship': chk('pass', c['auth']),
            '5_code': chk('pass', c['code']),
            '6_text': chk('fail', c['text']),
            '7_duplicates': chk('pass', c['dup']),
            '8_reply': chk('n/a', 'No reply_file.'),
        },
    }

for vid, v in verdicts.items():
    v['checked_at'] = NOW
    v['judge_model'] = JUDGE
    with open(os.path.join(OUT, vid + '.json'), 'w') as f:
        json.dump(v, f, indent=1)
        f.write('\n')
    print(vid, v['decision'], v['body_sha256'][:12], v.get('reply_sha256', '')[:12], v['title'])
