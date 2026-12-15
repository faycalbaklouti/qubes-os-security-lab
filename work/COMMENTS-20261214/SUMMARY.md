# COMMENTS-20261214: comments by others on GitHub threads we contributed to

Lane COMMENTS-20261214, 14 Dec 2026 (live reads 04:03-04:29Z, duplicate check included). Input: the 50 threads in /home/user/sec/ledger/comment-sweep-20261214.json. I re-read the 42 threads that aren't graphics-project threads live in full: body, every comment, every review and inline thread, the timeline and CI (raw/<owner>__<repo>__<n>.json, raw/fetch-log.txt). Per-thread rows: TRIAGE.md.

Result: 7 threads need one public action each, 31 need nothing, and 12 are skipped (4 are handled by other lanes, 8 belong to the graphics project). Nothing was posted. All 7 actions are queued for the judge in /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/, with planned texts in planned/.

## The 7 actions

| Thread | What was asked | Planned action | Queue item (items/...) |
|---|---|---|---|
| qubes-issues#11352 | Reporter emanruse: our original report framed it wrongly; "What is the actual threat model here?" was never answered | One reply that concedes the framing, says there's no attacker (it needs root in the firewall qube), and leaves docs vs behaviour to the maintainers (planned/11352-reply.md) | CT-20261214-QubesOS-qubes-issues-11352.json |
| qubes-issues#10558 | marmarek: "Maybe a note that missing template could not be replaced with the default since it's not set either?"; ben: fail early | One reply: agree, and a PR to qubes-core-admin-client (planned/10558-reply.md); the offer variant applies if the PR lane isn't started (planned/10558-reply-offer.md) | CT-20261214-QubesOS-qubes-issues-10558.json |
| qubes-issues#11050 | marmarek: the report is about trouble unlocking, not about being unable to turn locking off | Test lane T11050-UNLOCK, then one reply with the result; the fallback acknowledgement is posted from 16 Dec if no test happens | CT-20261214-QubesOS-qubes-issues-11050.json (followup-brief, not_before 2026-12-16) |
| qubes-issues#11365 | unman: "manually set IP", not "static IP" (we agreed on 11 Dec but never changed it) | Title-only edit, no comment (planned/11365-title-edit.md) | CT-20261214-QubesOS-qubes-issues-11365.json |
| Kicksecure/privleap#11 | ArrayBolt3: the reset is fixed in 64790b14 on his branch; he'll fix the duplicate keys himself | Close our PR #12 with a one-line note; issue #11 stays open (planned/privleap-12-close-comment.md) | CT-20261214-Kicksecure-privleap-11.json |
| qubes-core-admin#921 | ben-grande: "I don't follow everything after the first comma" (our inline point 2) | One inline reply explaining the event order (planned/921-inline-reply.md) | CT-20261214-QubesOS-qubes-core-admin-921.json |
| qubes-gui-agent-windows#16 | Nobody asked; approved by omeg, but CI is red | One note: the CI failure is the Windows builder's vchan timeout before this component was built, so a retry should clear it (planned/gui-agent-windows-16-ci-comment.md) | CT-20261214-QubesOS-qubes-gui-agent-windows-16.json |

## Duplicate check (user rule of 14 Dec: no duplicate submissions)

Before keeping each item, I searched GitHub (including closed and merged items), the target's timeline and linked PRs, ACTIONS.md, the tracker and the judge queue, and re-read every target live at 04:29Z (raw/evidence-duplicate-check.json). No existing submission matches any of the 7. The context found is recorded in each item's notes, and each item tells the judge to repeat the check right before posting.

| Item | Existing submission? | Context found |
|---|---|---|
| #11352 reply | none | No doc PR changes the "fail closed" wording; core-agent-linux#714 (ours) is unrelated |
| #10558 reply + PR brief | none (no PR by anyone) | On #11402 (12 Dec) we said we'd wait for maintainers' view before a PR, and ben invited PRs there. Their view came on 13 Dec, so the reply that promises the PR is now the default |
| #11050 test brief | none | Our open xfce4#39 (Ctrl+Alt+L) and gui-daemon#201 (popups over the lock screen) are related but different; the brief now says so |
| #11365 title | not a submission | Title unchanged, nobody renamed it |
| privleap#12 close | none | ArrayBolt3 has no PR carrying 64790b14, so the note points at the commit |
| #921 inline reply | none | No reply in that thread since ben's of 11 Dec |
| #16 CI note | none | Nobody retried CI or commented on it |

## Why, with the evidence

#11352: the capture pasted into the issue is our tracker trace traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt, added on 30 Nov in 92ceaaa (raw/evidence-11352-provenance.txt). So "our original write-up framed it as a leak" is accurate. The reply stays consistent with held/L1b-i5-firewall-stop-11352 (the PR kit waits for a maintainer to pick a direction) and items/EXP-U27-network-requires-firewall-pr (not before 15 Dec).

#10558: both maintainers described the wanted behaviour on a user-reported issue (rule 7g), and ben had already invited PRs for it on #11402. The PR must respect pacing: we have 9 open PRs in qubes-core-admin-client with no maintainer activity, and IF5-9323 already waits until 17 Dec 00:40Z (raw/evidence-core-admin-client-open-prs.txt). Brief: planned/10558-pr-brief.md.

