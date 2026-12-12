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
