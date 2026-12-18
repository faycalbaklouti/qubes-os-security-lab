# REV-SPLITSSH3-DEMI-20261218: answer DemiMarie's "I would switch to Python for this" on QubesOS/qubes-app-linux-split-ssh#3

Summary as of 2026-12-18 23:1x UTC. STATUS is the last line.

## HOLD for the orchestrator: shape round 4 on the exact tree

Council round 3 (shape, GPT 6.3 Astra) on tree 4f35db1bff0e returned one blocking point: test_090 created its third case (`printf ... >`) while the second case had left a dangling link at that path, so the setup failed for an unprivileged user before `reload` ran. Reproduced (0, 0, 1 "Permission denied") and fixed in the tests commit by ordering the cases so each command replaces the file the one before it left (replayed: 0, 0, 0); all points answered in `/srv/lanes/council/REV-SPLITSSH3-DEMI-20261218-PR-3/round-3/RESPONSES.md`. The fix commit is unchanged. The new exact tree is `953d3d79570b72facc1e8a6007bca98e669c38b9` (fix 9219516, tree 27c0d8158a21; tests 04f49c6), which needs a new shape round (skill 5a/5b), and council.py stops after round 3. Please write `/srv/lanes/council/REV-SPLITSSH3-DEMI-20261218-PR-3/GRANT-ROUND-4` and run, or let the lane run:

    python3 /srv/lanes/council.py --item REV-SPLITSSH3-DEMI-20261218-PR-3 --round 4 --kind shape --repo QubesOS/qubes-app-linux-split-ssh --author "Claude Fable 5.1 (refusal fallback for Claude Opus 5.5)" --context /srv/lanes/REV-SPLITSSH3-DEMI-20261218/PR-3/SHAPE-CONTEXT.md /srv/lanes/REV-SPLITSSH3-DEMI-20261218/PR-3/series/0001-Read-.ssh-add-option-whenever-it-exists.patch /srv/lanes/REV-SPLITSSH3-DEMI-20261218/PR-3/series/0002-tests-cover-unreadable-.ssh-add-option-files.patch

