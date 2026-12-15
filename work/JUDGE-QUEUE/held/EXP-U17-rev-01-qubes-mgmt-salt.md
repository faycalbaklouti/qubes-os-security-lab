# EXP-U17-rev-01-qubes-mgmt-salt: held

Judge: JQ-EXP-U17-rev, the independent maintainer-view, clarity and priority judge, running on Claude Opus 5.5. I wrote none of the lane's texts or code. Record written 2026-12-13T03:53Z.

Planned title: "qubessalt: create a fresh unique DispVM per salt_call() [sec:mid]". Commit b3e0430f5e378bb9336c1ba5b0d37a60cb2fb22e (unsigned; tree 25525ef8b3b9; parent upstream main f3619c8a669c), planned branch fix/unique-disp-mgmt-qube. Nothing was pushed, opened or posted, so there was nothing to log.

## Decision

Held for one more revision. The security finding is confirmed at [sec:mid] and should go first once the patch is revised, but the commit is not yet the change a qubes-mgmt-salt maintainer would want to carry, and its commit message has to be rewritten.

## Failed gates

- Gate 2, second-family review of the patch. The Fable code review ran on anthropic/claude-fable-5-2 with no fallback (/srv/qubes-lab/runs/completion-20261212/EXP-U17-fablecr/SUMMARY.md, "Diff 1"). Its verdict on b3e0430f is "Needs changes, small": the code does what it says and has no regression on main, but "Must change: the commit message", and two code touch-ups are "worth doing in the same revision". So no reviewer outside the Gemini family has confirmed this patch as ready.
- Gate 2, smallest idiomatic fix. About half of the added lines exist only for the retry loop (for/else, clear_cache, the name-in-domains check, the QubesDaemonCommunicationError re-raise). It guards against a clash of 32 random bits. Without the loop, qubesd refuses an existing name and that one run fails safely with qubesd's own error, so nothing is reused. Fable: "A maintainer may ask for the loop to go." This exception classification is also the part the previous two reviews found bugs in.
- Gate 3, PR body accuracy. The body says "Unit tests pass (8/8 ...)". Those are lane-local mock scripts: the diff adds no test, and qubes-mgmt-salt has no Python test suite (tests/ holds only packaging scripts: README, lib, local-repo-clean, local-repo-create, local-repo-install, repo, uninstall-qubes-mgmt-salt). A maintainer would ask where the tests are. The body also misses that the cleanup change addresses an open user report, QubesOS/qubes-issues#10243 (below), and no live run exercised that path.

## Evidence

