- I3-e2e (session ses_d96605919ffeZcTqHVG3yiJ42t, unreachable for follow-ups; work dir e2e1:/srv/e2e/runs/i3): when it reports, check that (a) the sys-usb untick/leave/retick sequence was run stock vs patched, (b) J3 text changes (J3-judge/i-3-text-changes.md) are applied, (c) fix installed as RPM built from branch with hashes, (d) VNC screenshots of the real first-boot screen. Run a follow-up lane for anything missing.
- K3 (i-8): ISSUE_ONLY [low priority], stock re-run with real clicks; no PR.
- G (old Linux RFC lane) finished: its kits now carry harness excerpts; superseded for usbip (mailed 12 Dec 10:27 UTC after live 2-VM KASAN E2E) and for the Xen-driver series (GX-build/blk/misc/net3 running). Still unassigned: the two privcmd fixes (`11331e`, `s3/0003`): need a PVH-guest reproduction with the GX kernels before a public RFC with Cc security@xenproject.org (user rule: public, security@ in Cc). Start a GX-privcmd lane when GX-kernels/READY exists.
- TR-issues done (60 issue bodies with traces at d99ad3f). Left: traces need runs for qubes-issues#11348, #11350, #11354; mirage-firewall#240, shared-memory-ring#45, qubes-mirage-dnshole#12, qubes-miragevpn#24 (link from L6b proofs when done); whonix-firewall#21, onion-grater#15, anon-gw-anonymizer-config#10, privleap#11 (link from L5b/D4 proofs); qusal#147 (lane I live run); qubes-os-helper#1. Full-screen captures still needed: qubes-issues#11356, arkenoi/qubes-win-idd-driver#10 (Windows: L7). #11369 is a feature request (nothing to add).

## 12 Dec ~12:10 UTC (orchestrator)
- Media rule corrected after a GitHub check (MEDIA-STUDY.md): sequences are WebM/VP9 attachments (gh_attach.py) shown in
  GitHub's player; no animated images; stills PNG. Pushed: tracker AGENTS 8a62586, ops 812ed0f; memory notes replaced.
