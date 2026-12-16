# PLAN (EXP-U45-01-FABLE-A2): the qubes-ansible proxy reuses an existing `disp-mgmt-<target>` qube

Author: anthropic/claude-opus-5-5 (writer gate: Fable 5.2 unavailable). This lane continues EXP-U45-01-FABLE, whose runner became unreachable. Its PLAN.md, FACTS.md and council rounds 1 to 6 (item EXP-U45-01-FABLE) stand. This plan covers only what changes.

## State taken over

- Patch: one commit on upstream main 81a852b, tree 556e3130. The round 5 shape review (three critics) said ship. I rebuilt the commit from the exported patch and got the same tree. No code change is planned.
- Text: round 6 judged a draft and raised 9 blocking points. All were answered in its RESPONSES.md but never applied, so the PR body on disk predates them.
- Lost: every end-to-end and test log, which stayed on the unreachable hosts. The PR may only claim what a log in the new proof folder shows, so the proof runs again.

## Decisions to check

1. Text structure. marmarek asked on 15 Dec, and skill D2.6 now requires, that the visible text carry only the what and why: what breaks, the security grounds, cause and fix, the qube-name change and the one limitation. Testing goes into a bold `Testing and verification` spoiler. Below it comes one plain fold per run, then the trailer lines. Options: (a) as above; (b) keep a short verification paragraph visible. Preference: (a), his explicit request.
2. Commit message: sentence 1 becomes "The qubes_proxy strategy in dom0 uses ...", the same change round 6 (point B1) made in the PR text. From a management qube, the policy helper grants rules only to qubes created by that management qube. The tree doesn't change, so no new shape round.
3. Comment on qubes-issues#11412. Options: (a) none, because the `Related to` line puts the PR on that issue's timeline and a comment would answer no open question (the round 1 decision); (b) one sentence linking the PR, which the verifier left to a judge. Recommendation: (a).
4. Failed-start limitation: keep one visible sentence. On qubesd 4.3.53, a disposable that fails to start stays halted, because `DispVM.start()` calls `cleanup()`, which skips an `auto_cleanup` disposable that never ran. qubesd 4.3.55 deletes it (core-admin 3b2dcc1b, in v4.3.55). With this branch, each failed start on 4.3.53 leaves one halted `disp-mgmt-<target>-<hex>`. On main, the next run started the halted `disp-mgmt-<target>` again. The new run checks 4.3.53 live; 4.3.55 rests on the source diff only.

## End-to-end proof, again on bare metal

- Host: a KSM-free bare-metal Qubes OS 4.3.2 (Xen 4.19.6, qubes-core-dom0 4.3.53, qubes-core-admin-client 4.3.36). It is shared, so every dom0 change happens under its lock, is logged and is undone, with `rpm -qa` equal to the baseline at the end.
- Packages, brought in because the host gives qubes no network: for dom0, ansible and pytest from Fedora 41; qubes-ansible 1.4.3 and, for the template, qubes-ansible-vm 1.4.3 as shipped in R4.3 current, with signatures checked by rpm; RPMs of main and of the branch built from `rpm_spec/qubes-ansible-host.spec.in` in a Fedora 41 container. Release suffixes `.main` and `.fix` keep the three packages apart.
- Qubes, named per lane on the host and mapped to role names in the published logs:
  - `work`, the target;
  - `mgmt-dvm`, a disposable template on a clone of fedora-44-xfce with qubes-ansible-vm;
  - `disp-mgmt-work`, made as an AppVM on the same template, backed up with `qvm-backup`, removed, then restored with `qvm-backup-restore --paranoid-mode`.
