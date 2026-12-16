import hashlib
import json
import os

L = '/srv/qubes-lab/runs/completion-20261212/REV-193-MARMAREK-A2'
C = '/srv/qubes-lab/runs/completion-20261212/COUNCIL'
Q = '/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items'


def sha(p):
    return hashlib.sha256(open(p, 'rb').read()).hexdigest()


proof_dir = L + '/proof-for-publish/QubesOS__qubes-gui-daemon__193'
rev_files = [L + '/body.md', L + '/title.txt', L + '/commit-msg.txt', L + '/qubes-gui-daemon-193-rev.bundle',
             L + '/0001-xside-do-not-change-override-redirect-of-a-managed-window.patch', proof_dir + '/README.md']
expect = {'body.md': '05bfc48141ccad5a612cf4827bf4f64ec59cbbea2898727230a6684ee92e783e',
          'title.txt': '005a82d318655ecbeb4c200b9b121fb603fadd51bfa429d635c013c5fd4e0d52',
          'commit-msg.txt': 'a4fd8e0cc1f2573c15663f87bef771eab345057dc657d9cd9adda229774d5457',
          'qubes-gui-daemon-193-rev.bundle': '085591cb5cca00618def3e579438c060ffe2edf241885ed418b873a1cdb47cd6',
          '0001-xside-do-not-change-override-redirect-of-a-managed-window.patch':
              '270fd0ea16a0ff0f0c3a9c605f810f4ed6069104f3e74c04c843af980bc7ae31',
          'README.md': '13981706a981f7725f820700aca8f667b3f2300e361eac649ccc022769bf8e45',
          'reply.md': '63f6a6b3cccc9975a8454bddb2d67f34b089fbfc695cadb09332d7e64f8f7497'}
for p in rev_files + [L + '/reply.md']:
    got = sha(p)
    assert got == expect[os.path.basename(p)], (p, got)
title = open(L + '/title.txt').read().strip()
assert title == 'xside: do not change override-redirect of a managed window [sec:high]', title
for name in ('REV-193-MARMAREK-A2-revision.json', 'REV-193-MARMAREK-A2-reply.json'):
    assert not os.path.exists(os.path.join(Q, name)), name

rev_notes = " ".join([
    "Revision answering marmarek's inline review comment 4928925920 (\"Wouldn't it be enough to refuse flipping"
    " override-redirect if vm_window->map_request_pending || vm_window->local_frame_winid?\"): the branch now holds"
    " one commit that does that in validate_override_redirect(), without querying the X server.",
    "Commit 73b5b928 on main 4d8c2519, tree 1310f3d9, author and committer faycalbaklouti"
    " <133955468+faycalbaklouti@users.noreply.github.com>, unsigned in the bundle (sign it without changing the"
    " tree), no trailers; it replaces head 63761e0a (force-push with lease on 63761e0a).",
    "Tag unchanged: sec:high, as on QubesOS/qubes-issues#11351 (maintainer labels security and P: major).",
    "Order: (1) publish the proof folder as proofs/QubesOS__qubes-gui-daemon__193-r2/ and check that the README link"
    " (blob/main) and the two screenshot links (raw/main) in body.md resolve and that both PNGs render. The links use"
    " main, not a commit permalink, because the tracker commit exists only after publishing and the orchestrator asked"
    " for a body without placeholders; the folder name is new, so its content doesn't change after publishing.",
    "(2) push the signed commit and set the body and the new title (the commit subject plus the tag) with"
    " resubmit_apply.py.",
    "(3) post REV-193-MARMAREK-A2-reply in marmarek's review thread. This item has no reply_file on purpose:"
    " resubmit_apply.py posts reply_file as a top-level PR comment (POST /issues/193/comments), and the answer belongs"
    " in his inline thread (qubes-description-quality D5.1; ben on qubes-desktop-linux-manager#338); post_apply.py"
    " kind reply with in_reply_to posts it there, as REV-2071-DEEPLOW-reply did.",
    "Text: body.md was written again by /srv/lanes/prose_writer.py (writer card, FACTS.md, the patch, three merged"
    " bodies by marmarek: #177, #173, #168); the four placement fixes before the round and the changes after the cuts"
    " are listed in COUNCIL/REV-193-MARMAREK-A2/round-4/RESPONSES.md.",
    "Checks on these files: style-check pr-body 0 FAIL, 1 WARN (S6 on the one required disclosure sentence);"
    " commit-msg 0 FAIL, 0 WARN; shape 0 FAIL, 1 WARN (size: 32 changed non-test lines, 21 code and 11 comment, for"
    " the condition, one helper for both XMapWindow() sites, the serial-checked clear on MapNotify and two struct"
    " fields); proof README as issue 0 FAIL, 1 WARN (S6 on the one-line per-step model list).",
    "Build: make all BACKEND_VMM=xen with -Werror 0 warnings and black clean on main and on 73b5b928, re-run"
    " 2026-12-16T01:53Z. There is no separate test commit because the repository has no test harness for the C"
    " daemon (guide: build with -Werror plus a live dom0 run); the live runs are in the proof folder.",
    "Untested: KDE and window managers other than xfwm4 and i3, an interface qube other than dom0. The commit"
    " cherry-picks cleanly onto release4.3 0542143e.",
    "Models: texts, notes and commit message by Claude Opus 5.5; the patch code is the earlier lane's Claude Opus 5.5"
    " revision of a first version by Gemini 4 Carbon; finding by Gemini 4 Carbon; reviews by GPT 6.3 Astra, Gemini 4"
    " Neon and Gemini 4 Carbon; per-step list on the proof page.",
])

