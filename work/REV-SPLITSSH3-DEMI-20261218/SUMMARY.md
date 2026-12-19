# REV-SPLITSSH3-DEMI-20261218: answer DemiMarie's "I would switch to Python for this" on QubesOS/qubes-app-linux-split-ssh#3

Summary as of 2026-12-18 23:3x UTC. STATUS is the last line.

## Council: shape round 4 on the exact tree, and the filed item

Shape round 4 ran at 23:20 UTC on tree `953d3d79570b72facc1e8a6007bca98e669c38b9`, the last round for this item, granted by the orchestrator's GRANT-ROUND-4. The critic was GPT 6.3 Astra (`actual: gpt-6.3-astra`, 70 s): `VERDICT: ship`, `BLOCKING: none`, `RESULT: clean (1 valid critiques, 0 blocking points)`. Its inputs were byte-identical to `git format-patch b7082e9c22cf..04f49c674209` and to `PR-3/SHAPE-CONTEXT.md`. Its five non-blocking points (smallest fix, owner of the state, helpers reused, tests to keep, changes beyond the bug) need no change, and each is answered in `/srv/lanes/council/REV-SPLITSSH3-DEMI-20261218-PR-3/round-4/RESPONSES.md`. That file and round 3's are mirrored in the lab host's `COUNCIL/REV-SPLITSSH3-DEMI-20261218-PR-3/`. Nothing changed after the round, so the tree to push is `953d3d79570b72facc1e8a6007bca98e669c38b9`.

Checked before filing: the lab host's bundle verifies in a scratch repository that held only upstream main b7082e9c22cf (audited clone fetched at 23:17 UTC). Its head is 04f49c674209 with tree 953d3d79570b, on fix 921951697ce3 with tree 27c0d8158a21. Both commits are authored and committed by `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, and `git merge-tree --write-tree main` gives the same tree. The GitHub snapshot of 22:37 UTC still shows DemiMarie's 20:17 UTC comment as the last one and head 612d6d38cf; the judge re-reads the live thread.

Round 3, for the record:

Council round 3 (shape, GPT 6.3 Astra) on tree 4f35db1bff0e returned one blocking point: test_090 created its third case (`printf ... >`) while the second case had left a dangling link at that path, so the setup failed for an unprivileged user before `reload` ran. Reproduced (0, 0, 1 "Permission denied") and fixed in the tests commit by ordering the cases so each command replaces the file the one before it left (replayed: 0, 0, 0); all points answered in `/srv/lanes/council/REV-SPLITSSH3-DEMI-20261218-PR-3/round-3/RESPONSES.md`. The fix commit is unchanged. The new exact tree is `953d3d79570b72facc1e8a6007bca98e669c38b9` (fix 9219516, tree 27c0d8158a21; tests 04f49c6), which needs a new shape round (skill 5a/5b), and council.py stops after round 3. The orchestrator wrote `GRANT-ROUND-4` (23:16 UTC), and round 4 ran with this command:

    python3 /srv/lanes/council.py --item REV-SPLITSSH3-DEMI-20261218-PR-3 --round 4 --kind shape --repo QubesOS/qubes-app-linux-split-ssh --author "Claude Fable 5.1 (refusal fallback for Claude Opus 5.5)" --context /srv/lanes/REV-SPLITSSH3-DEMI-20261218/PR-3/SHAPE-CONTEXT.md /srv/lanes/REV-SPLITSSH3-DEMI-20261218/PR-3/series/0001-Read-.ssh-add-option-whenever-it-exists.patch /srv/lanes/REV-SPLITSSH3-DEMI-20261218/PR-3/series/0002-tests-cover-unreadable-.ssh-add-option-files.patch

