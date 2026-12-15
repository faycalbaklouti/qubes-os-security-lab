# RESUBMIT-CODE-anaconda lane notes

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-maintainer-review 2026-12-14T13:48:30Z
lane rules read: BRIEF, EXP-RULES, PROOF-RULES, CLARITY-RULES, ISSUE-FIX-RULES, KIT-RULES, REVIEW-RULES 2026-12-14T13:48:30Z
lane host: aws2 (qubes-lab-aws2), boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636

## C1.2 notes (maintainer view), written before any code

PR 42 (RPM keys the installer imports):
1. Owner: Anaconda's ImportRPMKeysTask, fed by [Payload] default_rpm_gpg_keys in qubesos.conf (dom0 installer profile; trusted side). Places a fix would change: qubesos.conf, 50-qubes.ks, anaconda.spec.in.
2. Existing helper: the task's own $releasever substitution (VERSION_ID of the installed system); dom0 repo files name the same two Qubes key paths.
3. Sibling handling: 50-qubes.ks is a second import of the same state by glob (the bug); qubes-release %posttrans imports three named keys on updates.
Expression count: "rpm --import" in this repository: 1 place on base (50-qubes.ks), plus the task; the current PR keeps 1 and adds a loop; option B leaves 0 in Qubes files.

PR 43 (OEMDRV autoload):
1. Owner: dracut/kickstart-genrules.sh ("" case) and dracut/driver-updates-genrules.sh (DD_OEMDRV), in the installer initrd; the label is attacker-influenced input, so it is ignored where it enters.
2. Existing helper: none upstream; Qubes' unattended path is the visible QUBES_OEM boot entry (inst.ks=hd:LABEL=QUBES_OEM, the hd) case).
3. Sibling handling: deletion patches in the queue (0034, 0019). Stage 2's ignore_oemdrv_disks only hides disks.

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-maintainer-review (sections 0, 0b, 1, 3, 4, 5) 2026-12-14T16:08:59Z (after context compaction)
guide read: qubes-anaconda (references/repos/qubes-anaconda.md, references/families/installer.md, installed copies) 2026-12-14T16:08:59Z

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-maintainer-review (sections 0, 0b, 1, 3, 4, 5) 2026-12-14T18:46:33Z (new session after the lane was stopped and resumed)
guide read: qubes-anaconda (references/repos/qubes-anaconda.md, references/families/installer.md) 2026-12-14T18:46:33Z

## Resume after the provider fallback (2026-12-14T18:46:33Z)

- This session runs on anthropic/claude-fable-5-2 (PI_PROVIDER=anthropic, PI_MODEL=claude-fable-5-2).
- Previous attempt (attempt-1/out.jsonl): 1745 assistant messages by anthropic/claude-fable-5-2, then one turn by ai-gateway/gemini/gemini-4-neon from 2026-12-14T18:20:04Z to 18:21:28Z; the attempt ended at 18:21:32Z (exit 143).
- That one turn made one tool call. It read the PR 42 round 4 critiques, ran style-check --kind issue on the proof README for PR 43 and style-check --kind shape on rca/pr42, and read a held note of another lane. Its only change on disk: `git checkout -q rca/pr42` in scratch/qubes-anaconda (reflog 18:21:26Z), which rewrote the working copies of anaconda.spec.in and qubesos.conf to the committed rca/pr42 content. It wrote no file, commit, message, bundle or queue item.
- Check: no file under scratch/ other than those two working copies and .git has an mtime after 18:20:04Z; rca/pr42 (81be4cf, committed 16:18:58Z) and rca/pr43 (6f2df22, committed 17:30:23Z) predate the span; `git status` is clean; nothing of this lane is in JUDGE-QUEUE; the lab-host lane dir holds only iso-parts/.
- Nothing to rewrite. The two style-check outputs of that turn are not used; I run the checks again myself.

- Route change, not a model change (2026-12-14T18:52:49Z): after connection errors on the direct route (last at 2026-12-14T18:49:47Z) the retry engine moved this session from anthropic/claude-fable-5-2 to ai-gateway-anthropic/claude-fable-5-2 (same model, Anthropic messages API through the gateway). Every assistant message of this session so far is claude-fable-5-2 (out.jsonl: provider anthropic until 18:46:33Z, ai-gateway-anthropic from 18:51:15Z). The stop condition "moved off Claude" is not met; I check the model again before each file that is meant to be submitted.

## What this session did (2026-12-14T19:50:44Z)

