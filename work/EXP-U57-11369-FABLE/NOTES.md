# Lane notes: correction of comment 7690500383 on QubesOS/qubes-issues#11369

skills loaded: clear-human-communication, qubes-description-quality, qubes-submission-council, qubes-maintainer-review, qubes-code-quality 2026-12-15T09:32:42Z
guide read: no repository guide applies (QubesOS/qubes-issues holds no code; no patch is planned) 2026-12-15T09:32:42Z

## Recovery (2026-12-15T09:32:42Z)
- This host: aws2, boot_id f5499e3c-8777-430a-b19c-e05bdad32330. Lab host: boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725.
- attempt-1 (07:25Z-07:28Z) and attempt-2 (08:10Z-08:14Z) each ran two read-only tool calls and then ended on a provider outage (503 from the upstream provider, 21 and 20 turns in a row). Neither wrote a file, started a VM, a build or a monitor. Nothing to clean up, nothing to resume.
- The lane dir on the lab host did not exist before this run.

## Duplicate check (2026-12-15T09:37Z to 09:45Z)
- Live thread (anonymous API, 09:37:15Z): two comments. Ours, 7690500383, created and updated 2026-12-14T07:03:50Z (never edited), 15,005 characters, body sha256 02f83b182282730d90b919ff4de561bb0d7f94bfa242f221035f66b3db5bb827. Then 7728989667 by ryrona2 (author_association NONE), 2026-12-15T08:45:31Z, 585 characters, sha256 c78e8d8e..., which quotes nothing.
- Tracker docs/submissions.md (head c42061be): one row, the issue itself. RESUBMIT-20261214/ACTIONS.md: one line, the comment of 14 Dec 07:04 UTC.
- JUDGE-QUEUE: EXP-11369-proof-comment (done: the original post), EXP-U57-comment-7690500383-edit (open, Opus text; its path F asks for this Fable lane), TIGHTEN-POSTS-20261214-r01-QubesOS-qubes-issues-11369-c7690500383 (held since 14 Dec 16:01Z). No item answers ryrona2's comment (grep for the login and the comment id).
- GitHub snapshot index (taken 07:54:12Z, 237 items): only the issue matches the topic. Anonymous search, org:QubesOS "eager-fpu" (15 hits) and org:QubesOS hwp frequency channel (34 hits): nothing by anyone else on this topic.
- Result: not a duplicate. This lane replaces the two earlier items for the same comment.

## Facts checked by this lane (not taken on trust)
- recount.sh on the published logs: sleeping receiver, default request 18 runs (64 x15, 63 x3); performance 9 runs (64 x8, 59 x1); desired:35 9 runs (25, 26, 28, 29, 29, 30, 32, 33, 42); turbo off 62, 64, 64. Busy receiver: default 64, 63, 59, 62; performance 34, 34; desired:35 29, 28. FPU: eager on 18 runs, 0 of 7,954,615,477 reads; eager off 18 runs, xcr0=0x2e7 in all, passive 20/20 four times with 0 false positives, 64/64 at 50 ms slots four times. Cost: yield 1 thread 2515.9 (lock-harden) against 2485.1 and 2514.9 (stock); 4 threads under performance 631.4 against 613.9 and 615.0.
- Upstream Xen (GitHub mirror, tags RELEASE-4.19.6 and RELEASE-4.22.0): should_use_eager_fpu() returns false for every non-Intel vendor and every Intel family other than 6, false for the listed Atom and Knights models, true otherwise (unlisted models included, so Alder Lake gets eager FPU). Commit 70a6abd2cd17 "x86: Always use eager-fpu" (Ross Lagerwall, reviewed by Andrew Cooper) removes the option and its documentation; 4.22.0 spec_ctrl.c has no "eager" string. detect_extended_topology() reads leaf 0xb only in both.
- Qubes documentation, Data leaks page (fetched 09:41Z): "Qubes cannot prevent an attacker who has compromised one app qube ... from leaking data via cooperative covert channels through another compromised app qube".

skills loaded: clear-human-communication, qubes-description-quality, qubes-submission-council, qubes-maintainer-review (sections 0, 0b, 3, 4), qubes-code-quality (sections 0-2) 2026-12-15T10:04:19Z (again, after a context compaction; before RESPONSES.md and the texts)

