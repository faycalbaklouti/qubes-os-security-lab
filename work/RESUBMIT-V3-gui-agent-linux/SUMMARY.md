# RESUBMIT-V3-gui-agent-linux SUMMARY

Writer: Claude Opus 5.5 (anthropic/claude-opus-5-5, PI_MODEL=claude-opus-5-5); Fable was not used.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-gui-agent-linux#280](https://github.com/QubesOS/qubes-gui-agent-linux/pull/280) | rewrite | 1 (012b806f, tree b69eff53) | 7 files, 530+ -> 1 file, 7+ 1- | Fedora 44 and Debian 13 packages built as shipped (`make appvm -Werror`); bare-metal e2e, 9 interleaved arms: qube Xorg ticks per 20 s base 63/63/41 vs 38/38/30 (Fedora), 66/42 vs 26 (Debian), same ~602 frames; 5 window types, resize/hide/show, 0 refused dumps; old stub harness exit 2/0/2 (base/branch/revert), not shipped | proof-for-publish/QubesOS__qubes-gui-agent-linux__280-v3/ | JUDGE-QUEUE/items/RESUBMIT-V3-gui-agent-linux-PR-280.json (pr-revision) |

## Model record (from this lane's transcript)
- Finding and first patch (595931b, 8 Dec): model not recorded, transcript missing; code rewritten here.
- Decision, plan, patch, commit message, test scripts, builds, e2e runs, FACTS, proof README, disclosure sentence: Claude Opus 5.5.
- Council: GPT 6.3 Astra in every round (plan r1 blocking 4, answered; patch r2 blocking 2, answered; shape r3 ship on tree b69eff53, answered in round-3 RESPONSES.md; prose r1 cut-only clean; hold-fix plan r1 clean).
- Hold fix (commit-message rewrap, amend, bundle, responses): Claude Opus 5.5.
- PR body: prose_writer.py on Claude Opus 5.5, cut by GPT 6.3 Astra.

## Style-check WARNs
- commit-msg: 0 FAIL, 0 WARN. shape: 0 FAIL, 0 WARN (8 changed non-test lines).
- pr-body: 1 WARN T1 "In a Linux qube," opener: names where the problem happens; a reword would be new writer text after a clean cut round, so kept.
- proof README (--kind issue): 6 WARNs, all on the `Models used:` line (models-line, S6, S11); that list belongs on the proof page by rule.

## Lab notes
- perf2bm /root/e2e/LOCK and LOCK.display had been held since 15 Dec 16:23Z by leaked fds in the finished wrappers of RESUBMIT-CODE-core-admin-client-w2a's e541.sh (pid 3089793/3089795); I killed only those two (the qvm-start-daemon they started keeps running) and logged it in SWAP.log. Follow-up for that lane: start the daemon with `8>&- 9>&-`.
- All throwaway qubes e2e-rv3ga-* removed (0 left), /var/tmp/rv3ga removed; no dom0 package change.

## Follow-up (tracker note, not part of the PR)
- The Debian packages built in the trixie container depend on libxengnttab1 >= 4.20.4, newer than debian-13-xfce's 4.20.3; lab build environment only.

## Hold fix, 16 Dec (pre-judge automatic round 1)
- Commit message: the first paragraph is rewrapped at 72 columns with the same words ("But the GUI daemon" now on one line). The subject and last paragraph are byte-identical. The commit was amended from fc714cd to 012b806f with tree b69eff53 unchanged, same parent 2ff799ab, author and committer faycalbaklouti, unsigned, no trailers.
- Plan round first (PLAN.md "Hold fix", COUNCIL/RESUBMIT-V3-gui-agent-linux-PR-280-holdfix round 1): clean, non-blocking points answered in its RESPONSES.md.
- style-check: --kind commit-msg 0 FAIL 0 WARN (INFO W7 "This", S3 "is allocated" kept, as the critic advised); --kind shape 0 FAIL 0 WARN, tree b69eff53.
- PR-280.bundle rebuilt (head 012b806f) and verified by fetching it into a fresh repository (tree b69eff53). The shape round 3 verdict still applies.
- COUNCIL/RESUBMIT-V3-gui-agent-linux-PR-280/round-3/RESPONSES.md added.
- The item was updated in place: head_commit, council_record, models, notes. body.md, push.md, title and proof are unchanged.
