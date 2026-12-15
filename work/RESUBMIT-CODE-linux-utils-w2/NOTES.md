# RESUBMIT-CODE-linux-utils-w2 lane notes

Lane: bring QubesOS/qubes-linux-utils#156 and #157 in line with the 14 Dec 2026 rules, as their code author.
Model of this session: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5). Writer gate (family.note): Fable 5.2
unavailable at start, writer = Claude Opus 5.5 (allowed while Fable 5.2 access is constrained, AGENTS.md 15 Dec).
The earlier attempt of this lane (11:55-13:10 UTC) also ran on claude-opus-5-5 and only read material (no lab, no build);
it ended on provider errors ("20 assistant turns in a row ended in an error").

skills loaded: qubes-code-quality, qubes-submission-council, qubes-description-quality, clear-human-communication 2026-12-15T13:44:25Z
guide read: qubes-linux-utils 2026-12-15T13:44:25Z (references/repos/qubes-linux-utils.md and families/qrexec-ipc.md)
Also read: DUP-999-ROOTCAUSE/INSTRUCTIONS.md, JUDGE-QUEUE/README.md, rules/REVIEW-RULES.md, rules/PROOF-RULES.md.

Host note: the ssh alias aws4 reaches this lane host itself (same boot_id f5499e3c-...), so "aws4" work runs here.
Leftovers from the earlier attempt: none (no VM on aws3/aws4, no lock held on perf2bm/perf3bm, no build).


## Work log (15 Dec, Claude Opus 5.5)

- 13:52 plan rounds started for both PRs (council round 1, kind plan). Both Gemini critics timed out at 900 s in both
  items (incomplete rounds; the same routes timed out in most other lanes' rounds that hour). GPT 6.3 Astra answered;
  every point answered in PR-*/round-1-RESPONSES.md.
- 14:37 #156 revision written in a checkout (work/wt-156r on aws2): crc32.c, Makefile, .gitignore, filecopy-test.c,
  spec, PKGBUILD; then copy-file.c. After the last edit I read crc32.c (one function, whole file) and copy_file() in
  full, not only the diff.
- 14:46 test packages built (Fedora 44 x3, Fedora 41, Debian 13, Arch check); 14:50-14:55 bare-metal run (perf3bm,
  KSM off) and Debian run (perf2bm, KSM off); 15:23-15:25 follow-up and #157 official/fixed/reverted run (perf3bm).
  A first follow-up attempt (15:10) broke when another lane's qubes-core-dom0 swap restarted qubesd; output discarded.
- Rounds 2 (kind patch) for both PRs queued from 14:44; the critic pool was full (47-48 running) for over an hour.

## C8 evidence, #156 (rewrite)

1. guide read: qubes-linux-utils 13:44 UTC, before the first edit (14:37).
2. Allowed to send: existing open PR (no new PR); the problem was reported by users (#5866, #7546); repository accepts
   AI-assisted PRs (marmarek's own #154 is LLM-assisted); no unanswered review on our PRs here; not a duplicate.
   Non-security, but this is an existing submission being brought in line, not a new one.
3. Reproduced on current main 3272160: main's byte loop measured 2.25 CPU s/GiB on the build host and 1.87-1.96 in qubes.
4. Owner note in PLAN.md (Crc32_ComputeBuf owns the checksum; copy_file owns the buffer); helper reused: zlib crc32_z,
   already linked by gptfixer.
5. Duplication: CRC-32 implementations in the repository: 2 on base (qrexec-lib/crc32.c table, zlib in gptfixer), 1 on
   the revision; 2 on the old head. Test scaffolding: one 22-line test, no shared setup.
6. Triage: round-1 points in PR-156/round-1-RESPONSES.md; shortstat before 5 files +531/-9, after 7 files +40/-105.
7. Changed non-test lines (numstat, insertions+deletions): crc32.c 110, Makefile 8, copy-file.c 2, spec 1, PKGBUILD 1,
   .gitignore 1 = 123; added non-test lines 17. Over 30 only because the 102-line table and loop are deleted; the
   smallest change that removes the second CRC-32 implementation deletes them. style-check shape WARN size: answered
   here.
8. Lint/test: make -C qrexec-lib check NO_REBUILD_TABLE=1 (plain, CI coverage flags, gcc ASan+UBSan, clang -Werror),
   imgconverter tests, RPM %check, Debian build, Arch build+check: pass. main: make check passes (the new test with main's
   crc32.c also passes).
9. Arms: new test passes on main's code, passes on the revision, fails with the guard removed (unit/ in the proof).
   test-ratio: 22 test lines for 17 added non-test lines (within 3:1).
10. Built as shipped and run: proof folder QubesOS__qubes-linux-utils__156-rev-zlib.
11. style-check --kind commit-msg: 0 failures, 0 warnings on both messages; no trailers; author/committer noreply.
12. Shape review: round 3 (pending).
14. Revision answering size: the diff shrank (+531/-9 -> +40/-105).

## C8 evidence, #157 (keep)

1. guide read as above. 2. User-reported (#10936), existing PR. 3. Reproduced on bare metal with the official 4.3.19
   receiver (runs.log). 4. Owner: process_one_file_link(); helper do_exit() as in the sibling calls. 5. Duplication: no
   new expression (one argument). 7. 2 changed lines. 8. make check unchanged (proof 10936 unit log). 9. official,
   fixed and reverted runs in one qube (runs.log); no unit fixture reaches the line. 11. commit-msg check: 0 FAIL,
   2 WARN (prefix: `qrexec-lib/` subjects exist in this directory's history, 13a0ede, 71f5b04, 3ee5516, 410ad3d;
   W12 possessive in "link's own path ... sender's message": accepted as is because the commit was signed and posted on
   13 Dec, nobody has reviewed it, and the wording is accurate; not worth a force-push).
12. Shape review: round 3 (pending).

## Models (this lane)
Session transcript (aws2 /root/.omo/agent/sessions/--srv-lanes-RESUBMIT-CODE-linux-utils-w2--/2026-12-15T13-33-57-407Z_01a279e8-*.jsonl):
assistant messages by model at 15:59 UTC: anthropic/claude-opus-5-5 59, ai-gateway-anthropic/claude-opus-5-5 90 (the
retry engine moved the session to the gateway route after a provider failure). No Gemini or GPT message. The earlier
attempt (attempt-1/out.jsonl) also ran only on claude-opus-5-5 and wrote nothing.
Attribution record (RESUBMIT-ATTRIB/attribution.json): #156 patch, verification and text by Claude Opus 5.5 (8-12 Dec);
#157 finding by a person (unman), patch, verification and text by Claude Opus 5.5 (lane IF2, 13 Dec).

## Lab state
- perf2bm: e2e-luw2-d1, -f1, -fs, templates -td, -tf removed 15:12 UTC (SWAP.log NOTE END); nothing left.
- perf3bm: all e2e-luw2-* qubes and templates removed at about 15:58 UTC (cleanup log: 0 left); the test policy file and
  /root/e2e/luw2 go once /root/e2e/LOCK is free (cleanup script waits up to 1 h); logs kept in /root/e2e/luw2-records.
- aws3, aws4 (this host): no VM was started.
