# RESUBMIT-V3-gui-daemon-2: lane notes

Lane host aws2 (qubes-lab-aws2, 16 vCPU). Writer: Claude Opus 5.5 (family.note: "Fable unavailable at start ... writer=anthropic/claude-opus-5-5"; lane.conf `anthropic/claude-opus-5-5 high`). Transcript: /srv/lanes/RESUBMIT-V3-gui-daemon-2/out.jsonl on aws2.

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T06:36Z
guide read: qubes-gui-daemon (qubes-code-quality/references/repos/qubes-gui-daemon.md) 2026-12-16T06:38Z
rules read: JUDGE-QUEUE/README.md, the sibling lane's queued item RESUBMIT-V3-gui-daemon-PR-190-revision (format reference) 2026-12-16T06:40Z

## State read

- GitHub snapshot taken 2026-12-16T06:16:18Z; clone of https://github.com/QubesOS/qubes-gui-daemon fetched 06:41Z. `main` is 4d8c2519ec70, unchanged since the PRs were opened.
- All five PRs are open, with no comment, no review and no label. Nobody asked for a change, so there is no reply and no reply_file.

| PR | head | base | shortstat (head vs merge base) |
|---|---|---|---|
| #200 | 91b48a02 | main 4d8c2519 | 1 file, 65+ 45- |
| #201 | deb2196a (2 commits) | main 4d8c2519 | 1 file, 18+ 16- |
| #191 | c61820de | merge base 9d1dc964 | 1 file, 22+ 24- |
| #195 | 987b810b | main 4d8c2519 | 1 file, 13+ 6- |
| #196 | bd2b839c | main 4d8c2519 | 1 file, 21+ 11- |

- Duplicate check: docs/submissions.md lists each PR once (ours). JUDGE-QUEUE items, held, done and prejudge hold nothing for #191, #195, #196 or #200. For #201 they hold done/IF9-qubes-gui-daemon-10465 (which opened it) and the superseded held body edit TIGHTEN-POSTS-20261214-r13 and kind sweep SEC-KIND-SWEEP-20261214 (kept [bug:mid]).

## Earlier reworks reused (decisions and proof runs only)

- RESUBMIT-CODE-gui-daemon-w2a (#191, #195, #196) and -w2b (#200, #201) ran on a lane host whose transcripts aren't on aws2 (no /srv/lanes/RESUBMIT-CODE-gui-daemon-w2a or -w2b here; `ssh aws4` didn't answer within minutes). Their code therefore counts as unverified. Every changed line on every branch below was written again in this session with the edit tool. Where the result matches a tree that w2a, w2b or the PR's earlier proof tested, the tree hash says so and that proof is reused unchanged.
- Neither lane queued anything for these PRs.

## Tree check (this session's commits)

| PR | commits (this lane) | tree | tested tree it equals |
|---|---|---|---|
| #200 | 27b133f1, f32dadee | ef5f0f0a | w2b revision (commit 1 tree 95da3577 = w2b's 1503dbbd) |
| #201 | 62732d72, 98404c1e | 6ec1c6d2 | PR head deb2196a (commit 1 tree 96fa6d7a = PR's 2cd53ce8) |
| #195 | fea16472 | 6b441e87 | w2a revision cb31a8c2; module CIL sha256 153b6ebf (= PR head's and w2a's) |
| #196 | 698fddd0 | be36f272 | PR head bd2b839c |
| #191 | 3ecc65fb | 4e9650aa | new (one line); needs its own end-to-end run |

## Builds

RPMs of main and of every commit above, built from rpm_spec/gui-daemon.spec.in in the Fedora 41 image with the Qubes R4.3 build dependencies (qubes-gui-common-devel 4.4.0) on aws2, with the Makefile's -Werror: all 8 built, 0 compiler warnings each (tmp/w/build/build-summary.txt, logs/rpmbuild-*.log). No Python file changes on any branch, so CI's black check and the mic tests are unaffected.

No clangd on this host, so C diagnostics come from the -Werror build.

## Final trees (after all councils)

| PR | head | tree | equals the tested tree? |
|---|---|---|---|
| #200 | eb8b39e4 | ef5f0f0a | yes (w2b's 15 Dec run); the tested RPM's pacat-simple-vchan `.text` = this lane's build of ef5f0f0a (36897b84...) |
| #201 | 3dfd414a | ad887d7d | comments reworded only; qubes-guid `.text` = the tested head's (701e9e09...) |
| #195 | 98e11393 | 6b441e87 | yes (w2a's 15 Dec run); CIL 153b6ebf... |
| #196 | d14b8cb2 | be36f272 | yes (the published 12 Dec proof) |
| #191 | 29b5a2e8 | 4e9650aa | new; tested here on 16 Dec |

Every commit message: style-check 0 failures, 0 warnings, except #195 (1 WARN: prefix `selinux:`, kept because it names the changed directory and is the PR's title). Shape check: #201 WARN size 34 (reason in DECISION.md), #200 WARN same-stmt x4 (the six existing call sites now call the helper; count unchanged), #196 WARN size 32 (reason in DECISION.md).

## Runs in this lane (perf2bm, Qubes OS 4.3.2 on real hardware, KSM off)

- t191v3.sh, 06:54-06:58 UTC, under /root/e2e/LOCK: dom0 RPMs main, this tree, main again; throwaway qube; stock 4.3.20 restored, rpm -V clean; qube removed.
- t196v3.sh queued for /root/e2e/LOCK from 07:06 UTC and stopped at 07:28 UTC without any change: the lock was held by `python3 /root/e2e/RV3CA3-1006/bin/rec.py` (another lane's recorder, still running after that lane logged END and "LOCK released" at 07:08 and 07:17). I didn't touch that process. **Orchestrator: that orphan blocks every lane that needs perf2bm's package lock (RESUBMIT-V3-desktop-linux-manager was queued too).**
- t196v3b.sh, 07:29-07:32 UTC, under /root/e2e/LOCK.display only: no dom0 package change; qubes-guid and Xephyr unpacked from their RPMs to /var/tmp and run from there; throwaway qube removed; /var/tmp/rv3gd2 and /root/e2e/RV3GD2 removed afterwards (SWAP.log 07:33:29Z).
- Builds on aws2 in localhost/rcgd-f41b (Fedora 41, -Werror): main and every commit of every branch, plus #201's two later trees; 0 compiler warnings each.

## Councils (GPT 6.3 Astra for every round)

- Code items RESUBMIT-V3-gui-daemon-2-PR-<n>: #200, #201, #195, #191 rounds 1 plan, 2 patch, 3 shape (ship); #196 rounds 1 plan, 2 shape (ship).
- Body items RESUBMIT-V3-gui-daemon-2-PR-<n>-body: round 1 prose (cut-only and reader), clean, for each PR.
- Every round has its RESPONSES.md; shape rounds have TREE.
- Eligibility: the plan critics of #191 and #196 (and round 1 of #200) recommended withdrawal under C0.2/C0.4. This lane prepared the revisions as the brief and the user's 16 Dec rule ask, and records the recommendation in the queue items for the orchestrator.

skills reloaded: none needed (no context compaction in this session).