Inputs in place: `PR-3/series/` (patch 1 byte-identical to round 3's; patch 2 differs by the reorder and one comment line), `PR-3/SHAPE-CONTEXT.md` (with "Change since round 3" and the final lab results), `PR-3/shape-tree.txt`. Round 4 said ship, so the queue item below was filed with only the council round in its notes updated.

## Scope chosen

DemiMarie asked twice for the same thing: an existing but unreadable option file is an error, and do it in Python. The smallest Python change that answers it and fixes the Fedora case: one Python program, `src/load-keys`, that loads the keys of one directory and reads a key's option file whenever the path exists, called by the agent service (through `runuser`, as the vault user, in the SELinux domain that already reads the keys) and by `split-ssh add`/`reload`. The rest of `split-ssh` (`list`, `add <file>`, `enroll`) stays shell; the helper scripts' path and label are unchanged, so the 16 Dec question (libexec or a file context) needs no answer for this fix and the labelling half of the issue stays open. The reply asks no question: plan round 1 (point 7 in round-1/RESPONSES.md) dropped the question about the rest of the CLI, because both of her comments are about the option-file handling, which is now all in Python.

## Series (branch selinux-option-files, base main b7082e9c22cf)

1. 9219516 "Read .ssh-add-option whenever it exists" (tree 27c0d8158a21): load-keys, both scripts call it, packaging (rpm, debian, arch).
2. 04f49c6 "tests: cover unreadable .ssh-add-option files" (tree 953d3d79570b): three integration tests in TC_00_Direct, wait_for() taken out of wait_for_socket().

Bundle `PR-3/selinux-option-files.bundle` (b7082e9c22..selinux-option-files, sha256 e45f5642d2c9ef9e485cf4818705c59fd8383c71d8be4be801bf96b80381b945), also on the lab host lane dir.

`style-check --kind shape` on tree 953d3d79570b: 0 failures, 2 warnings. Size (101 changed non-test code lines): over 30 because DemiMarie asked for Python and the two shell loops became one program; the shell left in both scripts is the call. Old-tests (4 lines removed from tests/splitssh/tests.py): the poll loop of `wait_for_socket()` moved into `wait_for()`, which `wait_for_socket()` now calls; no assertion was removed.

## Results

- Packages built from each commit in Fedora 44, Fedora 41 (dom0 tests), Debian 13 and Arch containers (`tmp/proof/pkgs`, logs `tmp/proof/build/`).
- Qubes OS 4.3.2 bare metal, Fedora 44 vault enforcing and Debian 13 vault, client qube: shipped 1.1.0 on Fedora, after a vault boot, 5 AVC denials and the client signs with all five keys (the -c key without a confirmation request, the -t 60 key still at 131 s); fixed package: 0 denials, the -c, -h and linked keys refused, the plain and -t keys sign, the -t key gone at 131 s; the lab askpass shows the confirmation prompt; reload with a mode-000 option file exits 1 naming the file and leaves the agent empty (shipped: exit 0); the service restarted with a dangling option link logs the file, skips that key and keeps the other four, 0 restarts (shipped: loads it silently); the lib_t probe reads the file through runuser (unconfined_service_t) and is denied as init_t. Debian 13: the same results where SELinux is not involved.
- Repository tests: shipped, Fedora 44: 11 run, 3 failures; shipped, Debian 13: 11 run, 2 failures; fix commit alone, Fedora 44: `Ran 8 tests in 171.780s` OK; branch, Fedora 44: `Ran 11 tests in 232.057s` OK; branch, Debian 13: `Ran 11 tests in 189.803s` OK; the three new tests on the shipped package again, Fedora 44: `Ran 3 tests in 135.973s`, 3 failures.
- Cleanup: all 7 lane qubes removed, 0 lane volumes, 0 policy files, dom0 package not installed, rpm -V clean, run folder removed; the host's qubesd is active with no dying domains. The aws2 scratch clone `tmp/repo` was removed after filing; the bundle holds the branch.
- Lab incident (not the PR's fault, see NOTES.md): the first fix-f44 test run hit a broken qubes.xml load caused by two dying disposables of another lane whose orphaned qrexec-daemons held vchan mappings; qubesd then failed to start until the lane killed those helpers and destroyed its own orphaned net qube. run-tests.sh now guards against both. Follow-up for the tracker: qubesd cannot start while any libvirt-running domain lacks a QubesDB socket.

## Proof folder

`/srv/qubes-lab/runs/completion-20261212/REV-SPLITSSH3-DEMI-20261218/proof-for-publish/QubesOS__qubes-app-linux-split-ssh__3-r4/` (README.md by Claude Fable 5.1, patch/, logs/bare-metal/ with names free of lab qube names, build/, harness/; 47 files, none matched by the tracker's .gitignore, re-checked at 23:2x UTC; style-check --kind issue on the README as filed: 0 failures, 8 warnings. Seven are on the one `Models used:` line, the only place the check allows model names, which has to name every step and model and grew when the disclosure was corrected at 23:1x UTC. The eighth is the long cause sentence in "What breaks", kept as one chain from the script's label to the denied read). PROOF_URL in the texts is for the publisher.

## Texts

- `PR-3/body.md`: written by prose_writer.py on anthropic/claude-fable-5-1 from `PR-3/FACTS.md` and the final diff with three PR-body examples; lane fixes before the round (placeholders, verbatim trace folds, a "Shown" sentence for the security-grounds check); style-check --kind pr-body with the unchanged title `Read .ssh-add-option whenever it exists [sec:mid]`: 0 failures. Council item REV-SPLITSSH3-DEMI-20261218-PR-3-body: round 1 clean (cut and reader by Gemini 4 Neon; GPT 6.3 Astra's answer was empty), round 2 clean (GPT 6.3 Astra), with two required facts restored from the round-2 input (RESPONSES.md in each round folder). Final style-check, re-run at 23:2x UTC: 0 failures, 2 warnings. W12 marks the possessives in the cause sentence ("The service's script is labelled `lib_t` ..."), kept as the clean round-2 text; S6 marks the disclosure sentence, which has to name every step and model. sha256 6cba200c262b8077e2b802a744651e04c46188b9bb61125b4428e1a260f5a6c2.
- `PR-3/reply.md`: top-level comment answering DemiMarie; written by prose_writer.py on anthropic/claude-fable-5-1 from `PR-3/REPLY-FACTS.md`; council item REV-SPLITSSH3-DEMI-20261218-PR-3-reply rounds 1 and 2 clean (GPT 6.3 Astra both; round 1's two restorations re-reviewed in round 2; round 2's cut text taken as written); style-check --kind reply, re-run at 23:2x UTC: 0 failures, 6 warnings (three on sentences that name the commands and options the answer is about, three in the disclosure sentence). sha256 294e46fba27a101f757d0e13b23834f48429036167b2324162b5ad7ae98f44db.
- Commit messages: unchanged since round 2; style-check --kind commit-msg, re-run at 23:2x UTC: 0 failures each. Commit 1 has 4 warnings (two long sentences, one semicolon, and the `--` of `--ignore-errors` read as a dash, a false positive); commit 2 has 3 (the `tests:` prefix the repository guide allows, one long sentence, one semicolon), all accepted in round 2.
- Both texts say GPT 6.3 Astra reviewed the plan, the code and the final tree in four council rounds: true now, rounds 1 (plan), 2 (patch), 3 and 4 (shape). The reply carries no link of its own; every number in it is also in the PR body, which links the proof page.

## Follow-up (not in this PR)

A word in an option file that isn't an option ends ssh-add's option parsing. The words after it, `--` included, are taken as file names, and the key is still added: harness case 12 (`tmp/sem/sem.out`, option file `-c \xff\xfe`) prints `--: No such file or directory`, then `Identity added`, with the `-c` before the word applied. An option after such a word would be dropped (not run). This happens on main too, and only the vault user writes these files, so it is a tracker note candidate, not a PR item.

## Models per step (from this session's own run)

- Reading, duplicate check, SELinux policy query, design: Claude Opus 5.5 (part of that turn through the ai-gateway route of the same model).
- Plan, code (load-keys, both scripts, packaging), tests, harness, builds, bare-metal runs, all answers to the critics, the proof README, this summary: Claude Fable 5.1 (refusal fallback after Opus 5.5 declined turns 2 and 3).
- PR body and reply drafts: anthropic/claude-fable-5-1 (prose_writer.py, clean context; MODEL.txt in writer-work).
- Critic of rounds 1 (plan), 2 (patch), 3 (shape) and 4 (shape, tree 953d3d79570b, ship): GPT 6.3 Astra. PR body: Gemini 4 Neon (round 1, fallback after an empty GPT answer) and GPT 6.3 Astra (round 2). Reply: GPT 6.3 Astra (rounds 1 and 2).
- Resume turn after GRANT-ROUND-4 (running round 4, its answers in round-4/RESPONSES.md, the bundle, thread, style and .gitignore re-checks, filing the queue item, this update): Claude Opus 5.5. Every assistant message of this attempt's transcript is claude-opus-5-5, so no refusal fallback answered.

## Queue item (filed)

`PR-3/queue-item.json` (also on the lab host lane dir): kind pr-revision, priority maintainer, target QubesOS/qubes-app-linux-split-ssh#3, branch selinux-option-files, base main, head 04f49c674209, tree 953d3d79570b, body_file and reply_file in the lane dir's PR-3/, the bundle in planned, proof = the proof-for-publish folder. Filed at 23:32 UTC as `JUDGE-QUEUE/items/REV-SPLITSSH3-DEMI-20261218-PR-3.json` (sha256 bdcc4b3c8fa48e69d47dc2f68db9fc2f4d6f0dbe166ef8809045e1f693a15036, identical to `PR-3/queue-item.json` on both hosts), with all fields unchanged apart from the council round in `notes`. No record with this id existed in any queue folder before. The older records for this PR are done (RESUBMIT-V3-app-linux-split-ssh-PR-3 and the DISCLOSURE-REVIEW comment edit), held (the SEC-KIND-XFAM retitle) or parked (SEC-KIND-SWEEP).

STATUS: done: shape round 4 on tree 953d3d79570b is clean (GPT 6.3 Astra, ship, 0 blocking points); the pr-revision for QubesOS/qubes-app-linux-split-ssh#3 is filed as JUDGE-QUEUE/items/REV-SPLITSSH3-DEMI-20261218-PR-3.json (priority maintainer, head 04f49c674209, tree 953d3d79570b), proof folder in proof-for-publish/QubesOS__qubes-app-linux-split-ssh__3-r4
