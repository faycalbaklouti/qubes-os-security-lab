# EXP-U17-rev2-01-qubes-mgmt-salt: posted

Judge: JQ-EXP-U17-REV2, the independent maintainer-view, clarity and priority judge, running on anthropic/claude-opus-5-5 (reasoning max) with no refusal or fallback. I wrote none of the lane's code, proof or planned texts. Record written 2026-12-14T03:57Z.

PR: https://github.com/QubesOS/qubes-mgmt-salt/pull/50 (opened 2026-12-14T03:54:57Z, ready for review, not a draft)
Title: Always create a new management DispVM [sec:mid]
Head: faycalbaklouti:fix/unique-disp-mgmt-qube, base main
Signed SHA: 81774bc788505c8347a6a9b626f45010e80535fe (GPG C639016166787AC6; tree 4a8501ba774412dc372c539a1bbd3709ca349863, the tree of the tested lane commit 27bb7960 and of the queued 9fc7795c; parent upstream main f3619c8a669cc76961f551fae64ed618b0d6e4bb, still main at 03:4x UTC)
Author and committer: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>
Checks at record time: GitHub signature verification valid; policy/qubesos/code-signing success ("Signed with C639016166787AC6 downloaded from https://github.com/faycalbaklouti.gpg"); policy/qubesos/maintainer-tag pending (normal); continuous-integration/pullrequest pending (GitLab pipeline not finished).
Companion issue: https://github.com/QubesOS/qubes-issues/issues/11412, "qubesctl uses an existing disp-mgmt-<target> qube as its management DispVM [sec:mid]", opened 2026-12-14T03:54:27Z with GraphQL createIssue (repositoryId R_kgDOAeTFYg, issueTemplate "Bug report (Markdown template)", issueTypeId Bug). GitHub applied P: default and type Bug. It has the six official headings and "Written with AI assistance." last. I edited it once in place at 2026-12-14T03:55:09Z to link PR #50, before any comment; PR #50 shows in its timeline as a cross-reference.
Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cb6b764d49b4a3563a71780db4242607d4289d9c/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md

## Gates

1. Issue status. This is a verified security fix, so the "existing user reports first" steer doesn't gate it. The related user report QubesOS/qubes-issues#10243 (zaz, 2025-09-19) is open and unassigned, labels ux, C: Salt, P: default, needs diagnosis, affects-4.2, eol-4.2-candidate. Its only comment is the EOL bot's and its timeline holds only labels: no PR, nobody else working on it. ISSUE-FIX-CLAIMS.txt line 26 has only EXP-U17-REV2's claim. No qubes-issues ticket covered the reuse itself: the disp-mgmt hits are #10171 and #3316 (template problems), #10243, and our #11358 (the restore DisposableVM's backup-restore-mgmt tag; I read its body to confirm it's a different problem). The PR says "Related to" #10243, not "Fixes", because the issue's second error (Request refused, retcode 126) is unchanged. So the PR fixes the new tracking issue #11412.
2. Maintainer view: passed (review below). QubesOS/qubes-mgmt-salt had 0 open PRs and none of ours ever; no pacing or review request applies there. Merged #48 and #49 (hippalectryon-0) touch the same function and are in the base.
3. End to end: passed (proof check below). Body judged and edited (changes below).
4. Matrix inbox: passed (below).

## Code review of the revised diff

