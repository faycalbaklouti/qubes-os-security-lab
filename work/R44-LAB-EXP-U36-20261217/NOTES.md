# R44-LAB-EXP-U36-20261217 notes (working file, newest last)

skills loaded: qubes-submission-council, qubes-description-quality, clear-human-communication, qubes-code-quality (sections 0-5) 2026-12-17T14:50Z
model: anthropic/claude-opus-5-5 (PI_MODEL of this session; Fable unavailable at start, family.note)

- 14:38 lab host aws: 32 vCPU, 123 GiB RAM (113 GiB available), 405 GB free, nested KVM Y, KSM run=0; no 4.3.2 lab VM
  running there (/srv/qubes-lab/vm absent). aws3 and aws4: SSH connection timed out at 14:39.
- 14:45 capacity: "CAPACITY OK host=ip-10-77-1-179 private_labs=1/5 load=7.10/24 mem_avail=97G need=20G" (tracker
  ops/tools/lab-capacity.sh). PERF-855-BEN runs its own R4.4 install there (qubes-p855-install, 12 vCPU, 16 GiB).
- Newest devel ISO on qubes.notset.fr/iso-testing: Qubes-devel.202612061907 (same build as EXP-U34's lab).
- Threads checked 14:47 (GitHub snapshot of 10:10Z): QubesOS/qubes-issues#11418 no comments; QubesOS/qubes-core-admin#1041
  last entry our reply of 15 Dec 23:06Z to ben-grande's review. Nothing new; nothing to answer in this lane.
- 14:53 ISO verified in /srv/e2e/u36v/iso (copy of PERF-855-BEN's download): GOODSIG/VALIDSIG
  9B7E61D3BB70C4B1335CE5B67B72A119CCCA57BB on .asc and .DIGESTS.asc, SHA256_MATCH e74fdfb9...7b2a, SHA512_MATCH.
- 14:54 install attempt 1 (autopart without --encrypted): the Qubes installer asked for a LUKS passphrase on hvc0, which the
  file-backed serial can't answer; stopped at 15:00. Attempt 2 at 15:00:54Z with --encrypted (as EXP-U34).
- 15:09:05 install attempt 2 powered off cleanly (anaconda "Powering off", Xen ACPI S5); disk 11.6 GB.
- 15:10:58 first boot (boot-u36v.sh, 8 vCPU, 16 GiB, mem-merge=off). L0 line: `L0 host=ip-10-77-1-179
  boot_id=01ef7bf1-d7c3-428f-b267-d98f2b13ad88 ksm_run=0 qemu_pid=2022889 mem-merge=off date=2026-12-17T15:11:23Z`.
  LUKS passphrase typed over QMP at 35 s. Xen command line now `console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M
  dom0_mem=max:4096M ...` (the %post sed removed `console=none`).
- 15:13 initial setup (QUBES OS spoke, screenshots setup-02/03): kickstart choices shown; I unchecked "Use a qube to hold
  all USB controllers" (the lab has no USB controller; EXP-U34's sys-usb stopped its setup). All else as the kickstart set:
  Debian 13, Fedora 44 (default), Whonix 18, system qubes with disposable sys-firewall, preloaded disposables, default
  app qubes, sys-whonix/anon-whonix. Finish Configuration at 15:15.
- hvc1 gives no output (no getty answering); boot log: `Expecting device dev-hvc1.device`, never found. To fix after setup.
- Plan scope for B in this lane: V.sh, items 01, 02, 05, 06 and cleanup (the brief names those four items); 03 and 04 on B
  are not run: outside this lane's brief (their A verdicts exist).
- 15:38 initial setup finished (greeter on screen); no error dialog this time. hvc1 answered from 15:38 on (its getty
  starts only after initial-setup ends, which is why the 15:25 probe got nothing). dom0 boot_id
  b99f14af-af0b-41f4-a567-d6fdeac38d10, Qubes release 4.4.1 (Rdevel), kernel 6.18.66-1.qubes.32.fc41 (as on the ISO),
  Xen 4.22.0, total 16383 MB, free 2861 MB, dom0 KSM run=0. Qubes after setup: sys-net (HVM), sys-firewall (DispVM of
  default-dvm), sys-whonix, anon-whonix, personal, work, untrusted, vault, default-dvm, default-mgmt-dvm,
  whonix-workstation-18-dvm, preloaded disp2820 (Paused); prefs clockvm sys-net, updatevm sys-firewall, default_netvm
  sys-firewall, default_dispvm default-dvm, default_template fedora-44-xfce.
- 15:41 lab fixes (labfix-u36v.sh, log /root/e2e/u36v-lab/labfix.log in dom0): qrexec_timeout 600 for sys-net,
  sys-firewall, sys-whonix; default_qrexec_timeout 600 (as EXP-U34's image, which plan B assumed). Getty and virtio-sshd
  units enabled; sshd not installed yet.
- 15:42 update started (update-u36v.sh: dom0 openssh-server, then full dom0 update from current-testing, then
  fedora-44-xfce dnf upgrade and debian-13-xfce apt-get upgrade; log /root/e2e/u36v-lab/update.log).
- 16:07:25 update done, every step rc=0: openssh-server 15:43:05; dom0 full update 15:45:11 (59 packages changed or
  added); dom0 --check-only rc=0 15:45:20; fedora-44-xfce `dnf -y upgrade` rc=0 15:57:01 (1021 transaction steps; one
  mirror timed out, dnf used another); debian-13-xfce `apt-get upgrade` rc=0 16:07:14. Installed after the update:
  qubes-release 4.4-0.1.9, xen-hypervisor 4.22.0-1.18, kernel 6.18.68-1.qubes.34 (running 6.18.66-1.qubes.32 until the
  reboot), qubes-core-dom0 4.4.1-1.99, qubes-core-dom0-linux 4.4.1-1.32, qubes-core-qrexec-dom0 4.4.2-1.23,
  python3-qubesadmin 4.4.3-1.68, qubes-core-admin-addon-whonix 4.4.0-1.4, qubes-core-admin-addon-kicksecure 4.3.2-1.6,
  qubes-gui-daemon 4.4.0-1.15. Templates: fedora-44-xfce qubes-core-agent 4.4.2-1.42.fc44, qubes-core-qrexec-vm
  4.4.2-1.23, systemd 259.10; debian-13-xfce qubes-core-agent 4.4.2-1+deb13u1+devel43, qubes-core-qrexec devel23.
  Whonix templates left as installed (os-version 18). qubesd restarted by the package update at 15:45:05.
- 16:08:27 reboot (bin/reboot-u36v.sh) so the running kernel, Xen and services match the installed packages.
- 16:16:52 dom0 back after the reboot: boot_id 53318411-0d68-4726-8fae-9c549fde4274, kernel 6.18.68-1.qubes.34.fc41,
  qubesd and lightdm active. The disk passphrase prompt showed only on the lab screen; the unlock helper had read an
  early `cryptsetup.target` line as the switch to the real root and waited, so I typed the passphrase at 16:14 with
  ui.py. Second L0 line at 16:17:24 (same QEMU process, host KSM 0, mem-merge=off).
- 16:18 dom0 desktop: logged in as user at the greeter (ui.py). loginctl: session 5 of user on seat0 (tty1);
  qrexec-policy-agent pid 8715; desktop-u36v.sh turned the screensaver, lock and DPMS off (lab only).
- 16:23:30 sys-net, sys-firewall, sys-whonix Running (sys-net HVM took about 4.5 min under host load ~40 on 32 vCPU).
- 16:23:52 V.sh (V-B-u36v.log): 4.4.1 (Rdevel), kernel 6.18.68-1.qubes.34, Xen 4.22.0, dom0 KSM 0, free 3148 MB;
  qubes-core-dom0 4.4.1-1.99 (changelog head fb2b66d8, 14 Dec); rpm -V baseline `.M....... /var/run/qubes` (rc=1, as
  on A); qubesd active, NRestarts=0. All 12 hashed files match origin/main of the audited clones (core-admin fb2b66d8,
  addon-whonix cc2b368, addon-kicksecure a889f19; upstream-compare-B.txt). quiet_check lists the dom0 GUI watcher and
  qvm-start-daemon (the kit's busy() pattern, fixed for A in EXP-U36-LIVE-RUN); B runs no locked step, so it has no effect.
- 16:24:51 01-B1 started.
- 16:24:51-16:26:13 01-B1; 16:26:56 01-B-prompt1 (dialog "Operation execution" found, window id 60817416);
  16:27:16 full-screen capture 01-A3-dialog.png (I read it: Source e2e-u36v-ws, Operation qubes.OpenURL, Target field
  empty, Cancel and a greyed OK; many "Denied: sdwdate-gui.ConnectCheck ... from e2e-u36v-ws to sys-whonix" notifications
  beside it); 16:27:42 01-B-prompt2 (Escape closed it; no wmctrl or click needed); 16:28:36-16:32:59 01-B2 (cases A, B,
  K with the cloned e2e-u36v-kstpl, N). Every step ran; no template change refused.
- 16:33:40 02-B-path1 started.
- 16:33:40-16:34:42 02-B-path1. P1-4 restart ended with qubesd failed (NRestarts=5), so 02-B-recover.sh ran at
  16:35:32 (log 02-B-recover-path1-B-u36v.log; the plan runs this step after each path, so the log names say which).
  qubesd active again at 16:35:52.
- 16:36:09 02-B-path2 started.
- 16:36:09-16:39:12 02-B-path2; P2-4 ended with qubesd failed, so 02-B-recover.sh ran again at 16:39:58
  (02-B-recover-path2-B-u36v.log); 16:40:25-16:40:45 02-B-clean (no qube stores active_template; qubesd restart active).
- 16:41 05 started (03 and 04 not run on B: the brief names items 01, 02, 05 and 06).
- 16:41:10-16:43:32 05 (C0-C4, 05-5 call, six NotifyUpdates inputs, cleanup; every dom0 command rc=0).
- 16:44:57 06-B1 started; receiver and both senders up by 16:46 (Xen free memory 236 MB with all three running, dom0
  4080 MB, sys-whonix 3443 MB, sys-firewall 2731 MB). Part (a) three runs done by 16:47; 06-1b installs strace in the
  receiver over sys-firewall.
- Staging: scan of the staged B files found the virtualization host's EC2-style hostname (L0, install.info, prep.log),
  mirror IP addresses in update.log `(IP: ...)` lines, and the mux public key and the word `aws` in two lab scripts;
  redact_stage.py replaces them (virt-host, "(IP: removed)", KEY-REMOVED, "the lab host"). Remaining scan hits are
  package version numbers (dnf5 <public-ip> and the like), not addresses.
- skills loaded again after compaction: qubes-submission-council, qubes-description-quality, clear-human-communication 2026-12-17T17:12Z (no code in this lane, so qubes-code-quality is not needed for the remaining steps)
- 17:20 README revised from the verdict files and logs (lead covers both releases; case K wording; item 02 excerpt split by path; item 06 (c) table and (d) label; environment rows for the update repository, the Whonix templates as installed and the upstream comparison). verify_readme.py: 51 excerpt lines found verbatim after the role-name mapping, 23 links and 7 anchors resolve, 39 inline code spans found. style-check --kind issue (no --title, as for other proof READMEs): 0 FAIL, 0 WARN. The run notes proof-raw/*/NOTES.txt are raw records like the logs (lab qube and host names, the kit directory, the model of the run) and are not meant to pass the issue check.
- 17:16-17:31 council: round 2 (prose) clean, 13 cuts; round 3 (prose, last) clean, 17 cuts. Final page = round-3 cut text with two restorations (the R4.4 item scope sentence round 1 required; 'that image came from') and three skimmed sentences deleted (round-3/RESPONSES.md). style-check: 0 FAIL, 1 WARN (S11 counts the part labels (a) and (e) as parentheticals; they are labels, not asides). render_md.py --check 0/0; renders looked at, desktop and phone, light and dark.
- 17:25 found: QubesOS/qubes-core-admin#1041, ben-grande 16 Dec 14:11Z asked us to try the add-on side fix; lane RESUBMIT-V3-core-admin-2 is blocked on a live R4.4 lab (aws3/aws4 unreachable). This lane's recipe builds one on aws; flagged in SUMMARY.md for the orchestrator.

skills loaded: qubes-submission-council, qubes-description-quality, clear-human-communication, qubes-code-quality 2026-12-17T18:38:29Z (resume for council round 4)
- 18:43-18:45 council round 4 (GRANT-ROUND-4) on the exact page, README.md sha256 1b780fa58881638b9ca4647d71f1bf1931ef80713e54f13fa3a18cc7182ffa1f, with round 3's context (both answer files, the R4.4 run notes, round-3/RESPONSES.md) plus the round-3 input (sha256 ad1d2796...) and a unified diff from it. Result clean: 13 cut edits proposed (2 DELETE, 11 REPLACE), reader restated the page, 0 open points. Critic and reader openai/gpt-6.3-astra with --no-model-fallback.
- 18:45-19:00 checked the 16 lines changed after round 3 against the raw files (lane-tools/round4-evidence1.sh to round4-evidence3.sh and their .out files): all correct, including the `Suppressed` line of item 06 (c) (jcount06.sh greps the whole receiver journal; nothing matched in all three runs) and the session sentence at line 18 (the first 4.3.2 attempt was refused before it read its input; one answering session per release).
- 19:00 round-4/RESPONSES.md: no edit taken, no round-3 wording restored, so the page stays the round-4 input. style-check --kind issue on aws2: 0 FAIL, 1 WARN (S11, the part labels (a) and (e)). verify_readme.py: 51 excerpt lines found, 24 links and 7 anchors resolve, 37 code spans found. RESPONSES.md copied to COUNCIL/R44-LAB-EXP-U36-PROOF/round-4/.
- 19:06:10 both README copies sha256 1b780fa5...; both proof folders 133 files with the same manifest (ad45372b...). GitHub snapshot still the one taken 16:53:03Z: nothing new on #1041 or qubes-issues#11418.
