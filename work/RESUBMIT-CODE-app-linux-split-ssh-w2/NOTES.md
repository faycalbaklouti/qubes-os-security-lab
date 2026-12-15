# Lane notes: RESUBMIT-CODE-app-linux-split-ssh-w2

lane host: aws2 (<lab-host>, boot_id f5499e3c-8777-430a-b19c-e05bdad32330)
lab host: aws (<lab-host>, boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725)

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-maintainer-review, qubes-submission-council 2026-12-14T21:40:34Z
guide read: qubes-app-linux-split-ssh 2026-12-14T21:40:34Z (references/repos/qubes-app-linux-split-ssh.md and references/families/apps.md)
rules read: /srv/lanes/rules/{BRIEF,PROOF-RULES,REVIEW-RULES,ISSUE-FIX-RULES}.md, DUP-999-ROOTCAUSE/INSTRUCTIONS.md (CG1-CG7, RV1-RV5, P1-P6), JUDGE-QUEUE/README.md

model route: 2026-12-14T22:03:37Z the retry engine moved this session from anthropic/claude-fable-5-2 to ai-gateway-anthropic/claude-fable-5-2 (same model, Claude Fable 5.2, through the gateway route). Everything before this line was written on the direct route.

## Maintainer request (code skill C6.3)
Comment in one sentence: an option file that exists but can't be read should be an error, not skipped.
Asked for: an existing but unreadable .ssh-add-option file is an error.
Not asked for: a Python rewrite; the SELinux labelling (named as a second bug on the issue, not requested in the PR); changes to ssh-add's "2>/dev/null || true", the unit's restart policy, or -c without an askpass.