- 2-hour ops automation replaced: aut_26a2158cd001Unbqq4cZ8vh8X3 (adds sync-perf-review.sh); old aut_269f96b01001gf8c5NOATHtQqM deleted.
- OPS-RAD done (LFS snapshot in backups repo); follow-up: document perf-review mirror rad:z2Cyy9U6DyAZXiftzJ2iU27uij2MA, passphrase refs.
- CL-other done (18/63 changed); CL-qi done (40/49 changed; #11395 now one inline WebM, tracker fd09597).
  Open from CL-qi: #11378 needs a real before-fix run with /run/qubes/policy.d present; #11387 fail-open vs fails-closed;
  #11383 bundles four problems (not split).
- New lanes: P2 (publish+judge #1016, AEM#49) ses_d95dd4713ffegDzydzaBoA47qs; MF241 (palainp Randomconv) ses_d95dd2c29ffeUrJmbjkqgOyJRr;
  PX1 (raw logs for core-admin#1007, client#540, qrexec#259, desktop-linux-common#83) ses_d95dd0ae9ffeiclJ7X2Zr34ELw;
  T2 (qusal 62 severity, SshAgent row, #147 item 4, + Devuan/Alpine corrections) ses_d95dceda4ffee1LmfvOALTMb3I;
  K1b-sub (submit 5 community PRs) ses_d95dcc96effefCUp5n946qNIIk; M2 (judge+send Devuan/Alpine corrections) ses_d95db9814ffeyel2YvJ8YI9U9s.
- Lane I: qusal#148 new signed head 5d329b7a16 + 3 replies; live qvm-wireguard run moved to perf2bm; draft if not done in ~2 h.
- Lane P done: core-admin#1016 head d70e16bf, AEM#49 head bb057f93, both E2E; P2 publishes + judges.
- Lane M done: Devuan/Alpine E2E contradict the sent mails; M2 sends corrections; T2 applies tracker corrections.
- Main lab dom0: reset by unknown party 11:51:50, frozen in initrd 11:58; LABMUX authorized to reset + boot known-good kernel.
- P2 done: proofs ba8b437 (#1016) and 1889221 (AEM#49) published; both bodies judged and edited; podman images removed.
- TR2 lanes (triage + real runs + planned edits, judge later): TR2a qubes-issues #11348/#11350/#11354/#11356 ses_d95d79927ffeu5FdGLHysGvNtJ;
  TR2b mirage #240, shared-memory-ring#45, dnshole#12, miragevpn#24 ses_d95d77b13ffe3qKL7bSVmt8uVP;
  TR2c whonix-firewall#21, onion-grater#15, anon-gw#10, privleap#11 ses_d95d75f90ffeIETu20nd6vpxpn;
  TR2d qubes-os-helper#1, qusal#147, win-idd#10 ses_d95d742e5ffeNsfvvf6vVf6OQP.
- QI-fix (#11378, #11387 real runs, planned edits) ses_d95db069affe2Di2aDu5PDmyEu.
- OVH (user, 12 Dec): use the other working creds. ovh3 (pa238287-ovh) works and has a card; ovh/ovh2 keys rejected; ovh4 order
  266092912 still "checking" (kept; becomes a second server if validated). ovh3 servers: ns3038728 = perf2bm; ns3102730
  (<host-ip>, alias amd2) belongs to another session, never touch. INFRA2 told to order RISE-1 via ovh3 and deploy perf3bm.
- After T2 finishes: launch T3 final integration pass over TRACKER-CORRECTIONS-PENDING.md (verify each item in the tracker,
  apply what's missing, incl. TrenchBoot/grub#49 tb-dev fix note, XK-rev wrong Fixes hashes in tracker copies).
- M2 done: Devuan + Alpine corrections and v2 patches sent (Message-IDs in ACTIONS.md); proofs e64f3f0 (Devuan), 6cc675d (Alpine).
  hsend.py now has --in-reply-to/--references.
- PX1 done: raw logs for #1007/#540/#259/#83 in perf-review 6b3d17a; CJ-PX1 (judge+apply) ses_d95d22ce4ffeEsanNW4YRsdB3l;
  PX2 (RPM builds + KSM-free bare-metal reruns for #1007/#540/#83) ses_d95d209adffeD4sAuMLsLhpRvf.
- OPS-RAD done: docs updated (2de4a0c), tracker mirror at 6cc675d; added --replicas 20 to sync-perf-review.sh (backup in radicle/logs/).
- T2 done (c42ade6). T3 final integration pass ses_d95d082f4ffeT8DYDvz844Vdm9. GR-e2e2 done (both GRUB patches VERIFIED_E2E);
  GR-send (publish+judge+send follow-up) ses_d95d01021ffeLQJS9WmDhBoOye.
- Lane I done: qusal#148 E2E on perf2bm, proof 51103dc; CJ-148 (judge+apply body) ses_d95ce961bffekalpf1zzZ4gMFT.
  Found: uppercase policy file name breaks all qrexec policy on the host (BRIEF rule added); possible 4.4 regression
  (core-admin main 0843cf91: qvm-firewall del of last rule -> ProtocolError) -> FW44 ses_d95ce7197ffeQRZu5GfOK10IH6.
- L7: only arkenoi/win-idd#11 FULL (9241de6); continuing QWT #19/#20/#21, utils#11, gui #15/#16, qvm-create#102,
  Whonix-Installer#5 (Windows+VirtualBox under KVM nested). Planned bodies -> judge later.
- BRIEF: dom0 package swaps logged in /root/e2e/SWAP.log under LOCK; perf3bm to host swaps once up.
- INFRA2: ovh3 order 266095306 (RISE-1, London, 136.78 EUR) awaiting delivery; perf3bm image ready.
- CJ-PX1 done: #1007, #540, #259, #83 bodies edited once with proof links and honest caveats. When PX2 reports KSM-free
  numbers: judge pass to update the timing tables and drop the "re-run in progress" sentence in #1007 and #540.
- K1b-sub done: opened Rudd-O/qubes-shared-folders#29, unman/shaker#36, unman/shaker#37, v4l2loopback/v4l2loopback#685,
  Rudd-O/qubes-pass#16 ([low priority]). Side bug real and broader (bash /bin/sh steals git stdin in git-qrexec) -> SG lane
  ses_d95ca0105ffeaQQombDVGOzjwd (E2E + issue/PR drafts for a judge).
- CJ-148 done (qusal#148 body). CJ-PX1 done. TR2d done -> CJ-TR2d ses_d95cb4680ffe7jwc8obQHcUCnC. TR2b done (2 contradictions:
  shared-memory-ring#45 "freezes" -> crashes; miragevpn#24 standalone-fragment clause unsupported) -> CJ-TR2b ses_d95ca55edffeGjTmaOyezYRD4U;
  T3 told to fix the tracker text too.
- GR-send done: GRUB follow-up sent <179707812793.3310668.7475098066016758014@proton.me> (reply to the 08:27 series; list
  likely holding both for moderation). Proof 8e2ac97. hydroxide-serve/restore.sh made executable.
- E done (lab NOT at latest+security-testing): dom0 stuck at LUKS prompt since 12:13 after two resets; kernel 6.18.66-2
  (QSB-129, XSA-544/546) half-installed (no initramfs); whonix templates not updated (Tor never connects in lab). LABMUX
  told to unlock, finish kernel-install, reboot into 6.18.66-2. qubes-issues #11315 and #11328 are CLOSED completed (fixed by
  XSA-544/546, QSB-129; XSA-546 says "also reported in public"). GX kits (blkback "Connected without ring details", netback
  "control ring req_prod") are different bugs; GX lanes must check they apply on top of the XSA-544/546 patches
  (E-lab-freshness/xsa/). Tracker: note #11315/#11328 fixed by QSB-129 in a later pass.
- CJ-241 done: #241 body + reply to palainp (issuecomment-7651694789), CI green. T3 done (8fe384a, b4c723b). T4 done (4543dfe).
- L8: 10/16 PRs proven and updated; 6 running.
- INFRA done: e2e1 lab2 usable, lab3 sys-net needs PVH + sg off; ALIAS INCIDENT: e2e1-dom0 hit the main lab dom0 11:42-12:35
  (fixed). LABMUX told to undo lab2-meant changes on main dom0 + find the 11:51:50 reset cause; L4/L5b told to verify results.
- D4 done: onion-grater fix E2E on KVM Whonix 18.2.4.3 (gateway + 2 workstations) passes; Qubes-Whonix not tested.
  D4-post (publish + judge + sign 2e04319 + push + body) ses_d959b3687ffeqTRaIwl2WYpmrL; D4-qw (Qubes-Whonix run) ses_d959b1621ffefARt5mSGQEf643.
- L7 session ended without finishing (long inline commands cut off); L7b takes over from status.json: ses_d9598d71effe2O4CbTZxGCfBWO.
- LABMUX done: main lab dom0 up since 12:53 on 6.18.64-1 (dom0_max_vcpus=4 this boot only); 6.18.66-2 installed and default,
  REBOOT PENDING until L4 finishes (steps in LABMUX/SUMMARY.md); sys-net kernel pinned to 6.18.64 as stopgap (HVM 6.18.66 hang
  at "APIC: Switch to symmetric I/O mode" under nested load; undo with `qvm-prefs sys-net kernel --default` after the reboot test).
  11:51:50 reset cause unknown (host starvation; no sysrq/reboot found). Alias mix-up: nothing landed in the main dom0.
- INFRA2 done: perf3bm up (ns3206115, 198.244.200.57, London, auto-renew monthly; user decision pending). ovh4 still pending;
  S3 bucket perf3bm-byoi-20261212-q7k2 to delete if ovh4 server is never set up.
- L6b done: 5 Mirage PRs FULL. CJ-DH13 (reply to palainp review on dnshole#13) ses_d958f20f0ffeOPJcfh3Ly0Drcu.
- CJ-SG done: unman/shaker#38 opened (signed abb38d4). LBL lane (titles/types) ses_d958efa0affeu4LMi5lOZapbmB.
- K1a done (4 kits READY) -> K1a-sub ses_d95900172ffeSdqiebyM0cr8uA; T5 (split-gpg self-check + QSB-129 notes) ses_d958fe32dffeeShWFCVMmn9dMq.
- 13:28 UTC marmarek added qubes-issues "Minor bug report (Markdown template)" (P: minor) "Especially useful for minor issues
  found by AI agents". Rules + tools updated (QI_TEMPLATE=minor). Title suffix convention [kind:prio] (user): rules everywhere,
  tracker d7790e5 + docs/title-suffix.md (labeling workflow), ops 627548e; SFX lane retitling all open items
  ses_d958820ccffedVbMKfjsLy9Ubh (also re-judging today's suffixes, incl. #11398 sec vs bug). Fixed corrupted tracker AGENTS line.
- K1a-sub done: QubesOS/qubes-app-yubikey#25, qubes-issues#11398 (minor template), nil0x42/qubes-screenshooter#4,
  codewhitesec/qubes-keepass#14. T5 done (752cf2d). LBL done (2 renames). SPLIT (#11331 as HW42 asked) ses_d958683fdffeEoYNz6tp5PtD7M.
- Matrix: room #qubes-audit-status:matrix.org (!WEbdP6Yyie08Pd5RqYjfoi-mtpcHWh6ikJSxTSTHjF4), tool matrix/matrix_bot.py; fast
  waiter `matrix_bot.py wait` (background; RESTART after each wake) + fallback automations matrix-watch/matrix-steer (1 min),
  digest every 30 min. Forum: matrix/forum_watch.py wait (background; RESTART after each wake) + forum-watch/forum-steer (2 min).
- Steer received: ben/marmarek (Matrix chat 13:21-13:36), palainp forum #101 (maintainer-view pre-review, calm replies, issue first
  for Mirage). Rules 7d/7e/7f. MV lane (Mirage PRs maintainer-view review, analysis only) ses_d956c8ea1ffe4DjIOmQPho8GHL.
- SFX done: 197 open items suffixed; #11398 -> [sec:low]; yubikey#25 -> [bug:mid].
- 15:2x UTC: INFRA3 (aws2 compute host in another region) ses_d95678e4bffefHBcBMrGeAI71a; VS (completeness sweep: evidence
  tiers, corrections, submission backlog, batches for fan-out) ses_d956784f8ffeYhrVnqQ6ORVSqP; SPLIT2 (one problem per issue)
  ses_d956727f4ffeS7KEDsV4W4RcLI. When INFRA3 reports: move GX builds and XK nested-Xen runs to aws2, fan XK's remaining
  patches and GX tests out to parallel lanes. When VS reports: launch one E2E lane per batch and one kit lane per project.
- perf2bm dom0 still on kernel 6.18.64 (QSB-129 kernel 6.18.66-2 pending); update + reboot only in a quiet window (announce
  in BRIEF + Matrix first). Main lab: reboot into 6.18.66-2 pending until L4 finishes.
- Resume kit: automations.json + matrix/forum state + RESUME section 7 (ops 09c4bf9), tracker AGENTS resumable rule 7e0e5a1.
- 15:15 UTC user: new AWS account credentials ~/aws2 (own quotas) -> INFRA3 told to launch KVM-capable m8i hosts there
  (aws3/aws4). Host alias `aws2` (16 vCPU, no /dev/kvm) is build-only: GX-build and XK-e2e builds moved there.
  ~/aws2 added to the encrypted resume bundle. Transcripts backup 14:10Z published (GitHub release + AWS + Radicle).
- MV done (keep #241, miragevpn#25, smr#46; rework/simplify #242, dnshole#13, mirage-qubes#84 split, ssh-agent#20).
  MV2 prepares + E2E-tests the smaller revisions (no posting) ses_d956158ceffeVuSynm77iN5hAs; automation
  aut_26a9eb515001oWQj8yys124g3R fires 13 Dec 16:00 Paris to post them after a judge pass (rule 7e waiting period).
- ~14:40 UTC: INFRA3 done: aws3 + aws4 = second AWS account (~/aws2), us-east-1, m8i.8xlarge, /dev/kvm nested=Y, ~USD 1.79/h
  each; aws2 alias = Hetzner cpx62 Helsinki, build-only, EUR 0.177/h. No stop date set: review when lanes finish.
  ~/vultr opens an unrelated third party's account (negative balance): NOT used; flagged to the user.
  INFRA4 (nested Qubes labs on aws3/aws4) ses_d9559718fffeePAid6LNxBGm4E. GX-misc builds moved to aws3; XK-e2e told to fan
  nested-Xen VMs out on aws3/aws4 and write REMAINING.md; L7b's Whonix-Installer KVM run on aws4.
- SPLIT2 done: qubes-issues#11383 split -> #11401, #11402 (Minor template); core-admin-client#545 Fixes lines updated; all
  other bundles kept with reasons (SPLIT2/ on AWS).
- GX-kernels/READY written by the orchestrator 14:20Z (both kernels built; no smoke check yet; first lane appends one).
  GX-privcmd: Opus refused twice (no lane dir) -> relaunched on Gemini Carbon ses_d9557fb1dffeHwMx2psW5fLdFr.
- Matrix formatting: matrix_md.py (markdown-it-py, fallback simple renderer), intro post pinned and reformatted, digest
  filtered to public actions; rule in all AGENTS/skills/BRIEF + tracker 431168f.
- ~14:45 UTC Matrix cleanup (user: duplicates bad, live updates good, redact bad stuff): redacted 4 duplicate posts + 1 orphan
  edit; tool now: live `note` (labels, --reply-to), no board/digest recaps, 5-min poster only for new artifacts not yet
  announced (6 h ref dedupe), `redact` (own posts), orchestrator-only (MATRIX_ORCHESTRATOR=1). Rules everywhere + tracker 89578e7.
- VS done (281 rows; tracker d5e1476/63f322f/ea23f98). Fan-out: B2B ses_d954d3328ffeBrSXG0PKheYvY8 (bare-metal 2-B),
  B2D ses_d954d1a03ffeVaotlk85XZHh9G (heads#2280 + TrenchBoot/grub#49 QEMU), PJ ses_d954d0391fferXDotZnE5svFzw (priority
  mismatches), T6 ses_d954cd62affeP3jsO4SFXlDZr2 (§3 bookkeeping), R11391 ses_d954cc413ffeV7lyo7c0JcIFDB (draft reply; needs a
  judge to post), B2F ses_d954cab18ffeGUvFCI0xYaA3lx (quBSD FreeBSD). 2-C covered by L5b; 2-E waits for GX-misc gxnk kernels.
  L7b told: rework core-agent-windows#21 per omeg first, skip gui-agent-windows#16.
- GX: KASAN kernels don't boot as Xen guests; READY updated -> use gxnk kernels from GX-misc (building on aws3).
- ~15:05 UTC:
  - Done: PJ (0173174 + cbe3f51), T6 (0e96192, zero Pending rows), D4-qw (proof d6b9a46 -> JQ1 edited Whonix/onion-grater#16),
    MV2 (4 smaller Mirage revisions E2E on perf3bm, proofs 1c0ed8d/0017c2b/c3e82c0/0dbef86, queued in JUDGE-QUEUE with
    not_before 2026-12-13T15:00:00Z).
  - Fixed publish_proof.py to scrub perf3bm/aws2/aws3/aws4/e2e1 + AWS-only .extra-scrub-ips (10 IPs).
  - JUDGE-QUEUE standing worker JQ1 ses_d953f1876ffenkx3OgK6inGRQ5 (processed D4qw + 58-HIGH-OPTIN note).
  - Parallel completion lanes: XK-msix (aws4) ses_d953f1872ffeb9G7jyMQWiSLIv; B2D (heads#2280 + TrenchBoot/grub#49, Gemini)
    ses_d953f186fffeU0Eh8uZ1YtIXBq; B2F (quBSD FreeBSD defensive QA, Opus) ses_d95357557ffeiqzogIq2XypMH0; L1b unblocked on
    perf3bm ses_d96e812efffeXM6df9tNhVibu2.
  - Extensive uncovered-territory audit wave (EXP-RULES.md, 8 lanes):
    EXP-U1 (dom0 update/createrepo_c/rpm/qvm-template, Fable) ses_d953e2436ffeKwQErM2v7b13KK;
    EXP-U2 (dom0 storage/udev/lvm2/Device API v2, Gemini) ses_d953e2431ffez50oHtWRFjtI8C;
    EXP-U3 (fwupd/libxmlb/libjcat/OVMF/SeaBIOS/dracut, Gemini after Fable refusal) ses_d95357559ffeSfH9MjvPu9j5ue;
    EXP-U4 (dom0 libvirt + unaudited Xen 4.19 subsystems, Gemini) ses_d953e2424ffehhXOZJrosnuwW4;
    EXP-U5 (dom0 desktop/lockscreen/icons/PipeWire audio, Fable) ses_d953ce9a2ffejJSlRpYmVm76DO;
    EXP-U6 (sys-net/sys-firewall/sys-usb + Linux 6.18 + tinyproxy, Gemini) ses_d953ce99effecyFxnXG6SCPT9U;
    EXP-U7 (shipped RPC/policy matrix + R4.3 preloaded disp/sys-gui/Salt, Fable) ses_d953ce99bffeQcW82sI32JaGgr;
    EXP-U8 (crypto/backup/split-browser/split-dm-crypt/Mirage deps/sdwdate, Gemini) ses_d953ce995ffe2AQMNhzVlV2s9d.
  - Matrix + forum fast waiters both restarted after server restart (sh_26abe6ecf001SyCqaEfok34U6e, sh_26abe71f5001U7GfG4ISkAjy3y).

## 2026-12-16 16:25 UTC: OpenCode session stands down (the omo session is the orchestrator)
- The OpenCode orchestrator session (ses_d9702bdb3ffetMYTGO5bo10aRF) was woken by the server restart with stale prompts
  from 12-15 Dec (mail drains, MV2 window, XSA check) and stale subagent results. All of them were already handled by the
  omo orchestrator in ~/sec (RESUME.md section 8): MV2 posted 13 Dec (JQ-MV2), Xen kits held/converted under Stefano's
  15 Dec answer (XEN-KITS-PUBLIC, JQ-MAIL-XEN-KITS-R), XSA-533..541 check via EXP-U60, split-browser live check via EXP-U53,
  Dec 12 lanes resumed from ledger/lanes-aborted-2026-12-12.md.
- To stop double handling, this session killed its own Matrix/forum waiters (they share delivered-state with the omo
  waiters) and paused its 7 OpenCode automations that duplicate omo loops: transcripts backup, ops-sync, matrix-watch,
  matrix-steer, forum-watch, forum-steer, matrix-live digest. Nothing was deleted; resume them with automation.resume only
  if the omo session is down and nobody restarts it from ops/omo/omo-always-on.json.
- Matrix steer seen 15-16 Dec (user's GitHub-client tooling chat; marmarek's note that he uses gh/hub on the CLI; ben's
  "See this" is a reply pointing the user to marmarek's note) needed no agent action. Forum posts #152-#165 are community
  information plus the user's own posts.
