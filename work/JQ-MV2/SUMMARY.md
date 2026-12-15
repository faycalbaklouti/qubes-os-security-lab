# JQ-MV2: judge for lane MV2's smaller revisions of four Mirage PRs (2026-12-13T15:27Z)

Independent maintainer-view, clarity and priority judge for judge-queue items MV2-mirage-firewall-242, MV2-mirage-dnshole-13, MV2-mirage-qubes-84 and MV2-mirage-ssh-agent-20, claimed at 15:09Z (aws boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725). I wrote none of these revisions or texts.

| Item | Decision | URL or reason |
|---|---|---|
| MV2-mirage-qubes-84 | done | Opened https://github.com/mirage/mirage-qubes/issues/85 [feat:low]; https://github.com/mirage/mirage-qubes/pull/84 force-pushed (signed head 2660400d, 4 commits, all GitHub-verified), title and body edited, reply https://github.com/mirage/mirage-qubes/pull/84#issuecomment-7674964247 |
| MV2-mirage-ssh-agent-20 | done | https://github.com/reynir/qubes-mirage-ssh-agent/pull/20 force-pushed (signed head af8e68bf, GitHub-verified), body edited (title kept), reply https://github.com/reynir/qubes-mirage-ssh-agent/pull/20#issuecomment-7674977406 |
| MV2-mirage-firewall-242 (with the #239 comment) | held | palainp opened mirage/qubes-mirage-firewall#243 (supersedes #242 with the same ANDed DNS check) and #244 (fixes #239, picks option (c) of our drafted question) on 13 Dec, and asked us to test both. Nothing posted. |
| MV2-mirage-dnshole-13 | held | palainp opened palainp/qubes-mirage-dnshole#14 (supersedes #13, keeps our anti-spoofing commit) on 13 Dec and asked us to test it; he never answered the TCP question in #13. Nothing posted. |

## Follow-ups for the orchestrator, most important first
1. palainp asked us directly, three times today, to test his own fixes: mirage/qubes-mirage-firewall#243 against #238, #244 against #239 (plus his question on the last point of #239: a client may not get a DNS reply while another does, so a request could leak to another client with very low probability, right?), and palainp/qubes-mirage-dnshole#14 against #12. These are maintainer requests and come before new PRs (ben's steer). MV2's probes can be reused: `/srv/qubes-lab/runs/completion-20261212/MV2/e2e/fw/` and `/srv/qubes-lab/runs/completion-20261212/MV2/e2e/dh/`, plus the earlier #239 OpenBSD-flip setup. One short result comment per PR, through the judge queue.
2. After those tests (or his merges), close our #242 and #13 with one line pointing to #243 and #14.
3. mirage-qubes: #84 closes #83 when merged; #85 holds the remaining design questions.
4. ssh-agent: #20 conflicts textually with palainp's open #18 (git merge-tree); the body offers a rebase if #18 lands first.
5. Rule 7e: after any maintainer reply on #84, #85 or #20, wait at least a day before pushing again.
6. Our firewall #241 was merged on 13 Dec 14:43Z (not one of these items).

## Maintainer steer checked
- /tmp/opencode/completion-20261212/matrix/matrix-inbox.jsonl (read 15:12Z and 15:27Z): no message newer than the user's 14:24Z note; the only ITL messages are ben's two from 12 Dec (an openQA link request and a qubes-devel link); nothing about Mirage and nothing asking to stop or slow down.
- forum-inbox.jsonl: no palainp, TEAM or MAINTAINER post after 44428/101; newest is #111 (community, information only).

## Verification (API re-fetch after posting)
- mirage/mirage-qubes#84: open, head 2660400de061a60fc5b48a66445b8c0799fc86f6, commits 4e02c042 verified=true, 469cea03 verified=true, 7b5290ac verified=true, 2660400d verified=true; title "Fix read_line, clipboard decoding, 64-byte QubesDB paths and negative body sizes [bug:low]"; last body line "Written with AI assistance."; our reply present 1 time; body links #85 and closes #83.
- reynir/qubes-mirage-ssh-agent#20: open, head af8e68bf2369cf660a5c8c6a0e32dc7abe6a0d97 verified=true; title "Accept Qubes 4.1+ service format and bound SSH-agent frames [bug:mid]"; last body line "Written with AI assistance."; our reply present 1 time.
- mirage/mirage-qubes#85: open, title ends [feat:low], last line "Written with AI assistance."
- Signed commits keep MV2's tested trees, messages and author dates (checked per commit before pushing); pushes used --force-with-lease on the old heads.

## Files
- Records: JUDGE-QUEUE/done/MV2-mirage-qubes-84.md, done/MV2-mirage-ssh-agent-20.md, held/MV2-mirage-firewall-242.md, held/MV2-mirage-dnshole-13.md.
- posted/: the exact title, bodies, issue and replies that went out.
- Public actions logged with log_action.sh (issue, two pushes, two body edits, two replies). Nothing posted on Matrix; no subagents.

## Cleanup
- Temporary clone dir /tmp/opencode/JQ-MV2 on the workstation (mirage-qubes and ssh-agent shallow clones, inputs, records) deleted at 15:29Z after the records were copied; checked gone.