## Facts established before the plan
- PR head b17a6d9a2db2 on main b7082e9c22cf, 1 file, +3 -4, no test. Live read 21:52 UTC: one comment (DemiMarie), no review; no other open PR in the repository.
- Kind: SEC-KIND-XFAM confirmed [sec:mid] for the PR and QubesOS/qubes-issues#11396; the retitle is held until the proof page stops saying "Not a qube-isolation break".
- Fedora 44 policy (selinux-policy-targeted-44.13-1.fc44, sepol-f44.txt): init_t has getattr on every file type and may list every directory, but no read on ssh_home_t files; init_t -> bin_t transitions to unconfined_service_t; no transition for lib_t; unconfined_service_t has no entrypoint on lib_t (so SELinuxContext= in the unit can't work while the script is lib_t).
- Shell semantics (sem.txt, dash 0.5.12 and bash 5.2 --posix, as an unprivileged user): with "-e" then cat under set -e, a missing file gives no options, a readable file gives its options, an unreadable file or a directory exits 1 with cat's message. main's "-r" skips an unreadable file (rc 0); the PR head's "cat 2>/dev/null || true" skips unreadable files and directories (rc 0).
- This lane host is the machine the aws4 alias points to (hostname <lab-host>, boot_id f5499e3c-8777-430a-b19c-e05bdad32330, /dev/kvm present, 32 vCPU). lab-capacity.sh 14 said CAPACITY OK here at 21:59 UTC (private_labs=3/5); aws3 said CAPACITY WAIT (5/5).
- Shipped packages on 14 Dec 22:01 UTC (pkgs/repo-check.txt): qubes-split-ssh-1.1.0-1.fc44 and qubes-split-ssh-dom0-1.1.0-1.fc41 in current and current-testing, nothing in security-testing; Debian 13: 1.1.0-1+deb13u1.

## Session 2 (resumed 2026-12-14T22:27:52Z; attempt 1 ended 2026-12-14T22:07:40Z with exit 1 before RESPONSES.md was written)
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-maintainer-review, qubes-submission-council 2026-12-14T22:27:52Z
guide read: qubes-app-linux-split-ssh 2026-12-14T22:27:52Z (references/repos/qubes-app-linux-split-ssh.md and references/families/apps.md)
rules read: /srv/lanes/rules/{BRIEF,PROOF-RULES,REVIEW-RULES,ISSUE-FIX-RULES}.md, DUP-999-ROOTCAUSE/INSTRUCTIONS.md, JUDGE-QUEUE/README.md 2026-12-14T22:27:52Z
model: this session runs as Claude Fable 5.2 (lane.conf: anthropic/claude-fable-5-2 max)

## Session 4 (resumed 2026-12-15T09:34:22Z; attempts 2 and 3 ended on provider errors before RESPONSES.md was written; no lab, build or qube of this lane was left running: /srv/e2e holds only other lanes' labs)
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-maintainer-review, qubes-submission-council 2026-12-15T09:34:22Z
guide read: qubes-app-linux-split-ssh 2026-12-15T09:34:22Z (references/repos/qubes-app-linux-split-ssh.md and references/families/apps.md)
rules read: /srv/lanes/rules/{BRIEF,PROOF-RULES,REVIEW-RULES,ISSUE-FIX-RULES}.md, DUP-999-ROOTCAUSE/INSTRUCTIONS.md, JUDGE-QUEUE/README.md 2026-12-15T09:34:22Z
model: this session runs as Claude Fable 5.2 (lane.conf: anthropic/claude-fable-5-2 max)

## Private lab
- 2026-12-15T09:47:00Z: lab-capacity.sh 14 said CAPACITY OK on aws3 (private_labs=2/5, load 3.63/24, mem_avail 111G) and on this host (4/5). Booted private lab "rcssh2" on aws3 (/srv/e2e/rcssh2, 6 vCPU, 14336 MiB, overlay on base-20261212.qcow2). To remove when done: kill $(cat /srv/e2e/rcssh2/vm/qemu.pid); rm -rf /srv/e2e/rcssh2.

## Session 5 (resumed 2026-12-15T12:07:30Z in a long-lived session; attempts 5 to 8 ended on provider errors, the last with "21 assistant turns in a row ended in an error")
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-maintainer-review, qubes-submission-council 2026-12-15T12:13:00Z
guide read: qubes-app-linux-split-ssh 2026-12-15T12:13:00Z (references/repos/qubes-app-linux-split-ssh.md and references/families/apps.md)
rules read: /srv/lanes/rules/{PROOF-RULES,REVIEW-RULES}.md, JUDGE-QUEUE/README.md, an existing RESUBMIT pr-revision item 2026-12-15T12:14:00Z
model: this session runs as Claude Opus 5.5 (PI_MODEL=claude-opus-5-5, provider anthropic; family.note: the writer gate moved the lane from Fable 5.2 to Opus 5.5 at 10:12:52Z and on every restart since). Everything written from here on is Opus 5.5's.

State found at the resume:
- Lab rcssh2 on aws3 still up (qemu pid 1993901, 2h22m), dom0 boot_id a05a2747-d7bc-4d29-934e-ff1a27fd2eca; setup.sh had run at 09:57-09:59 UTC, proof.sh had never started (no PROGRESS file). No other job of this lane was running; no monitor was alive.
- Branch selinux-option-files at fd31f51 (tree 419b1be7), the round-2 answers to GPT and Opus applied; round 2's RESPONSES.md had no section for Gemini's points (added now).
- The lab still had the 09:53 builds of 28bf64a (old test_090). Replaced with the builds of fd31f51 (fix2) and f94ef58 (eonly2); dom0 test package reinstalled, rpm -V clean, installed tests.py sha256 dfd00d42... = git show fd31f51:tests/splitssh/tests.py. Old files kept in dom0 /root/proof/old-0957/.
- scenario.sh: added step E1b (file readable again, `split-ssh add work` without arguments, client view) for the must-keep-working item "split-ssh add without arguments scans the directory".
- Pitfall seen: `ssh aws3 /srv/e2e/rcssh2/bin/d0 '<cmd>; <cmd>'` runs everything after the first `;` on aws3 (the outer shell eats the quotes). dom0 commands now go as a script on stdin (`ssh aws3 .../bin/d0 bash -s < file`), each printing hostname and boot_id first.
- KSM: dom0 run=0; the aws3 host run=1 (the nested lab's qemu has mem-merge=on). Nothing in this proof depends on timing or memory accounting.
- 2026-12-15T12:17:31Z: proof.sh started in dom0 as systemd unit splitssh-proof.service; monitor mon_54FXQXDEJ4TFW0XJ on aws2 reports each step.
- 12:4x UTC: the retry engine moved this session to ai-gateway-anthropic/claude-opus-5-5 (same model, Claude Opus 5.5, gateway route) and back several times.
- Stock Debian scenario: the -t 60 key still signed at the 70 s check, though Debian applies option files. A Debian 13 container with main's start-agent applies -t 15 and the key is gone at 20 s (openssh-client 1:10.0p1-7+deb13u4, the template's version), so the check was too early: in the vault the service adds keys one runuser call at a time during boot. scenario.sh now checks at 130 s and logs the service timeline in S2; proof-extra.sh (unit splitssh-proof-extra, chained after proof.sh) runs both stock scenarios again and keeps the 70 s logs in logs/earlier-70s/.
- scenario.sh E2 printed systemd's "Drop-In:" line instead of "Active:" (sed -n 3p); fixed to grep -m1 "Active:" before the fix-arm scenarios. Scripts in dom0 were replaced with mv (the running bash keeps the old inode).

Results and steps after 13:3x UTC:
- Council round 3 (patch, f9f8bc95): clean, GPT 6.3 Astra and Gemini 4 Neon without blocking points, Gemini 4 Carbon timed out. Accepted points applied in 527089fb (tree d63c4ac4): commit message wording, test_090's last assertion carries ssh-add's stderr. shortstat unchanged (3 files, +51 -2).
- Council round 4 (shape) first launch 13:41 UTC: all three critics ended in 6 s (EMFILE from the agent runtime at start, seen in a manual start); kept as round-4-launch-failed/. Second launch: clean, ship from GPT 6.3 Astra and Gemini 4 Neon on tree d63c4ac4 (TREE_HASH recorded), Carbon timed out.
- Lint again on d63c4ac4 (Neon's shape point): same SC2015 info note as main, black clean.
- Lab run finished 15:22:57 UTC (PROOF_FINAL_DONE): stock, plain -e, fix (full suite, both templates, 10/10), scenarios with error steps, stock again, stock scenarios at 130 s, final commit's two tests on its build (pass) and on 1.1.0 (fail as before). Logs pulled (40 files, scanned for lab names and addresses: none), lab removed on aws3 at 15:2x UTC (qemu stopped, /srv/e2e/rcssh2 deleted, private_labs 3/5 afterwards).
- One AVC denial is left with the fix on Fedora: the loop's existing [ -f "$key" ] on the option-file link itself (tclass=lnk_file); the loop skips option files anyway. Recorded in the README as part of the labeling half.
- Reply council round 1: blocking (Gemini 4 Neon 3, Gemini 4 Carbon 4; GPT none). Rewritten: test and mechanism sentences cut, the issue named, the labeling question now offers moving to a bin_t directory such as /usr/libexec/split-ssh (bin_t in Fedora's base policy, checked) or keeping the paths with a file context. Round 2 launched 14:4x UTC; its critics waited for slots (48 of 48 in use, 159 council processes on the host).
- Proof README style-check --kind issue: 0 failures, 9 warnings. The 8 W11 warnings are sentences that must name the commit and tree hashes, the option values, the scripts and the qube names; the S6 warning is the fixed-form Models used line.

Who wrote what (from the transcripts' model mix, tmp/models2.py and tmp/who.py, 13:3x UTC):
- attempts 1-4 (14 Dec 21:38 to 15 Dec 10:12): Claude Fable 5.2 (direct and gateway); attempt 4 has no other model and made commit 28bf64a (both script hunks, test_080, the first test_090, the first commit message). Attempt 1 also has 45 Claude Opus 5.5 messages (a fallback span before any code was written).
- attempts 5-8 (10:12 to 11:07): every Claude Fable 5.1 message is an error turn without content; every edit is Claude Opus 5.5's: PLAN.md's choice section, round-1 and round-2 RESPONSES.md (GPT and Opus parts), the commit message of 6057992, test_090's setup and last check plus the message in fd31f51.
- session 5 (this one, from 11:07): Claude Opus 5.5 only: round-2 answers to Gemini, commit message of f9f8bc95 (same tree 419b1be7), DECISION.md updates, proof scripts' fixes, the proof run, results files, reply plan and text.
- Earlier items (12 Dec, opencode-sessions.json in RESUBMIT-20261214): finding K2-e2e-apps on Claude Opus 5.5 (84 messages); verification and the first patch J4-judge on Claude Fable 5.2 (72), its prose and commit-message polish on Claude Opus 5.5; kit K4-final on Claude Opus 5.5 (75), which ran the issue's reproducer.