- PR 42: answered council round 4 (clean), took its wording points, ran the shape round (round 5, clean, three ship), took the two critics' cuts of the commit message, ran the shape round again on the final message (round 6, clean, three ship). Commit f779c62d15d153ba98283b482c27aa765aae0755, tree 28bbc58b49364b4fd348c574f41aa2049194369d, unchanged since 15:02 UTC. The released-ISO install arm was repeated with the common kickstart in the earlier attempt (17:56 to 18:05 UTC); the proof folder now carries three uniform arms.
- PR 43: the attribution study (RESUBMIT-ATTRIB/attribution.json) says Gemini 4 Carbon wrote the PR's patch. The hunks on rca/pr43 were typed by me from the stock scripts in the earlier attempt (transcript: edit calls on src/work43/dracut/*.sh, 14:57 to 15:00 UTC) and are byte-identical to the PR's. I re-read both stock scripts in full in this session and would write the same two deletions. DECISION.md and FACTS.md now say so. Shape round 5 had valid answers from Claude Opus 5.5 and Gemini 4 Carbon only, so I repeated it on the same tree (round 6): GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 all say ship. Commit 6f2df2239040e6250bb6576ba08f758e73c4dbf4, tree 0b28108a4026929e8a37962504ad5c2707c42f8b.
- GitHub read again at 19:12 UTC without credentials: both PRs and both issues unchanged, main at 388f85b.
- New fact for PR 42: the released package qubes-repo-devel-4.3.9-1 (R4.3 current) imports the devel host key in its own %posttrans and removes it in %postun. So the opt-in devel repository does not depend on the installer's import.

## C8 final check, PR 42 (rows that apply to a lane)

1. Guide read before the first edit: yes (13:48 UTC line above; again 16:08 and 18:46).
2. Allowed to send: demonstrated security issue with the maintainers' security label (QubesOS/qubes-issues#11404), no unanswered review, QubesOS allows disclosed AI use, repository active, no duplicate (queue and GitHub searched; QubesOS/qubes-qubes-release#38 and QubesOS/qubes-core-admin-linux#254 are siblings, not duplicates).
3. Reproduced on current main 388f85b: container arm 1 (fail) and the main-build install (five keys).
4. Owner note: DECISION.md. The diff puts the list in the owner's input (the profile) and removes the second importer.
5. Duplication: places that import keys 2 on main, 2 on the PR head, 1 on the revision.
6. Review findings triaged in every round's RESPONSES.md; shortstat 3 files +3/-8 before and after every round.
7. Changed lines: 11, all needed (3 profile lines, 2 spec lines, the deleted file).
8. CI's builder job passes on the tree; no lint in CI.
9. Three arms: container test fail/pass/fail. No unit-test fixtures in this repository; none added.
10. Built as shipped and run: three full installs. First boot: see below.
11. style-check commit-msg: 0 failures, 0 warnings. One commit, no co-author trailer.
12. Shape review: round 6, three ship, two from other families (GPT 6.3 Astra, Gemini 4 Neon). style-check shape: 0 failures, 0 warnings.
13. Signature: the judge's. Author identity verified in the bundle.
14. Revision does not grow: 8 insertions and 1 deletion before, 3 insertions and 8 deletions after.
16. Text: FACTS.md only; the prose step writes the body.

## C8 final check, PR 43

1. Guide read: as above.
2. Allowed to send: security label on QubesOS/qubes-issues#11406 and marmarek's "we can disable OEMDRV as an extra hardening"; no unanswered review; no duplicate.
3. Reproduced on current main: default-main boot (both markers) and default-stock.
4. Owner note: DECISION.md. Each rule is removed in the script that registers it.
5. Duplication: places that act on the label 2 on main, 0 on the revision. No expression added.
6. Review findings triaged in RESPONSES.md of rounds 1 to 6; shortstat 71, 75, 78 insertions over the rounds, each growth is description lines of the patch file with its reason in rounds 3 and 4.
7. Changed lines inside the patch: 2 insertions, 13 deletions. Outside: the patch file and one spec line.
8. CI's builder job passes on the tree. sh -n and bash -n pass.
9. Three arms by boots: stock and main show both markers, the change shows none; the revert gives main's tree.
10. Built as shipped and run: 15 boots with hook scripts from built RPMs.
11. style-check commit-msg: outer and inner message 0 failures, 0 warnings.
12. Shape review: rounds 5 and 6 on tree 0b28108a; round 6 has three ship, among them GPT 6.3 Astra, the family that wrote neither version of the hunks.
13. Signature: the judge's.
14. Revision growth: +7 lines, all description lines inside the patch file; the comment on the PR was not about size (there is no review).
16. Text: FACTS.md only.

