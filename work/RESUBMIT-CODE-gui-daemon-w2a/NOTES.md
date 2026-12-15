# RESUBMIT-CODE-gui-daemon-w2a: lane notes

Lane host aws2 (hostname <lab-host>, boot_id f5499e3c-8777-430a-b19c-e05bdad32330). Model: anthropic/claude-fable-5-2 (lane.conf).

skills loaded: qubes-code-quality (89ff5616), qubes-description-quality (f4e23140), clear-human-communication (ce0062ea), qubes-submission-council (c4bf7894), qubes-maintainer-review (cac13d2e) 2026-12-14T21:41:53Z
guide read: qubes-gui-daemon (references/repos/qubes-gui-daemon.md 91c202f6, family guide gui.md) 2026-12-14T21:41:53Z
rules read: /srv/lanes/rules/{BRIEF,PROOF-RULES,REVIEW-RULES,ISSUE-FIX-RULES}.md, DUP-999-ROOTCAUSE/INSTRUCTIONS.md, JUDGE-QUEUE/README.md 2026-12-14T21:41:53Z

## Model route change (2026-12-14T21:58:16Z)
The harness reported: anthropic/claude-fable-5-2 failed and the retry engine moved this session to ai-gateway-anthropic/claude-fable-5-2. Same model (Claude Fable 5.2), other route. No Gemini or Opus turn so far; the transcript (out.jsonl) is the record.

## Thread state read from the snapshot (taken_at 2026-12-14T21:26:09Z)
All five PRs are open, mergeable, one commit each, no review, no comment, no label. Nobody asked for a change, so no reply.txt and no reply_file.
main is 4d8c2519ec70 (5 Dec). Heads: #190 f1487285 (base 9d1dc96), #191 c61820de (base 9d1dc96), #195 987b810b, #196 bd2b839c, #197 aa2cd140 (base 4d8c251).
git diff --shortstat origin/main...head: #190 1 file, 33+/19-; #191 1 file, 22+/24-; #195 1 file, 13+/6-; #196 1 file, 21+/11-; #197 6 files, 525+/8-.
Every head carries the trailer "Co-authored-by: sisyphus-dev-ai", which the 14 Dec rule drops.
Patch authors by the attribution record (RESUBMIT-ATTRIB/attribution.json): #190 unknown, #191 unknown, #195 Claude Opus 5.5, #196 Claude Opus 5.5, #197 Claude Opus 5.5. None is by Claude Fable 5.2.
Duplicate check: JUDGE-QUEUE items, claimed, done, held, prejudge and verdicts hold no entry for gui-daemon #190, #191, #195, #196 or #197; lane RESUBMIT-CODE-gui-daemon did #193 and #198, lane -w2b has #199 to #201.

## Fifth run (2026-12-15, from 13:31 UTC), written by anthropic/claude-opus-5-5

Session model from the environment: PI_PROVIDER=anthropic, PI_MODEL=claude-opus-5-5. The writer gate (family.note) records Fable 5.2 as unavailable and Opus 5.5 as the writer, so under the 15 Dec rule ("while Fable 5.2 access is constrained, Fable 5.1 or Opus 5.5 write instead") Claude Opus 5.5 writes the code and the lane records in this run; every record names it.
skills loaded: qubes-code-quality/SKILL.md 89ff5616, qubes-description-quality/SKILL.md f4e23140, clear-human-communication/SKILL.md ce0062ea, qubes-submission-council/SKILL.md c4bf7894, qubes-code-quality/references/repos/qubes-gui-daemon.md 91c202f6, qubes-code-quality/references/families/gui.md 9b988374, ref/DUP-INSTRUCTIONS.md 529d999b, ref/JQ-README.md 29999806 2026-12-15T13:35:03Z
guide read: qubes-gui-daemon (references/repos/qubes-gui-daemon.md, families/gui.md) 2026-12-15T13:35:03Z
Earlier attempts (from their transcripts): attempt 1 (14 Dec 21:39 to 22:08 UTC, Fable 5.2) and attempt 4 (15 Dec 12:05 to 12:13 UTC, Opus 5.5) only read sources; attempts 2 and 3 ended on provider errors before any turn. No decision, code, lab run or queue item came out of them. Nothing of this lane runs on any host (checked 13:33 UTC: no process, no lock, no qube; the e2e-w2a-* qubes on the second bare-metal host belong to RESUBMIT-CODE-core-admin-w2a).

## Model route change (2026-12-15T14:33:14Z)
The harness reported that anthropic/claude-opus-5-5 failed and moved this session to ai-gateway-anthropic/claude-opus-5-5: the same model (Claude Opus 5.5) on another route. No Gemini or other-family turn so far.