- Fable, Diff 1 (a): confirms the mechanism on main. salt_call() builds disp-mgmt-<target> cut to 31 characters (lines 145-148), takes an existing qube of that name as it is (149-150), gives it the qubes.Filecopy, qubes.VMShell and qubes.VMRootShell allow rules to the target with user=root (162, rule text 390-392), starts it and copies the target's rendered pillar into it (164-165, 187-191).
- Fable, Diff 1 (b) gaps: `except KeyError` around `del self.app.domains[...]` works only because the client's QubesVMNotFoundError subclasses KeyError. Any other error from admin.vm.Remove replaces the error already on its way out. With release4.3 qubesd, an interrupted start makes Remove fail with QubesVMNotHaltedError. A signal between add_new_vm and `try:` still leaves a qube nobody removes.
- Fable, Diff 1 (a), last paragraph: the old cleanup ignores only QubesVMNotStartedError and QubesDaemonNoResponseError. After a failed dispvm.start() qubesd has already removed the DispVM, so kill() raises QubesVMNotFoundError and run_one reports "No such domain" instead of the real start error. That is exactly QubesOS/qubes-issues#10243 ("Clarify SALT error from `No such domain: 'disp-mgmt-debian-12-xfce'` to `Not enough memory to start domain`"), and the patch's new `except QubesVMNotFoundError: pass` fixes it on source reading. Fable: "no run exercised it". The lane's live regression 1d covers a failure before start, not a failed start.
- #10243 status: open, filed by user zaz on 2025-09-19, labels ux, C: Salt, P: default, needs diagnosis, affects-4.2, eol-4.2-candidate, no assignee. The timeline holds only labels and the EOL bot's comment, so there is no PR, no commit, and nobody working on it.
- Fable, Diff 1 (c): no regression found for normal use on main. Three behavior changes the PR text must name: the name keeps only 12 characters of the target plus 8 hex digits, so a user's own policy lines or scripts naming disp-mgmt-<target> stop matching; each run gets its own dom0 log files, which release4.3 qubesd never removes; and a leftover disp-mgmt-<target> from an interrupted run is no longer picked up.
- Live proof (lab exp-u17-rev-1, Qubes OS 4.3.2, boot_id 501e4570-4dcf-4fbd-89b4-dc52cd64d32c, KSM on at L0; EXP-U17-rev/logs/f01-before.txt, f01-after.txt, f01-regressions.txt; tracker proof https://github.com/faycalbaklouti/qubes-os-security-lab/blob/421e24923fd42a511140716eb4c1ef1099fa18d6/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md). Stock 4.2.4-1: the restored qube was reused and code ran as root in the target. Patched 4.2.4-2.u17rev: a fresh DispVM was used, the restored qube got 0 qubesd events, and the parallel shared-prefix, misconfigured-template, forced-collision and pre-start-cleanup runs passed. These runs used a release4.3 build of the patch; nothing ran against main's qubesd.

## Security rating: who reviewed what

Fable reviewed the code (mechanism, patch, regressions) and wrote: "I did not judge priority or the security rating of any item." Both earlier security reviews (EXP-U17-ver, EXP-U17-sec2) ran on google/gemini-4-neon. So no reviewer outside the Gemini family had judged the security rating. I did it here, on Claude Opus 5.5. I make no claim that Fable reviewed the security impact.

My conclusion: confirmed. The stock trace shows a qube restored from an untrusted backup with qvm-backup-restore --paranoid-mode running code as root in a different, pre-existing qube once qubesctl targets that qube. The restored qube also gets the target's Salt pillar. Paranoid mode exists to restore exactly such untrusted backups without trusting them, so this is an isolation break under the Qubes threat model. Fable confirmed the mechanism in source.

## Priority call

[sec:mid] (P: default). It isn't high because it needs two user actions: a paranoid-mode restore of a malicious backup, then a qubesctl run that targets the named qube. It isn't low because once both happen, the protection paranoid mode promises is gone, and the result is root in a qube the backup's author chose (for example vault) plus that qube's pillar. An attacker who prepared the backup knows the user's qube names.

## Spacing and duplicates

- QubesOS/qubes-mgmt-salt has 0 open PRs, and we have none there (open or closed). The only other queue item for this repo is EXP-U17-ver-01-qubes-mgmt-salt, the earlier held version of this same item; nothing spaced is queued. Spacing would not have blocked it, and as a security item it may go first.
- No other open PR or issue covers the reuse. Our #11358 is a different paranoid-restore problem in core-admin. #10171 (unman, a Fedora 42 disp-mgmt template failure) is a different problem.

## Matrix inbox (gate 4)

Read /tmp/opencode/completion-20261212/matrix/matrix-inbox.jsonl twice: at about 03:47Z, and again at 03:55:45Z right before filing this record. Both times it had 10 rows, the newest from 2026-12-13 00:25:23 UTC. 4 are from invisiblethingslab.com accounts, all @ben, on 2026-12-12 at 15:29Z and 17:58Z (each logged twice). None is after 2026-12-13 00:25 UTC, so there is no stop, pause or slow-down request. The inbox did not cause this hold.

## What would unblock it (brief for a revision lane)

1. Code (qubessalt/__init__.py on main):
   - Drop the retry loop. Build the name once from the existing prefix rule plus secrets.token_hex(4), and call add_new_vm once. A clash then fails with qubesd's "already exists" error, which is safe.
   - In the finally block, catch qubesadmin.exc.QubesVMNotFoundError by name instead of KeyError around the delete. Also make sure no cleanup error can replace the error that is already propagating; Fable suggests catching QubesVMError there too.
   - Keep the four property writes inside `try:` as now.
   - Consider two commits: first the cleanup change alone (do not hide the DispVM start error behind "No such domain", for #10243), then the fresh-DispVM change. Each is easier to review that way.
2. Commit message, per Fable: replace the "21-character prefix ... would receive" sentence with what actually happens: a second worker can reuse the first worker's DispVM, or fail on the existing name, depending on timing. Say that the cleanup now also ignores QubesVMNotFoundError, and why: after a failed start, qubesd has already removed the DispVM.
3. Live runs on Qubes OS 4.3.2 with the rebuilt RPM: the paranoid-restore before/after, the parallel shared-prefix run, the misconfigured template, and a real start failure (for example, the management DispVM's memory set above free memory). That last run should show the old package printing "No such domain: 'disp-mgmt-...'" and the new one printing the real start error, which is #10243's scenario. #10243 also shows a second symptom (retcode 126, "Request refused"); check whether it goes away too. Write "Fixes QubesOS/qubes-issues#10243" only if both do, otherwise "Related to".
4. PR body: name the three behavior changes above. Drop the unit-test line or say plainly that those are mock scripts in the proof folder and not part of the PR. Say that 4.3 is affected and how the patch applies there.
5. Review: a code review of the revised diff by a reviewer outside the Gemini family who didn't write it (Fable, or the next Opus 5.5 judge if the diff stays limited to the points above). The security rating above stands as long as the before-trace is unchanged.
6. Backport: no release4.3 PR. Offer the backport in a comment once main has it. On release4.3, qubesd doesn't remove a qube's log files, so per-run DispVMs leave log files behind in /var/log/qubes, /var/log/xen/console and /var/log/libvirt/libxl, and the maintainer should decide.
7. Companion issue: the PR carries the explanation (rule 7d). Open a qubes-issues ticket only if one is needed for tracking. Being [sec:mid], it would use the "Bug report (Markdown template)", not the Minor one.

## Follow-ups for the orchestrator (not this item)

- qubes-ansible's proxy strategy uses the same disp-mgmt-<name> lookup-then-reuse pattern (Fable: ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py lines 174-175 and 449-465 at 81a852b5). Nobody has analysed it; it needs its own lane.
- #10243 carries eol-4.2-candidate. If the revision lane reproduces it on 4.3.2, a one-line "Affects 4.3" comment there may be worth queuing.