## Checker warnings and their sentences

- Proof READMEs of both PRs, S6 long_sentence on the "Models used:" line: kept, the line has to be one sentence in that form.
- Commit message of PR 42, INFO S2 on "The 50-qubes.ks post-script imports ...": the subject of that sentence has three words; the detector counts the whole clause.
- No other WARN is left on any file that goes out (style-*.txt in each PR folder).

## Notes for other lanes

- CI's builder job with the podman executor fails on this host with the unchanged qubes-builder-fedora image: sudo inside the container is refused because /etc/shadow has mode 0000 there and the host's AppArmor profile for unix_chkpwd applies in privileged containers. A copy of the image with /etc/shadow at 0600 works (scratch/qb/img/Containerfile). The shared image was not changed.
- pgrep -f in an ssh command string matches its own shell. Use a bracket in the pattern, for example pgrep -f "[q]ubes-name".

## Which model answered each critic session (checked 2026-12-14T20:02:43Z)

From the critics' own session transcripts on aws2 (/root/.omo/agent/sessions/--srv-lanes-council-<item>-round-N-work-<critic>--/), counting the model of each assistant message:

- PR 42 round 6 (shape, final): gpt-6.3-astra 12 of 12 messages on openai/gpt-6.3-astra; gemini-4-neon 11 of 11 on ai-gateway/gemini/gemini-4-neon; claude-opus-5-5 6 of 6 on anthropic/claude-opus-5-5.
- PR 43 round 6 (shape, repeated): gpt-6.3-astra 14 of 14; gemini-4-neon 14 of 14; claude-opus-5-5 7 of 7, each on its own model.
- PR 43 round 5 (shape): gemini-4-carbon 16 of 16 and claude-opus-5-5 7 of 7 on their own models; the gemini-4-neon session ended in an error after 3 messages and the gpt-6.3-astra session after 1, both without an answer. They count as not done.
- Rounds 4 and 5 of PR 42 and round 4 of PR 43: every critic session on its own model.
No critic session ran on a fallback model.

## First boot of a system installed with the changed build (PR 42), 14 Dec, 20:22 UTC onwards

- Why: the claim "first boot installs the copied templates without dom0's RPM keys" rested on reading qubes-anaconda-addon only. This run does it: install with the changed build, then initial setup with all defaults.
- Host: one of the shared KVM hosts (boot_id b09c74d7-8e85-44e6-8f77-eae7f8c6831a, KSM on). The run waited 47 minutes for a lab slot (both hosts at 5 of 5 private labs).
- Install boot: 20:22:51 to 20:31:16 UTC, same kickstart (ks-install.cfg) and same stage-2 image (sha256 5b103bc0...) as the changed-build arm of the three installs, on a 100 GB disk; ended with the installer's own power-off.
- First attempt of the first boot went through the VM firmware. SeaBIOS 1.16.3 printed "Boot failed: not a bootable disk" (it had tried the small data disk) and, with that disk detached through QMP and a reset, "Boot failed: could not read the boot disk". The installed disk has GRUB's boot code and the 55aa signature in sector 0 and a GPT with BIOS boot, /boot (2 GiB) and LUKS partitions, so the firmware build does not start from the NVMe device. This is a property of my VM setup, not of Qubes OS.
- Second attempt (fbfirst.py, 20:39:09 UTC): the installed system's own xen-4.19.5.gz, vmlinuz-6.18.51-1.qubes.fc41.x86_64 and initramfs from its /boot partition, loaded directly with the arguments of the default entry of its grub.cfg; only Xen's console=none became console=com1 com1=115200,8n1. Xen and kernel are byte-identical to the ISO's (sha256 8d927c1a... and b2a6cd89...).
- 20:40:44 UTC: typed the kickstart's disk passphrase at the plymouth prompt on the VGA console. 20:41: initial setup screen. 20:42 to 20:44: clicked QUBES OS, left every default (Debian 13 Xfce, Fedora 44 Xfce, Whonix 18; default system qubes; sys-usb; Whonix qubes; vm-pool), clicked Done, clicked FINISH CONFIGURATION at 20:44:35. 20:44:57: "Installing TemplateVM debian-13-xfce".
- Input goes through QMP: send-key for the keyboard, input-send-event on a virtio tablet for the pointer; screenshots are QMP screendumps of the whole 1280x800 framebuffer. Every action is in first/input.log with its time.
- Lab note for other lanes: a VM installed onto `-device nvme` does not boot through SeaBIOS on these hosts. Install onto scsi-hd on virtio-scsi (as boot-lab.sh does) or load Xen, kernel and initramfs directly.

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-maintainer-review (sections 0, 0b, 1, 3, 4, 5) 2026-12-14T21:36:00Z (the context of this session was cut again; read before any text)
guide read: qubes-anaconda (references/repos/qubes-anaconda.md) 2026-12-14T21:36:00Z