#11050: lane IF9 holds the claim. xflock4 in xfce4-session 4.18.4 falls through from `xfce4-screensaver-command --lock` to `xdg-screensaver lock` and other lockers (raw/evidence-xflock4-4.18.4.txt). That gives a testable explanation for the second lock screen; it's a hypothesis, not a finding. Brief: planned/11050-test-brief.md.

privleap: 64790b14 adds the same `current_stream_stdin = None` line as #12 (raw/evidence-privleap-64790b14-vs-pr12.txt).

#921: ben replied to all three of our inline points (raw/evidence-921-replies.txt). qubesadmin maps `domain-shutdown-failed` to `Running` at core-admin-client main 9bd168a0, app.py lines 873-874 (raw/evidence-qubesadmin-app-py.txt).

gui-agent-windows#16: job 18852052357 failed with "vchan connection timeout" / "Failed to copy-in" while building the dependency core-agent-windows. #15's same job passed 40 minutes later (raw/evidence-gui-agent-windows-16-ci.txt).

## Follow-ups for the orchestrator (not queued as public actions)

Two lanes to start from the briefs: T11050-UNLOCK (planned/11050-test-brief.md) and F10558-PR (planned/10558-pr-brief.md). The judge items for #11050 and #10558 depend on whether they run.

QubesOS/qubes-core-admin-client#545 (ours) has had a red GitLab pipeline since 12 Dec 17:35Z (pipeline 3190134725). This lane didn't diagnose it; a review-response lane should (raw/evidence-core-admin-client-open-prs.txt).

QubesOS/qubes-gui-agent-windows#16's body says it was never tested in a live Windows qube. A proof lane like JQ20-L7b (which did #20 and #15) could add a live test and a Tested paragraph.

The tracker's advisory for #11352 (advisories/02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md) already sits outside the threat model, but it still reads as a leak. It should say what the reply says: the docs promise fail-closed, the service fails open, and code or docs is the maintainers' call.

The user posted on Matrix at 04:17Z: "Always clarify under what grounds you're labeling things as a security issue" (raw/evidence-matrix-inbox-itl.txt shows the inbox). None of the 7 planned texts labels anything as security. Our [sec:*] titles among these threads are qubes-issues#11406 (the body states the attacker: an untrusted qube that had the device attached), Rudd-O/qubes-shared-folders#29 (merged; the body states the escape), and qubes-anaconda-addon#30 (worth a check by a clarity lane).

## No action (31 threads)

Merged or approved with no open question: mirage-firewall#241, Rudd-O shared-folders#29 and qubes-pass#16, core-admin#1005, #1008 and #1009, linux-utils#155, qubes-fwupd#12, fwupd#11575, qubesdb#86, kernel#1422 and #1426, vchan-xen#48 (our old review is withdrawn and minimized: raw/evidence-minimized-reviews.txt), anaconda-addon#30 (ryrona2's "Okay."), and the approved Windows PRs core-agent-windows#20 and gui-agent-windows#15.

Closed by maintainers with a reason we accept (rule 7a): vmm-xen#227 and #229, pvdrivers#9, qubes-issues#11361, #11367 and #11323, kernel#1427, desktop-linux-manager#364.

Not addressed to us, or already answered: qubes-issues#11406 (marmarek accepted the hardening; we're assigned, and anaconda#43 is open), #11391 (ryrona2 and marmarek talking between themselves), #11320 (HW42 agreed with our 3 Dec test), #11400 (marmarek confirms he hit the bug), core-admin#1019 (CI passed after ben's retry; codecov/project is noise), v4l2loopback#685 (bot only), and dnshole#12 (answered on #14 with traces). Linked PR states: raw/evidence-linked-prs.json.

## Skipped (12 threads)

Other lanes, per the task: qubes-issues#8867 (REPLY-8867), core-admin-linux#254 (JQ-R1-254), core-admin-linux#255 (REV-255-UKI), securedrop-workstation#2070 (SDW-2070). Graphics project (another session): boykopovar/AnyPS5#28132 and dfmbrollins/victory-linux-nvidia #3, #4, #7, #8, #9, #10 and #11.

## Checks

Maintainer steer: the Matrix inbox has no message from an invisiblethingslab.com account after 12 Dec 17:58Z, so nothing asks us to stop or slow down (raw/evidence-matrix-inbox-itl.txt). No duplicates: ACTIONS.md shows no reply from another session on any of the 7 threads since the comments we answer (raw/evidence-actions-md.txt), and the existing queue items touching these threads (IF9 #11050 done, L1b #11352 held, EXP-U27 #11352 waiting, R2 anaconda-addon#30 done) were read before deciding.

Proof publication: nothing was published to the tracker. None of the planned posts needs new public evidence. Each links material that is already public: the tracker trace at 41e5962, the GitLab job log, a GitHub commit, or a pinned source line.

Models and resources: all triage and prose by Claude Opus 5.5 in this lane; no refusals, no subagents, no labs or remote resources created. Local scratch: one pattern file in /tmp, removed. Writes: this lane dir and the 7 queue items only.