This is the review the EXP-U17-rev hold (item 5) asked for. I read upstream main's qubessalt/__init__.py in full (salt_call, run_one, exit_on_signal, qrexec_policy) and the patched salt_call. git diff b3e0430f..9fc7795c shows the revision only drops the retry loop, builds the name once, adds one comment, and names qubesadmin.exc.QubesVMNotFoundError instead of KeyError around the removal.
- Name: "disp-mgmt-" (10 chars) plus the first 12 characters of the target, trailing "-" stripped, plus "-" and secrets.token_hex(4): at most 31 characters, and it can't end in "-dm". A clash fails inside add_new_vm with qubesd's "already exists", before try:, so nothing is used or removed.
- The property writes are now inside try:. A failure there or before start makes kill() raise QubesVMNotStartedError, and the new branch removes the DispVM through admin.vm.Remove. In the lab prestart run, main leaves disp-mgmt-e2e-u17r2-plain and the fix leaves nothing.
- kill() now also ignores QubesVMNotFoundError. qubesd on main deletes an auto_cleanup DispVM whose start failed, so without this "No such domain" replaced the real start error (#10243). I checked the commit message's citation of core-admin 4a97c1bf because its title is "Skip cleanup of named disposables": its qubes/vm/dispvm.py hunk replaces the failed-start cleanup() with kill() plus _delete_domain() for auto_cleanup disposables, so the citation is right. release4.3 got it as 3b2dcc1b on 12 Dec; it's not in 4.3.53.
- Not changed, and not blocking for main: Fable's gap 2 (catch QubesVMError around the removal so a cleanup error never replaces the propagating one). Fable's case (run interrupted in the first seconds of the start, admin.vm.Remove waits on startup_lock, then QubesVMNotHaltedError) needs release4.3 qubesd. On core-admin main, kill() calls cancel_start() and returns (qubes/vm/qubesvm.py 2109-2126, read today), so the case can't arise against this PR's target. Fable rated it "worth doing", not "must change". It matters for a 4.3 backport (follow-ups).
- Not changed (nit): "if not dispvm.is_running():" is now always true and costs one qubesd call, as before. Leaving it keeps the diff minimal.
- Remaining signal window between add_new_vm and try: (Fable's gap 3): a leftover is never reused because of the random name, and the old code had a wider window. Acceptable.
- Nothing else depends on the old name. GitHub code search for disp-mgmt in org:QubesOS finds qubes-doc salt.rst (Debugging step 3, "Open terminal in disp-mgmt-qube_NAME", now named in the PR body), its translations, a core-admin-client mock_app.py test fixture, qubes-ansible-collections (Fable's follow-up), and the changelog. core-admin's integration salt tests don't use the name.
- CI: .gitlab-ci.yml only includes the shared r4.2 and r4.3 build jobs; there's no repo pylint gate. The lane's pylint 4.2.0 log shows the same messages as main plus one consider-using-f-string on the new line, like the line above it.

## Proof check

- Commit 9fc7795c: tree 4a8501ba, parent f3619c8a, author faycalbaklouti; fix.bundle verifies; fix.patch equals git diff main..fix. qubessalt/__init__.py sha256 at the fix tree is 831820287e8bbd09af3a6c0ba5e03ebe669cdbf3b14ce309e4519429b39aa5e7, the same as inside the tested u17r2fix RPM (logs/build-info.txt). Main and the revert are 85a1799098412984daf0441c59a73a9b94c52fb830119ba10306dabac591a451.
- All 33 published logs read. dom0 boot_id 74b58fe0-3bf1-45a2-bc6f-80bb65ccc583 in every arm log; qubes-core-dom0 4.3.53-1, core-admin-client 4.3.36-1, qrexec-dom0 4.3.15-1, salt 3007.15-2.
- 805 of the 817 folded trace lines are verbatim in the logs. The other 12 differ only in the path /root/completion-20261212/EXP-U17-REV2/, shortened to /root/test/ (an internal ID scrubbed; same output). The two visible code blocks are verbatim. The body's folds equal the published traces.md.
- Each visible claim matches a log result line. Stock, main rerun and revert: TEST_RESULT=FAIL with the root marker. Fix: True and no marker. parallel-main: "already exists"; parallel-fix: both True with separate DispVMs. Start failure on 4.3.53 qubesd and with the one-line newer-qubesd change. Request refused unchanged. Also prestart, the two templates, and policy-after.
- The tracker permalink (commit cb6b764) resolves, and its README is byte-identical to the lane's copy.

## Matrix inbox (gate 4)

I read /tmp/opencode/completion-20261212/matrix/matrix-inbox.jsonl during the gate checks (about 03:46-03:48Z) and again at 03:53:38Z, right before the first public action (the fork). Both reads: 15 rows, newest 2026-12-14T03:36:39Z. 4 rows are from invisiblethingslab.com accounts, all @ben on 2026-12-12 (15:29:58Z and 17:58:58Z, each logged twice); none is after 2026-12-13 00:25 UTC. So there was no stop, pause or slow-down request.

## Review provenance (no claim beyond this)

- Security claim confirmed by google/gemini-4-neon (EXP-U17-ver, EXP-U17-sec2); [sec:mid] judged by anthropic/claude-opus-5-5 (JQ-EXP-U17-rev held record).
- anthropic/claude-fable-5-2 code-reviewed the previous revision b3e0430f (EXP-U17-fablecr), code only. Fable said it didn't judge the security rating, and no Fable security verdict is claimed anywhere.
- I reviewed the revised diff 9fc7795c and the final texts on anthropic/claude-opus-5-5, which the EXP-U17-rev hold's item 5 allowed for a diff limited to its points.
- The public texts name no models and no lane IDs.

## Priority call

[sec:mid] (P: default; Bug report template, not Minor), confirmed independently. The stock trace shows code from a qube restored with qvm-backup-restore --paranoid-mode running as root in a different, pre-existing qube once qubesctl targets that qube, and that qube's pillar going to it. Paranoid mode exists to restore untrusted backups without trusting them, so this crosses an isolation boundary under the Qubes threat model. Not high: it needs a malicious backup restored in paranoid mode and then a qubesctl run that includes the named target (a plain "qubesctl --all" counts). Not low: once both happen, the backup's author gets root in a qube of their choosing.

## Changes against the planned texts

- PR body: I kept the lane's text and made these clarity edits:
  - Split the 45-word last sentence of the lead.
  - Put "Fixes QubesOS/qubes-issues#11412" right under the two lead paragraphs.
  - Reworded the shared-prefix sentence.
  - Changed "an AppVM and a Fedora and a Debian template" to "an AppVM, a Fedora template and a Debian template".
  - Split the long 4.3.2-qubesd sentence in the #10243 section, and added "on release4.3 since 3b2dcc1b" to the 4a97c1bf mention.
  - Made the first "What else changes" bullet name the Salt docs' Debugging step 3 and say how to find the new name.
  - Left the folds, table, visible traces, untested scope and proof link unchanged.
  - Result: 51,490 characters, 64 lines above the first fold.
- Commit message: added "Fixes QubesOS/qubes-issues#11412" above the existing bare "QubesOS/qubes-issues#10243" line, and nothing else. Tree unchanged.
- Companion issue #11412 is new. The PR carries the explanation, and the issue stays short with the users' check command (rule 7d). Reason: the fix needs a 4.3 backport, and Qubes tracks backports and package announcements through qubes-issues.
- Title kept: "Always create a new management DispVM [sec:mid]", which matches the repo's plain-sentence PR titles (#48, #49).

## Release4.3 decision

No release4.3 PR. The commit doesn't cherry-pick (d8a2787 moved the policy setup into try: on main only), and the lane tested only main-based builds. A backport also needs two decisions the maintainer should make: per-run dom0 log files stay with 4.3's qubesd (six sets after six runs, logs/leftovers.log), and the QubesVMError catch for an interrupted start. The PR says 4.3 is affected and that a backport needs adjusted context. Offer the backport in a comment once main has the fix.

## Public actions (all logged with log_action.sh, ACTIONS.md lines 474-480)

- 03:53 UTC forked QubesOS/qubes-mgmt-salt to faycalbaklouti/qubes-mgmt-salt (default branch only).
- 03:54 UTC opened QubesOS/qubes-issues#11412.
- 03:54 UTC pushed signed 81774bc78850 to faycalbaklouti/qubes-mgmt-salt, branch fix/unique-disp-mgmt-qube.
- 03:54 UTC opened QubesOS/qubes-mgmt-salt#50.
- 03:55 UTC edited #11412 in place to link #50.

Nothing went to Matrix, mail or any other thread. The exact posted texts are in /srv/qubes-lab/runs/completion-20261212/JQ-EXP-U17-REV2/posted/.

## Follow-ups for the orchestrator (not done here)

- Announce #50 and #11412 in the status room if wanted; I don't post on Matrix.
- Check the GitLab pipeline result for #50 (continuous-integration/pullrequest was pending at record time).
- After main merges: offer the release4.3 backport in one comment on #50 (see above).
- #10243 "Affects 4.3": the exact "No such domain" error shows on 4.3 only once release4.3's 3b2dcc1b ships in a qubes-core-dom0 release.
- qubes-ansible's proxy strategy uses the same disp-mgmt-<name> lookup-then-reuse pattern (Fable's note, not analysed); it needs its own lane.
- Superseded: the held records EXP-U17-rev-01-qubes-mgmt-salt and EXP-U17-ver-01-qubes-mgmt-salt cover the same finding, and this item resolves them.