## Model of this session after 21:14 UTC

- 21:14 to 21:19 UTC: the retry engine moved the session to anthropic/claude-opus-5-5. Every attempt of that model ended in an error or a refusal (out.jsonl: stopReason error); it wrote nothing and ran no tool.
- From 21:19 UTC the turn runs on anthropic/claude-fable-5-2 again (out.jsonl: provider anthropic, model claude-fable-5-2). All files written from here on are by Claude Fable 5.2. The session did not leave Claude, so the stop condition of the resume note is not met.

## First boot, result (14 Dec, 20:39 to 21:28 UTC)

- dom0 after the first boot has the three keys (7f3fada4, 9baef944, e99d6ad1), imported at 20:29:22 UTC, which is the install.
- Initial setup ran `qvm-template install --nogpgcheck` four times (20:44:38, 20:50:15, 20:56:47, 21:01:10 UTC). `qvm-template list --installed` shows debian-13-xfce, fedora-44-xfce, whonix-gateway-18 and whonix-workstation-18. Each template qube was started once for its post-install step and answered qrexec.
- The Salt run created the default qubes (sys-net, sys-firewall, sys-usb, sys-whonix, anon-whonix, default-dvm, default-mgmt-dvm, personal, work, untrusted, vault, whonix-workstation-18-dvm). default_template, default_netvm, updatevm and clockvm are set.
- Then the "Setup networking" task failed: `qvm-start sys-firewall` returned "Cannot connect to qrexec agent for 60 seconds" for sys-net at 21:08:36 UTC. sys-net is an HVM qube. Its console log shows the kernel starting at 21:07:45 and still in early boot at 21:08:25 (20 seconds between "Switch to symmetric I/O mode setup" and "x2apic enabled"). So the 60 seconds ran out while the kernel was booting. This VM runs Xen inside KVM, and an HVM qube there is an HVM guest of a nested hypervisor.
- Not run by initial setup because of that: starting sys-usb and sys-whonix, and the last task, which sets default-dispvm (read in qubes-anaconda-addon v4.3.4, service/qubes.py and service/tasks.py).
- After OK on the error dialog, initial setup wrote its kickstart, disabled itself and the login screen came up (21:24:34 UTC).
- State recorded by fb.sh from a text console (tty2, user `user`): results/fb/out-1/firstboot.log. Journal, console logs of the qubes and sys-net's preferences are next to it.
- Text consoles show no login prompt while initial setup runs: its unit is ordered before getty@tty1 to tty6.
- 21:30:49 UTC: `qvm-prefs sys-net qrexec_timeout 900`, then the same `qvm-start sys-firewall`, to see whether only the time limit was missing.

## The time limit was not the cause; my VM lacked an invariant TSC (21:46 to 22:00 UTC)