Inputs in place: `PR-3/series/` (patch 1 byte-identical to round 3's; patch 2 differs by the reorder and one comment line), `PR-3/SHAPE-CONTEXT.md` (with "Change since round 3" and the final lab results), `PR-3/shape-tree.txt`. Once that round says ship, the queue item below can be filed as it stands; if it asks for a change, the code, the bundle, the proof page and the texts' "four rounds" wording must be redone first.

## Scope chosen

DemiMarie asked twice for the same thing: an existing but unreadable option file is an error, and do it in Python. The smallest Python change that answers it and fixes the Fedora case: one Python program, `src/load-keys`, that loads the keys of one directory and reads a key's option file whenever the path exists, called by the agent service (through `runuser`, as the vault user, in the SELinux domain that already reads the keys) and by `split-ssh add`/`reload`. The rest of `split-ssh` (`list`, `add <file>`, `enroll`) stays shell; the helper scripts' path and label are unchanged, so the 16 Dec question (libexec or a file context) needs no answer for this fix and the labelling half of the issue stays open.

## Series (branch selinux-option-files, base main b7082e9c22cf)

1. 9219516 "Read .ssh-add-option whenever it exists" (tree 27c0d8158a21): load-keys, both scripts call it, packaging (rpm, debian, arch).
2. 04f49c6 "tests: cover unreadable .ssh-add-option files" (tree 953d3d79570b): three integration tests in TC_00_Direct, wait_for() taken out of wait_for_socket().

Bundle `PR-3/selinux-option-files.bundle` (b7082e9c22..selinux-option-files, sha256 e45f5642d2c9ef9e485cf4818705c59fd8383c71d8be4be801bf96b80381b945), also on the lab host lane dir.

## Results

- Packages built from each commit in Fedora 44, Fedora 41 (dom0 tests), Debian 13 and Arch containers (`tmp/proof/pkgs`, logs `tmp/proof/build/`).
- Qubes OS 4.3.2 bare metal, Fedora 44 vault enforcing and Debian 13 vault, client qube: shipped 1.1.0 on Fedora, after a vault boot, 5 AVC denials and the client signs with all five keys (the -c key without a confirmation request, the -t 60 key still at 131 s); fixed package: 0 denials, the -c, -h and linked keys refused, the plain and -t keys sign, the -t key gone at 131 s; the lab askpass shows the confirmation prompt; reload with a mode-000 option file exits 1 naming the file and leaves the agent empty (shipped: exit 0); the service restarted with a dangling option link logs the file, skips that key and keeps the other four, 0 restarts (shipped: loads it silently); the lib_t probe reads the file through runuser (unconfined_service_t) and is denied as init_t. Debian 13: the same results where SELinux is not involved.
- Repository tests: shipped, Fedora 44: 11 run, 3 failures; shipped, Debian 13: 11 run, 2 failures; fix commit alone, Fedora 44: `Ran 8 tests in 171.780s` OK; branch, Fedora 44: `Ran 11 tests in 232.057s` OK; branch, Debian 13: `Ran 11 tests in 189.803s` OK; the three new tests on the shipped package again, Fedora 44: `Ran 3 tests in 135.973s`, 3 failures.
- Cleanup: all 7 lane qubes removed, 0 lane volumes, 0 policy files, dom0 package not installed, rpm -V clean, run folder removed; the host's qubesd is active with no dying domains.
- Lab incident (not the PR's fault, see NOTES.md): the first fix-f44 test run hit a broken qubes.xml load caused by two dying disposables of another lane whose orphaned qrexec-daemons held vchan mappings; qubesd then failed to start until the lane killed those helpers and destroyed its own orphaned net qube. run-tests.sh now guards against both. Follow-up for the tracker: qubesd cannot start while any libvirt-running domain lacks a QubesDB socket.

## Proof folder

`/srv/qubes-lab/runs/completion-20261212/REV-SPLITSSH3-DEMI-20261218/proof-for-publish/QubesOS__qubes-app-linux-split-ssh__3-r4/` (README.md by Claude Fable 5.1, patch/, logs/bare-metal/ with names free of lab qube names, build/, harness/; 47 files, none matched by the tracker's .gitignore; style-check --kind issue: 0 failures, 6 warnings, 5 of them on the one `Models used:` line). PROOF_URL in the texts is for the publisher.

## Texts

- `PR-3/body.md`: written by prose_writer.py on anthropic/claude-fable-5-1 from `PR-3/FACTS.md` and the final diff with three PR-body examples; lane fixes before the round (placeholders, verbatim trace folds, a "Shown" sentence for the security-grounds check); style-check --kind pr-body with the unchanged title `Read .ssh-add-option whenever it exists [sec:mid]`: 0 failures. Council item REV-SPLITSSH3-DEMI-20261218-PR-3-body: round 1 clean (cut and reader by Gemini 4 Neon; GPT 6.3 Astra's answer was empty), round 2 clean (GPT 6.3 Astra), with two required facts restored from the round-2 input (RESPONSES.md in each round folder). Final style-check: 0 failures, 2 warnings. sha256 6cba200c262b8077e2b802a744651e04c46188b9bb61125b4428e1a260f5a6c2.
- `PR-3/reply.md`: top-level comment answering DemiMarie; written by prose_writer.py on anthropic/claude-fable-5-1 from `PR-3/REPLY-FACTS.md`; council item REV-SPLITSSH3-DEMI-20261218-PR-3-reply rounds 1 and 2 clean (GPT 6.3 Astra both; round 1's two restorations re-reviewed in round 2; round 2's cut text taken as written); style-check --kind reply: 0 failures, 6 warnings (three command names, three in the disclosure). sha256 294e46fba27a101f757d0e13b23834f48429036167b2324162b5ad7ae98f44db.
- Commit messages: unchanged since round 2; style-check --kind commit-msg: 0 failures each (warnings accepted in round 2).
- Both texts say the code was reviewed "in four council rounds": true once round 4 (shape) has run; the judge checks the record.

## Models per step (from this session's own run)

- Reading, duplicate check, SELinux policy query, design: Claude Opus 5.5 (part of that turn through the ai-gateway route of the same model).
- Plan, code (load-keys, both scripts, packaging), tests, harness, builds, bare-metal runs, all answers to the critics, the proof README, this summary: Claude Fable 5.1 (refusal fallback after Opus 5.5 declined turns 2 and 3).
- PR body and reply drafts: anthropic/claude-fable-5-1 (prose_writer.py, clean context; MODEL.txt in writer-work).
- Critic of rounds 1 (plan), 2 (patch) and 3 (shape): GPT 6.3 Astra. PR body: Gemini 4 Neon (round 1, fallback after an empty GPT answer) and GPT 6.3 Astra (round 2). Reply: GPT 6.3 Astra (rounds 1 and 2).

## Queue item (prepared, not filed)

`PR-3/queue-item.json` (also on the lab host lane dir): kind pr-revision, priority maintainer, target QubesOS/qubes-app-linux-split-ssh#3, branch selinux-option-files, base main, head 04f49c674209, tree 953d3d79570b, body_file and reply_file in the lane dir's PR-3/, the bundle in planned, proof = the proof-for-publish folder. It is filed into JUDGE-QUEUE/items/ only after shape round 4 says ship and the body round is clean.

STATUS: blocked: shape round 4 on tree 953d3d79570b needs GRANT-ROUND-4 (council.py stops after round 3); everything else is ready: lab proof done and host cleaned, proof folder in proof-for-publish, PR body and reply clean after two rounds each, queue item prepared in PR-3/queue-item.json