## Session 4 (writer: Claude Opus 5.5)
skills loaded: clear-human-communication, qubes-description-quality, qubes-submission-council, qubes-maintainer-review (sections 0, 0b, 3, 4), qubes-code-quality (sections 0-2) 2026-12-15T10:27:11Z
- The writer gate moved this lane from Claude Fable 5.2 to Claude Opus 5.5 at 2026-12-15T10:13:02Z (err.log). Attempt 3 (Fable 5.2, 204 assistant messages) wrote PLAN.md, these notes, recount.sh, make_proof.sh and ran council round 1. From here on every text is Claude Opus 5.5's (AGENTS.md, 15 Dec rule while Fable 5.2 access is constrained).
- State found at resume: no VM, lab boot, build, campaign or monitor was started by attempts 1-3 (attempt 3 used only the published logs and the GitHub mirror). Nothing to clean up on perf2bm, perf3bm, aws3, aws4 or the nested labs.
- Council round 1 (plan, 09:48-09:53Z, Fable 5.2 as author): blocking, 13 points. Every point answered in COUNCIL/EXP-U57-11369-FABLE/round-1/RESPONSES.md (Claude Opus 5.5, 10:39Z); PLAN.md revised and its choice recorded. The plan round isn't re-run: the council skill asks for every point answered and then the text rounds, which judge the decisions again; rounds 2 to 4 are left for the texts.
- Folds: tools/folds.py runs the fold commands in the publish folder with LC_ALL=C, because the ls order of the logs depends on the locale (the earlier lane's folds.json had the same lines in en_US order).
- 10:52Z council round 2 (texts, --kind reply): GPT 6.3 Astra blocking (6), Gemini 4 Neon blocking (4), the Fable 5.2 slot answered empty at 11:01Z, so the tool runs the spare (Gemini 4 Carbon). Points of the first two are applied in texts/ and answered in COUNCIL/EXP-U57-11369-FABLE/round-2/RESPONSES.md.
- Publish folder checked (10:51Z): 537 logs byte-identical to EXP-U57's checked folder, bash -n and py_compile clean, make_tables.py rebuilds tables.md and results.json, no lab or lane names. README: style-check 0 failures 0 warnings; render_md.py --check 0 errors 0 warnings; desktop and phone screenshots looked at.
- First record page with the tracker fix: style-check 0 failures, 37 warnings, none in the lines this lane adds; render_md.py: 3 wide-table errors that the published page already has at 078ae75 (same three tables), plus one new phone warning for the re-check link inside the Item 4 cell (rendered as "(re-check)"). tracker-fix.diff applies to the tracker HEAD (14dd354 at 11:10Z).
- The js kernel of this session was reset around 11:09Z (globals lost, files kept); the council process kept running.

## Session 6 (writer: Claude Opus 5.5, started 2026-12-15T13:09:32Z)
skills loaded: clear-human-communication, qubes-description-quality, qubes-submission-council, qubes-maintainer-review (sections 0, 0b, 3, 4), qubes-code-quality (sections 0-2) 2026-12-15T13:16Z
guide read: no repository guide applies (QubesOS/qubes-issues holds no code; no patch) 2026-12-15T13:16Z
- State found at resume: no VM, lab boot, build, campaign, lock or monitor from earlier attempts (process list on aws2: only this lane's runner; no council.py of this lane). Attempt 4 (Claude Opus 5.5, 159 messages) ended at 12:07Z (exit 143) right after writing round-4/RESPONSES.md; its round-4 text fixes were in work/texts/ on aws2 only (comment, reply, CLAIMS, README, tracker-fix pages), never synced. Attempt 5 (12:07-13:07Z) got only provider errors ("model ... is suspended"), 0 tool calls.
- The user's steer of about 12:05Z for the reply to @ryrona2 is in texts/user-steer.md (verbatim). Checked against EXP-U57: 20 bit/s 64 of 64 in four runs (b1, b4, both sender types); 200 bit/s 60 and 62 of 64 with a sender that stays busy (b4 -5-int, -5-int-b), 38 and 18 with a sleeping sender; the first measurements' 61 of 64 is the user's "95%". Eager switching: no consistent cost on the Xeon. E-cores: not measured.
- Live thread (anonymous API 13:2xZ, 55 requests left): ours 7690500383, created and updated 2026-12-14T07:03:50Z, 15,005 characters, sha256 02f83b182282730d90b919ff4de561bb0d7f94bfa242f221035f66b3db5bb827; ryrona2 7728989667 (NONE, 08:45:31Z, quotes nothing). Nobody else. Snapshot taken 13:08:50Z agrees (updatedAt 08:45:31Z).
- Duplicates: no queue item answers ryrona2 on #11369 (the grep hits for the login are items on #11331, #11352, #11391 and anaconda-addon#30). Superseded here: EXP-U57-comment-7690500383-edit (held 15 Dec, "superseded by dedicated writer lane EXP-U57-11369-FABLE") and TIGHTEN-POSTS-20261214-r01-QubesOS-qubes-issues-11369-c7690500383 (held since 14 Dec).
- Sources fetched 13:3xZ: Data leaks page (/en/latest/ and /en/development/ identical); Wikipedia Arrow Lake and Lunar Lake (SMT removed; Skymont E-cores). Not fetchable: Intel product pages (403 bot challenge), Wikipedia Gracemont and Alder Lake (429 after two fetches), AnandTech (browser check). Quotes in texts/sources.md.
- Folds: tools/folds.py gained one command (every covert run on b1 and b4); folds-v5.json in work-folds/.
- Round 5 (plan, after the steer): GPT 6.3 Astra 2 blocking, Gemini 4 Neon 4 blocking, Gemini 4 Carbon timeout (not done). Answered in COUNCIL round-5/RESPONSES.md; PLAN.md records the choice.
- Tracker fix regenerated with attempt 4's round-4 wording (two sentences); git apply --check passes on tracker HEAD b0a401bc; sha256 bcb97996a1cf93948d286e2be797a3d24bd30070c299c7a0c4fc10aefb667a0e (old diff kept as tracker-fix.diff.r4).
- Proof README (proof-for-publish/.../README.md, sha256 3b46df79...): style-check --kind issue 0 failures 0 warnings; render_md.py --check 0 errors 0 warnings (with the patched first record beside it); scan for lab and lane names: no match in 537 logs and 27 sources.