- The backup's own content stays benign. Its private volume carries a `qubes.AnsibleVM` in `/usr/local/etc/qubes-rpc` that only appends a line to a file in that same qube and then runs the template's service.
- Observed in each run: which qube the play banner names; whether the restored qube started; dom0's qrexec log lines for `qubes.VMRootShell` into `work`; the output of a task `id -u` in `work`; whether the backup's service added a line; leftover `disp-mgmt-*` qubes and policy lines.
- Arms: 1.4.3 as shipped, the branch, and main. Main is the branch reverted, with the same tree.
- Must keep working: a second run of the same play, a 31-character target name (which gives a 31-character disposable name), no qube or policy line left after each run, and a normal play with no restored qube present.
- Tests: the two new tests with 1.4.3, main and the branch; `tests/qubes/test_proxy.py` on main and on the branch; black as CI runs it. The suites need a management disposable template with qubes-ansible-vm, so `management_dispvm`, which is unset on that host, is set to the lane's `mgmt-dvm` during the test runs only and reset afterwards.
- Not run: the strategy from a management qube, and qubesd 4.3.55 live.

## Texts and queue

PR title `proxy: always create a new management DispVM [sec:mid]`. The body is rewritten from an updated FACTS.md after the run, and the commit message changes as in point 2. Prose rounds then run until clean. Queue item `EXP-U45-01-FABLE-A2` (new-pr) supersedes the finder's held item `EXP-U45-qubes-ansible-unique-mgmt-dispvm-pr`.

## Decision (after round 1)

All three critics chose 1(a) and 3(a) and kept tree 556e3130. Changes to the plan, with every point answered in council/round-1/RESPONSES.md:

- Point 2: sentence 1 of the commit message stays general, because the lookup runs for every caller. The dom0 scope moves to sentence 2 (when the rules are granted). "That qube" stays the referent throughout, the consequence names dom0 and the target outside the backup, and the body says "disposable".
- Proof: the backup's service stays benign. In its own qube it logs the dummy inventory value it finds in the archive and the output of `id -u`, run in the target through the root-shell rule the proxy granted; then it runs the template's service. No file in the target changes. The arms run in this order: 1.4.3 as shipped, main, the fix, then main again after the revert. Both the end-to-end run and the two new tests use that order, and each arm logs the package NVR and the sha256 of the imported file.
- Added runs: a failed start on qubesd 4.3.53 with the fix, and one normal play from a management qube set up as `ci/install_mgmtvm.sh` does, on main and on the fix.
- Not run and not claimed: the CLI suites (one test detaches a dom0 PCI device) and qubesd 4.3.55, which is a source check only.
- Host: one lock for the whole session; `rpm -Va` and `rpm -qa` equal to the baseline at the end; `/etc/ansible` and the policy files, including `include/`, back to the baseline; `management_dispvm` reset by a trap.
- Facts: FACTS.md is rewritten with a T tier. Only the what and why, the grounds with one clause of what was shown, and the one limitation stay visible.

## Decision (after round 2, 16 Dec, anthropic/claude-opus-5-5)

- The end-to-end run finished on 15 Dec (four arms, normal use, management qube on main and the branch, failed start on qubesd 4.3.53, both test sets) and the host is back at its baseline. FACTS.md was rewritten from its logs; every round-2 point is answered in COUNCIL/EXP-U45-01-FABLE-A2/round-2/RESPONSES.md.
- Two commits instead of one (15 Dec rule, tests in their own commit): fix 8d17fe85 (tree 4fe7da51) then tests f3a16209 (tree 556e3130, the round-5 shape tree, unchanged). The fix commit keeps main's tests, whose 16 tests passed with the branch's qubes_proxy.py, so each commit passes alone.
- QubesOS/qubes-mgmt-salt#50 keeps the fixed name and fails when it is taken; the text no longer says "same scheme". It gives the reason for the random suffix instead: a leftover disposable, such as one that failed to start, doesn't block later runs.
- The first management-qube runs failed while adding the rules (root-owned policy file left by the dom0 runs as root): main left its disposable running, the branch removed its own. That live result now backs the cleanup claim next to the in-process test. The root-owned file itself is a separate, non-security observation for a tracker note, not this PR.
- Round 3 is the last round (prose, cut and reader test) on the title, the body and both commit messages; no comment on qubes-issues#11412 (round-1 decision 3a).
