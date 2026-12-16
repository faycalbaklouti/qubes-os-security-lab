# RESUBMIT-V3-app-linux-split-ssh: lane notes

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T04:30Z
guide read: qubes-app-linux-split-ssh 2026-12-16T04:30Z (qubes-code-quality/references/repos/qubes-app-linux-split-ssh.md)
model: Claude Opus 5.5 (PI_MODEL=claude-opus-5-5, provider anthropic; lane.conf `anthropic/claude-opus-5-5 high`). Fable 5.2 access is constrained; everything this lane writes is Opus 5.5's.

## State read 2026-12-16 04:3x UTC

- PR QubesOS/qubes-app-linux-split-ssh#3: open, head `selinux-option-files` = `b17a6d9a2db27edecdd5b4801ae63ccee47fce07`, base `main` = `b7082e9c22cffe763833c6125bdcd1c89332e749`, one commit, `src/start-agent` +3 -4, no test. Snapshot taken 2026-12-16T04:07:35Z.
- One comment, DemiMarie, 14 Dec 17:23 UTC: "Can you treat “file exists but cannot be read” as an error?  That’s extremely easy in Python." No review. On the issue (QubesOS/qubes-issues#11396), 17:24 UTC: "I think this is both an SELinux labeling but and an error-handling bug."
- Earlier rework: lane RESUBMIT-CODE-app-linux-split-ssh-w2 (15 Dec), commit 527089fb, tree d63c4ac4, never queued (no item in JUDGE-QUEUE items, claimed, held or done). It ran on the host the `aws4` alias points to (its NOTES.md, line 22). Its transcript is not on aws2 (`/srv/lanes/RESUBMIT-CODE-app-linux-split-ssh-w2` doesn't exist), and `ssh aws4` times out (04:31 and 04:35 UTC). So its code counts as unverified, and this lane writes every changed line again (brief: "code whose transcript is missing, is written again in this lane").
- Kind: SEC-KIND-XFAM confirmed `[sec:mid]` for the PR and the issue. Its retitle items are held because the old proof page (tracker `9b40a2fe`) says "Not a qube-isolation break".
- Attribution (RESUBMIT-ATTRIB/attribution.json[171]): finding unknown, verification Claude Opus 5.5 (K4), patch unknown (original commit), review unknown, text Claude Opus 5.5 (CL-other edit) and unknown (original).

## Shell semantics (dash 0.5.12, run as uid 65534; tmp/sem)

| option file | main (`-r`) | new (`-L \|\| -e`) |
|---|---|---|
| missing | no options | no options |
| readable | options | options |
| mode 000 | skipped silently, key loaded | `cat: ...: Permission denied`, script stops |
| dangling link | skipped silently | `cat: ...: No such file or directory`, script stops |
| link to readable file | options | options |
| directory | `cat` error, script stops (already on main) | same |

## Lab capacity

- 04:33 UTC: aws3 and aws4 time out on ssh; e2e1 `CAPACITY WAIT` (private_labs=1/1, load 8.6/6). Shared dom0s are up, but `qubes.tests.run` needs qubesd stopped, so they are not used for it. Monitor mon_5PC9YM7Z9BRMXK9X re-checks every 10 minutes.

## Private lab
- 2026-12-16T04:44:26Z: e2e1 said CAPACITY OK (private_labs=0/1). Booted private lab lab-rv3ssh on e2e1 (/srv/e2e/lab-rv3ssh, 4 vCPU, 12288 MiB, overlay on base-20261212.qcow2; KSM on on the host, mem-merge=on, not inside dom0). To remove: systemctl poweroff in its dom0 (or kill $(cat /srv/e2e/lab-rv3ssh/vm/qemu.pid)), then rm -rf /srv/e2e/lab-rv3ssh.
- 04:47 UTC: dom0 of lab-rv3ssh reached over ssh (alias rv3ssh-dom0 through dom0-ssh-proxy.sh lab-rv3ssh; the lane key was added to /root/.ssh/authorized_keys over hvc1). dom0 boot_id 74fcff74-1fce-493a-b555-1a9074ccaa7b, Qubes release 4.3.2, qubes-core-dom0-4.3.53-1.fc41, dom0 KSM run=0 (host KSM on, not a timing test).
- 04:49:42 UTC: proof-v3.sh started in dom0 as unit splitssh-proof-v3; monitor mon_TMVQ571FS24P5XP1 reports PROGRESS.

## Builds (aws2, podman, build.sh from the w2 proof, repository spec and debian/ files)
- fix = cc44824fef4d (commit 1), tests = 541cc52ebb4a (commit 2), both rc=0; SHA256SUMS in tmp/proof/pkgs. Shipped 1.1.0: fc44 rpm from yum.qubes-os.org r4.3 current (rpm -K in the template), deb from deb.qubes-os.org r4.3 (SHA256 7efa29f7... matches the trixie Packages index). current-testing has nothing newer than 1.1.0; security-testing has no split-ssh package.

## Policy check (source level, not live; Fedora 44 container, selinux-policy-targeted-44.13-1.fc44, 04:50 UTC)
- init_t on ssh_home_t: file { getattr relabelfrom relabelto }, lnk_file { getattr relabelfrom relabelto }, no read. type_transition init_t bin_t:process unconfined_service_t; none for lib_t; unconfined_service_t may read ssh_home_t files; no entrypoint on lib_t. matchpathcon: /usr/lib/split-ssh/start-agent lib_t, /usr/libexec/split-ssh/start-agent bin_t, ~/.ssh/... ssh_home_t.

## Duplication and size (C3.7, C3.1)
- poll loop (for ... vm.run ... sleep 0.5): 1 place on base (wait_for_socket), 1 on head (wait_for, which wait_for_socket calls).
- [ -r "${key}.ssh-add-option" ]: 2 on base, 0 on head. [ -L ... ] || [ -e ... ]: 0 on base, 2 on head.
- shortstat vs main: PR head 1 file +3 -4; council round 1 draft 3 files +80 -6; after round 2 3 files +82 -6 (src 2 files +2 -2). 4 changed non-test lines, 57 test code lines.
- style-check shape WARN old-tests (4 lines removed from tests.py): the poll loop of wait_for_socket() moved into wait_for(); no assertion removed.

## Run interruption (05:4x UTC)
- The first test arm (Fedora, shipped 1.1.0) failed every test in setUp with "Cannot connect to 'test-inst-vault' qrexec agent for 120 seconds": the test qubes took the templates' qrexec_timeout (120 s), and the nested Fedora vault started its qrexec agent at about 118 s (guest console: "Started qubes-qrexec-agent.service" at 118.37 s) with the e2e1 host at load 7 of 8. Lab-only fix: qvm-prefs <template> qrexec_timeout 600 on both templates; the aborted log is kept as logs/aborted-tests-fedora-44-xfce-1-stock-qrexec120.log. Resumed with proof-v3-resume.sh from that arm (unit splitssh-proof-v3r).
- 05:39 UTC: the js kernel of this session was restarted while idle (globals lost); the lab run was not affected.
- 05:42 UTC: the first resume failed too: the killed run had left /var/lib/qubes/qubes-test.xml and the test-inst-* volumes and domains, so every setUp of the resumed Fedora arm failed in remove_test_vms() (qubesdb.Error 2). Destroyed test-inst-vault and test-inst-client, removed the 9 vm-test-inst-* volumes (no other volumes touched), kept the stale XML as logs/leftover-qubes-test.xml and both bad logs as logs/aborted-leftover-*. Resumed again at 05:42:57 UTC (unit splitssh-proof-v3s). Lesson: kill only the runner's python, never with a pattern that matches the ssh command line, and clean qubes-test.xml after any kill.
- 06:19 UTC: the real cause of the 120 s limit: the lab image carries the openQA test stub /usr/local/lib/python3.13/site-packages/qubesteststub/__init__.py (no package owns it; entry point qubes.ext qubesteststub:DefaultPV), whose line 140 sets QubesVM.qrexec_timeout._default = 120 for every test run, so the templates' 600 is ignored. Changed it to 600 in this private lab only (logs/stub.diff, original kept as /root/proof/qubesteststub-init.py.orig), removed the leftovers again (test-inst volumes, qubes-test.xml, a stale 10-test.policy with "qubes.SshAgent * test-inst-client test-inst-vault allow"), restarted at the first test arm (unit splitssh-proof-v3t). This is a lab setting, not a finding; the proof says so.
- 06:5x UTC: with the stub fixed, test_000..020 pass on shipped 1.1.0 (Fedora), but each test takes 6-10 minutes (two Fedora qubes boot per test; e2e1 load about 7 of 8 with lab2 and lab3 busy). The full plan would take about 9 h, so it was shortened (switch.sh, then proof-v3-rest.sh): the full Fedora suite on 1.1.0 finishes as started; then the 3 new tests on Debian 1.1.0; the Fedora client scenario with error steps on 1.1.0; the fix commit's own 8-test suite on Debian; the tests commit's full 11-test suite on Fedora and Debian; the Fedora client scenario with error steps on the fix. Dropped: the revert arm (it would install the shipped 1.1.0 package again, the same package as arm 1), the fix-commit suite on Fedora, the Debian scenarios.
- 08:58 UTC: arm 1, Fedora 44 enforcing, shipped 1.1.0, full suite with the tests commit's dom0 test package: "Ran 11 tests in 9538.721s", "FAILED (failures=3)": the 8 existing tests pass; test_080 "the agent signed without confirmation", test_090 "reload ignored: install -m 000 /dev/null", test_100 "the agent service did not fail on the option file".
- switch.sh never fired (its grep pattern wanted a space before run-tests.sh, the log line has /scripts/run-tests.sh); switched by hand at 08:59:29 UTC after the old driver had started the Debian full suite on 1.1.0 (that partial log is kept as aborted-switch-*).

## Council cap (09:0x UTC)
- council.py refused round 4: "COUNCIL-ROUND-CAP RESUBMIT-V3-app-linux-split-ssh-PR-3 round 4: no critics run; councils stop after round 3. Hold the item for the orchestrator with the open points of the last round in SUMMARY.md and STATUS." Rounds used: 1 plan, 2 patch, 3 patch. Round 3's only blocking point is the live run of the revised series, which is running now. So no shape round on tree e519a7d4 could be run in this lane, and the item is not queued: it is held for the orchestrator. Running the shape round under another item id would get around the cap, so it isn't done.

## Recovery after the outage (16 Dec, 17:05-17:55 UTC)
- skills loaded: qubes-description-quality, qubes-submission-council (shape/prose/reply sections) 2026-12-16T17:12Z; qubes-code-quality was loaded in the earlier run, and this run edited no repository file.
- e2e1 and its lab were lost in the 15:00Z outage. perf3bm's Fedora fix-commit try errored in tearDown because the host has no default net qube; I stopped the runner and the driver restored everything (17:11:50Z). perf2bm Debian fix-commit run under LOCK with a throwaway net qube named only in qubes-class-test.xml: Ran 8 tests in 333.993s, OK; host qubes.xml hash unchanged; restored 17:31:03Z.
- Shape round (granted, -PR-3-shape round 1): ship, tree e519a7d4. Reply round and prose round: clean. Queue item written 17:4x UTC.
- Monitors started this run: mon_EQ5605W69QCFPZNE, mon_71DKWAHEKK6GWDG8 (killed), mon_CWSHBT3JZZTT0YJ9 (exited).
