# Fact sheet for the EXP-U51 tracker pages (council context)

Pages: one advisory (02 folder, number 84), one audit notes page, twelve proof READMEs. The raw logs and scripts beside them are scrubbed copies and are not part of this review.

Sources: the finder's lane (Claude Opus 5.5) with its logs, the verifier's lane (Gemini 4 Neon) with its logs, the submission lane of finding 01 (Claude Fable 5.2, then Claude Opus 5.5) and its published test record, the GitHub snapshot of 16 Dec 07:20 UTC.

| # | Fact | Where it is shown |
|---|---|---|
| 01 | rwx -> ro in pillar leaves 3 sys-gui lines in admin-global-rwx; sys-gui creates a qube and sets stats_interval; ro before first setup is refused (126) | proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions (existing), 22-gui-arms.log P1/P3, second-lab-1.log 1A |
| 01 | key removed: lines of both files stay; revert + new ro setup: rwx lines stay | existing test record checks 4 and 9; second-lab-1.log 1B, second-lab-2.log 1C |
| 01 | documented revert leaves 50-gui-sys-gui.policy and include lines; a plain qube made with qvm-create named sys-gui then creates a qube (both labs) and sets stats_interval (second lab) | 22-gui-arms.log R3, second-lab-2.log R1/R3 |
| 01 | workaround sed '/^sys-gui /d' on admin-global-rwx refuses writes and stays after a later ro state run; revert cleanup (rm policy file, sed three include files) refuses every call | 22-gui-arms.log P2 and R2, second-lab-2.log step 2 and R2 |
| 01 | issue #11416 and PR #102 open, no comments or reviews | GitHub snapshot 16 Dec 07:20 UTC |
| 01 | fix: 15/15 checks pass; stock and main fail 11/15 | existing test record |
| 02 | page method gives 00:06.0 (virtio console in dom0); mapped method gives 00:04.0 (xHCI); qvm-pci accepts both; start of target seized dom0's console | 32-usb-arms.log, incident-com1-excerpt.txt |
| 03 | verifier: initial setup disables its tops after success (tasks.py 284-293); two bare-metal systems have empty top dirs; leftover tops reset Global Config file (0a), usb-keyboard pillar gives keyboard allow (0b); clean tops leave it alone (0c) | second-lab-1.log part 0, source-and-repo-checks-excerpt.log |
| 04 | template: direct curl exit 6, every host 200 through proxy 127.0.0.1:8082 | 50-template-proxy.log, second-lab-2.log part 3 |
| 05 | guide conversion runs a statement on a user_pref line in Firefox ESR 153 (marker created); profile user.js and strict conversion don't | 111-arkenfox.log; Mozilla bug 1455601 comment 0 |
| 06 | qubes-vm-update without --restart: service qube keeps domid, is_outdated=True; with --restart: domid 40 -> 53, is_outdated=False; --restart --no-progress KeyError (#9449) | 80, 84, 87, 87b logs |
| 07 | guide line 49 claim; vm-pool persistent; script lines 211-215 and 305-307 | guide text, anti-forensic.sh at 6fc59363 |
| 08 | keys.openpgp.org: no user ID, nothing exported; 2012 key: No public key, gpgv 2; current keyring sha1 603374c1... good signature | kali-key-check.log, kali-and-repodata-checks.log, Kali blog |
| 09 | pvgrub2-pvh: No match, rc 1; grub2-xen-pvh installs; no package named or providing pvgrub2-pvh in current, current-testing, security-testing, Fedora 41 | 103-pvgrub.log, pvgrub-repo-check.log, second-lab-2.log part 3 |
| 10 | kernel '': dom0 kernelopts and apparmor feature absent from /proc/cmdline; GRUB option present; xen.xml 63-73 | 85, 86, 88 logs; qubes-core-admin 2f4ebb5d |

Required facts that must stay: the four security grounds in the advisory's first paragraph; every "not tested" item; the KSM and freshness statements; the corrections of the first report (03 refuted default-install claim; 01 wider); the disclosure and "Models used" lines.