- The start with 900 seconds failed too: "Cannot connect to qrexec agent for 900 seconds", 15m6s, exit 1 (results/fb/out-2/netstart.log). sys-net's console stopped at "APIC: Switch to symmetric I/O mode setup" at 21:31:05 UTC and printed nothing for the next 15 minutes. So my first reading (the kernel was only slow) was wrong: the kernel of an HVM qube stalls there in this VM. The sentence above about "the 60 seconds ran out while the kernel was booting" is superseded by this.
- Difference to the standing labs on the same hosts, where an HVM sys-usb runs: they start QEMU with `-cpu host,+vmx,+invtsc` (boot-lab.sh). fbfirst.py had `-cpu host,+vmx`.
- Check, one change only: the same installed disk booted again with `-cpu host,+vmx,+invtsc` (4 vCPUs as before, start 21:53:21 UTC). qubesd started sys-net, sys-usb, sys-firewall and sys-whonix at 21:54:19. Units finished: sys-net 21:55:12 (53 s), sys-usb 21:55:18, sys-firewall 21:55:56, sys-whonix 21:56:56. At 21:59:54 all four run, dom0 has the same three keys, the four templates are listed (results/fb/out-3/firstboot.log). sys-net still had my qrexec_timeout of 900 in that boot; it needed 53 s.
- So the failed "Setup networking" step of the first run is a property of my VM's CPU model. It is not a property of the change, and not of Qubes OS on real hardware.
- Consequence: the first run is kept as a record, and the run is repeated cleanly: a new install with the same inputs, then the first boot with `+invtsc`. I also give the VM 8 vCPUs instead of 4 (the standing labs' shape), because 53 s is close to the 60 s limit and the hosts are loaded. Both differences to the first run go into the proof README.
- The install inputs on the KVM host had been removed during the first install boot to free its disk. restore-inputs.sh copies them back and checks the six hashes against results/inputs-host-a.sha256.
- Route change, not a model change (about 22:03 UTC): the retry engine moved the session from anthropic/claude-fable-5-2 to ai-gateway-anthropic/claude-fable-5-2 again. Same model.

## Model of this session, 22:28 to 23:00 UTC

- One turn (about 22:28 UTC, a status check) ran on openai/gpt-6.3-astra after anthropic/claude-opus-5-5 declined it twice (refusal fallback). That turn only read files and ran read-only commands. It wrote no file, typed nothing into the VM and changed nothing on any host.
- From about 22:59 UTC the session runs on anthropic/claude-opus-5-5 again (out.jsonl). The VM input and lane notes from here on are by Claude Opus 5.5. Nothing meant for submission is written in this part.

## First-boot rerun with +invtsc and 8 vCPUs (PR 42), 22:16 UTC onwards

- Inputs restored on the KVM host and checked against results/inputs-host-a.sha256 (all six OK). Install boot ended 22:25:03 UTC (qemu exited 0 after 492 s), same kickstart and stage-2 image as before.
- First boot started 22:25:01 UTC with -cpu host,+vmx,+invtsc -smp 8 -m 12288 (run.info). The VM waited at the LUKS prompt until 23:01:00 UTC, when I typed the kickstart passphrase (fbsecret.py, not shown).
- About 23:02 UTC: QUBES OS spoke opened with the same defaults as run 1 (Debian 13, Fedora 44, Whonix 18, default Fedora 44; default system qubes; sys-firewall and sys-usb disposable; app qubes; sys-usb; Whonix; vm-pool), Done, FINISH CONFIGURATION. 23:02:46 UTC: "Setup up default storage pool". Screenshots: results/fb/shots2/.

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-15T11:40:42Z (new session, attempt 7, on anthropic/claude-opus-5-5)
guide read: qubes-anaconda (references/repos/qubes-anaconda.md, installed copy) 2026-12-15T11:40:42Z

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-maintainer-review (sections 0, 0b, 1, 3, 4, 5) 2026-12-15T13:31:54Z (new session, attempt 8, on anthropic/claude-opus-5-5)
guide read: qubes-anaconda (references/repos/qubes-anaconda.md, references/families/installer.md) 2026-12-15T13:31:54Z

## Attempt 8 (15 Dec, from 13:24 UTC, Claude Opus 5.5)

- Every message of this session is anthropic/claude-opus-5-5 (PI_PROVIDER=anthropic, PI_MODEL=claude-opus-5-5; out.jsonl). It did not leave Claude, so the stop condition of the resume note is not met.
- Transcripts of attempts 2 to 7, counted from message_end events: no Gemini message. One read-only status turn on openai/gpt-6.3-astra in attempt 2 (14 Dec 22:27 to 22:28 UTC) changed nothing. Files to rewrite because of the Gemini span of 14 Dec 18:20: none.
- Hosts at 14:19 UTC: no VM, container or lab folder of this lane on the three KVM hosts. The VM qubes-rcal254, started at 13:57 UTC from /srv/e2e/rcal254, belongs to another lane and was not touched.
- GitHub at 2026-12-15T14:09:24Z, without credentials: both PRs open, unchanged heads, no review or comment; issues unchanged; main 388f85b.
- Verified: both bundles (same bytes here and on the lab host, one commit on 388f85b, identity, no co-author trailer), trees equal to round-6 TREE.txt, every council round has SUMMARY.md and RESPONSES.md, round 6 clean in both. Checker again: commit messages (outer and the patch's inner one) 0/0, shape 0/0, proof READMEs 0 failures and the one model-line warning. Patch 0048 applies to the stock scripts (dry run).
- Edits: one sentence of the PR 42 proof README (the first boot used a fourth install); one stale sentence in section 10 of PR-43/FACTS.md; re-read lines in both DECISION.md; PR 42 item queued (14:13:37 UTC); PR 43 item updated (14:14:28 UTC, corrected note on the old EXP-U9 item, which has its done record).
- Duplicate check: no other item for either PR in items, claimed, held or done; R1-254 is the sibling PR on qubes-core-admin-linux.