## Fifth run, progress up to 2026-12-15T16:22:50Z (Claude Opus 5.5, routes anthropic and ai-gateway-anthropic)

### Decisions (DECISION.md and PLAN.md per PR)
- #190 rewrite: one `#define` (BUFFER_SIZE_MAX = MAX_CLIPBOARD_IMAGE_BUFFER_SIZE + 10000000) and the protocol header include; commit 87e1d5c1, tree c1befca7. git diff --shortstat against main: PR head (vs its base 9d1dc96) 1 file, 33+/19-; revision 1 file, 2+/1-.
- #195 rewrite to the plain `optional { require { } }` form of this file and qubes-core-qubesdb; commit cb31a8c2 (message revised after the Neon plan critique; first commit 0f9fd4cb had the same tree), tree 6b441e87. shortstat: head 13+/6-, revision 12+/6-. The compiled module is byte-identical to the PR head's (pp sha256 361b6362..., CIL sha 153b6ebf...), so the head's enforcing-qube proof applies to the revision.
- #191, #196, #197 withdraw (close with one comment, push nothing); reasons in DECISION.md.
- C3.7 counts: BUFFER_SIZE_MAX defined 1 place on base and head; the five filetrans_pattern lines 1 place on base and head; qubes_var_run_t required in 1 block on base, 1 on head (moved, not copied).

### Checker output
- style-check --kind commit-msg #190: 0 failures, 1 WARN (prefix `gui-common:` not among the repository's frequent prefixes): kept, it names the directory changed and is the PR's existing subject, so the title stays.
- style-check --kind commit-msg #195: 0 failures, 1 WARN (prefix `selinux:`): kept for the same reason.
- style-check --kind shape: #190 tree c1befca7 0 failures, 0 warnings (3 changed lines); #195 tree 6b441e87 0 failures, 0 warnings.
- Build: RPMs of main 4d8c2519, w2a/190 87e1d5c1 and w2a/195 0f9fd4cb built in localhost/rcgdw2b-f41 (Fedora 41, Qubes R4.3 repositories, qubes-gui-common-devel 4.4.0) with the Makefile's -Werror; build logs have 3 rpmbuild "warning:" lines each, the same on main (changelog date, setuptools deprecation, absolute symlink), no compiler warning.
- No clangd on this host, so diagnostics come from the -Werror build.

### Lab (standing nested lab e2e1-lab2, dom0 boot_id c9003412-a75d-4e74-b4a9-3f31cef0422d, Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, KSM run=0 in that dom0)
Throwaway qubes gdw2a-tpl (clone of fedora-44-xfce with qubes-gui-agent 4.4.2 built from qubes-gui-agent-linux main 2ff799ab), gdw2a-src and gdw2a-dst (AppVMs, no netvm). Every package swap under /root/e2e/LOCK, logged in /root/e2e/SWAP.log, ended with the official 4.3.20 RPMs (header hashes match) and rpm -V clean.
- Run 1 (14:45-14:57 UTC) stopped by me: the harness pressed the copy key before the test window was mapped, so no copy happened; results discarded; restore clean.
- Run 2 (15:05-15:39): #190 main: dom0 clipboard holds the 16,384,000-byte image; Ctrl+Shift+V ends the target's qubes-guid ("double_buffer_append: req_size=16384000"; no xmessage in dom0, so no message), its window leaves the screen. #190 revision: 2560x1600 arrives, text arrives, qubes-guid keeps running; the 3840x2160 and 400x300 waits matched a stale clipboard line (not used). "main again" arm not valid (the target qube's qrexec didn't come up in time). #195: official 4.3.20, main and the #190 build print the typeattributeset error, module not in the store; the revision installs it (store 1). Mistake: my removal used `semodule -r` (priority 400) while %post installs at priority 200, so the module stayed in lab2's store and the run's #195 revert arm was contaminated; the run's END line recorded it ("1 (was 0)").
- Follow-up t190f (15:45-16:04): removed that module first (store 1 -> 0, logged). #190 revision: 3840x2160 (33,177,600 bytes), 400x300 and 2560x1600 arrive at their exact size, qubes-guid keeps running. #190 main again: qubes-guid exits on the 2560x1600 paste, same log line, window gone. #195 revision: installs, store 1. The script then stopped on my own `set -u` bug in the text-case wait ($4 unset); restore clean, store 0 (was 0).
- t195f (from 16:15): the #195 text paste with the revision build and the clean revert arm.
- Screenshots on lab2 show another lane's pending qrexec dialog (with that lane's qube name) and old clipboard-widget crash dialogs over the test windows; they stay in this lane record and are not published. The logs carry the proof.