reply_notes = " ".join([
    "Reply inside marmarek's inline review thread on gui-daemon/xside.c (review comment 4928925920 of review"
    " 6350417622). Post it once with post_apply.py (kind reply, in_reply_to 4928925920, POST"
    " /pulls/193/comments/4928925920/replies), only after REV-193-MARMAREK-A2-revision is done (its done/ note exists"
    " and the PR head has tree 1310f3d9), because the reply describes the pushed change.",
    "It says his condition is now in validate_override_redirect() without the X server queries, that the request"
    " serial stays, and names the one new case (a window restored from the taskbar after the qube unmapped it while"
    " minimized) that gives a managed window once; the PR body asks him to check that case.",
    "No comment of ours is on #193 yet (PR page read 2026-12-16T02:05Z: one review, one inline thread, no issue"
    " comments). style-check --kind reply: 0 FAIL, 0 WARN.",
    "Text by Claude Opus 5.5: the council's cut text with 'Yes.' deleted (the reader skimmed it) and 'As with the"
    " reviewed version' restored (the cut 'As before' could be read as 'as on main'), both in"
    " COUNCIL/REV-193-MARMAREK-A2-reply-v2/round-1/RESPONSES.md.",
])

rev = {
    "id": "REV-193-MARMAREK-A2-revision",
    "lane": "REV-193-MARMAREK-A2",
    "kind": "pr-revision",
    "target": "QubesOS/qubes-gui-daemon#193",
    "target_url": "https://github.com/QubesOS/qubes-gui-daemon/pull/193",
    "answers": "https://github.com/QubesOS/qubes-gui-daemon/pull/193#discussion_r4928925920",
    "fork": "faycalbaklouti/qubes-gui-daemon",
    "branch": "fix/keep-managed-windows-non-or",
    "base": "main",
    "base_commit": "4d8c2519ec7037d4cf7199404505418d343e401d",
    "old_head": "63761e0a605abae5f6953e249faac4764a43d88d",
    "head_commit": "73b5b928b700776131e9c923fc4279ab9c60d210",
    "tree_hash": "1310f3d931f58919048412c6a993e728455a8cf7",
    "old_title": "gui-daemon: keep WM-managed windows non-override-redirect [sec:high]",
    "title": title,
    "title_file": L + "/title.txt",
    "body_file": L + "/body.md",
    "planned": rev_files,
    "planned_sha256": {os.path.basename(p): sha(p) for p in rev_files},
    "proof": proof_dir + "/ (publish it as proofs/QubesOS__qubes-gui-daemon__193-r2/ in the tracker, PNGs through"
             " Git LFS, before the push: body.md links that path on main, so there is no placeholder to fill)",
    "proof_publish_as": "proofs/QubesOS__qubes-gui-daemon__193-r2",
    "kind_priority": "sec:high",
    "target_state_seen": "open",
    "last_other_activity_seen": "2026-12-15T11:53:17Z",
    "read_at": "2026-12-16T02:05:00Z",
    "not_before": "",
    "paired_with": "REV-193-MARMAREK-A2-reply",
    "council_record": [
        C + "/REV-193-MARMAREK (code: plan round 1, patch rounds 2-3, shape round 4: ship from GPT 6.3 Astra,"
            " Gemini 4 Neon and Gemini 4 Carbon on tree 1310f3d9)",
        C + "/REV-193-MARMAREK-A2 (text: plan round 1, prose rounds 2-3, round 4 granted by the orchestrator,"
            " cut-only with a reader test: RESULT clean)",
    ],
    "council_last_round": C + "/REV-193-MARMAREK-A2/round-4",
    "plan": L + "/PLAN.md",
    "written_by": "anthropic/claude-opus-5-5 (body: prose_writer.py writer session on claude-opus-5-5, then the"
                  " council's cuts; commit message and notes: this lane)",
    "notes": rev_notes,
}

reply = {
    "id": "REV-193-MARMAREK-A2-reply",
    "lane": "REV-193-MARMAREK-A2",
    "kind": "reply",
    "target": "QubesOS/qubes-gui-daemon#193",
    "in_reply_to": 4928925920,
    "answers": "https://github.com/QubesOS/qubes-gui-daemon/pull/193#discussion_r4928925920",
    "body_file": L + "/reply.md",
    "planned": [L + "/reply.md"],
    "planned_sha256": {"reply.md": sha(L + "/reply.md")},
    "proof": "published with REV-193-MARMAREK-A2-revision as proofs/QubesOS__qubes-gui-daemon__193-r2/ (the reply"
             " links nothing)",
    "not_before": "",
    "depends_on": "REV-193-MARMAREK-A2-revision",
    "target_state_seen": "open",
    "last_other_activity_seen": "2026-12-15T11:53:17Z",
    "read_at": "2026-12-16T02:05:00Z",
    "council_record": [
        C + "/REV-193-MARMAREK-A2-reply (rounds 1-4 under the earlier standard, round 4 clean)",
        C + "/REV-193-MARMAREK-A2-reply-v2 (round 1, cut-only with a reader test: RESULT clean; run as a new item"
            " because council.py keeps one folder per item and round, and a fifth round of the first item would need"
            " its own grant)",
    ],
    "council_last_round": C + "/REV-193-MARMAREK-A2-reply-v2/round-1",
    "plan": L + "/PLAN.md",
    "written_by": "anthropic/claude-opus-5-5",
    "notes": reply_notes,
}

for obj in (rev, reply):
    path = os.path.join(Q, obj['id'] + '.json')
    with open(path, 'x') as fh:
        json.dump(obj, fh, indent=1, ensure_ascii=False)
        fh.write('\n')
    back = json.load(open(path))
    assert back == obj
    bundles = [p for p in back['planned'] if p.endswith('.bundle')]
    print(path, 'ok, bundles', len(bundles), 'planned', len(back['planned']), 'sha256', sha(path))
