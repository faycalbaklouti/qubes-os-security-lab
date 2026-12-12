# Completion pass 2026-12-12: public actions log

| Time (UTC) | Action | Target | Reference |
|---|---|---|---|
| 2026-12-12 07:05 | Mail reply: accepted Tu Dinh's offer to rewrite xencrsh Fix 2; noted the standalone "v2 1/2" only swapped `__CONST_RING_SIZE()` for a literal 32 (MSVC) | win-pv-devel (To: Tu Dinh, Cc: list, Owen Smith) | `<179705914649.2751945.9377829837413061700@proton.me>`, In-Reply-To `<1797022372.8631fc262581453bbf619ec5b2062170.1a266e151830002dc8@vates.tech>`, refused={} |
| 2026-12-12 07:12 | Comment: told marmarek the evtchn kernel part was already mailed to xen-devel on 11 Dec as two separate patches (hardening, then `IOCTL_EVTCHN_STATUS`), linked lore and `qubes-core-vchan-xen#49` | `QubesOS/qubes-issues#9717` | https://github.com/QubesOS/qubes-issues/issues/9717#issuecomment-7646967587 |
| 2026-12-12 07:12 | Closed our duplicate PR (same ioreq fix that marmarek declined on #227: "we will apply the official patch when available") with a one-line apology | `QubesOS/qubes-vmm-xen#228` | https://github.com/QubesOS/qubes-vmm-xen/pull/228#issuecomment-7646967866 |
| 2026-12-12 07:57 | Edited our closed issue body in place: link to the moved retracted page (`advisories/retracted/RETRACTED-19-...`) | `QubesOS/qubes-issues#11323` | body PATCH, no notification |
| 2026-12-12 08:00 | Pushed tracker calibration (QSB-129, #11367 intended, #227-#230 outcomes, retracted pages moved, severities 21/27/28/29 lowered, 00a->HIGH, 00d->06-MEDIUM, stale statuses, Upstream lines, mail table, "Not sent upstream, and why") | `faycalbaklouti/qubes-os-security-lab` | `87da5b0..b353a18` (gates: check_index PASS, test_index 10 passed, secret scans PASS) |
| 2026-12-12 07:59 | Edited our issue body in place: item 2 (`slrt.c`) is already fixed on `tb-dev` (`d1abbef`); item 1 (Multiboot ELF) stays open | `TrenchBoot/grub#49` | body PATCH |
| 2026-12-12 08:00 | Mail (no Codeberg account; user-approved Proton route): Devuan 6 template fail-open sys-firewall + password/mount/update fixes, 2 inline patches against R4.3-0.0.7 | waterfish `<26QijF1KPr@proton.me>` (UID on the project's release-signing key) | `<179706232691.2821643.16917241167608985966@proton.me>` (+2 patches), refused={} |
| 2026-12-12 08:00 | Mail (no Forgejo account): Alpine qports git-remote-qubes qrexec-argument bypass, OpenRC firewall/proxy, input proxy, CI HTTPS; qubes-builder-alpine signed HTTPS bootstrap | Antoine Martin `<dev@ayakael.net>` (author address on every commit) | `<179706235706.2821853.11098308739323581918@proton.me>` (+5 patches), refused={} |
| 2026-12-12 08:04 | PR (signed): restore 9 docstring lines that the release4.3 cherry-pick of our #1008 (a1bc31ab) dropped; file byte-identical to 16d5a733 again | `QubesOS/qubes-core-admin#1018` (base `release4.3`) | https://github.com/QubesOS/qubes-core-admin/pull/1018 |
| 2026-12-12 08:06 | Edited our PR body in place: also name #544 and #545 as red for the same pylint 4.2 reason | `QubesOS/qubes-core-admin-client#542` | body PATCH |
| 2026-12-12 ~08:20 | Pushed signed follow-up commit closing the `.Xresources` symlink race left in our own fix (read the file as the jail user via `jexec -l -U`); description updated in place | `BawdyAnarchist/quBSD#14` | head `86d7cc8bd59dddbb33c7958554bbb4e20e4f5ba1` |
| 2026-12-12 08:16 | Force-pushed signed revised commit `5d329b7` (lease against `ade6879`): dropped SshAgent filter, fixed invalid `:` in audiovm policy args, removed no-op `0.0.0.0` check | `faycalbaklouti/qusal` branch of `ben-grande/qusal#148` | https://github.com/ben-grande/qusal/pull/148 |
| 2026-12-12 08:17 | Edited PR title/body to match the branch | `ben-grande/qusal#148` | https://github.com/ben-grande/qusal/pull/148 |
| 2026-12-12 08:17 | Review reply: SshAgent filter dropped, belongs upstream | `ben-grande/qusal#148` | https://github.com/ben-grande/qusal/pull/148#discussion_r4897693633 |
| 2026-12-12 08:17 | Review reply: agreed endpoint choice can't be prevented; check only keeps rule to one host/port | `ben-grande/qusal#148` | https://github.com/ben-grande/qusal/pull/148#discussion_r4897693727 |
| 2026-12-12 08:17 | Review reply: denied events are not logged; pre- events needed (live 4.3 check); `:` -> `_` fix | `ben-grande/qusal#148` | https://github.com/ben-grande/qusal/pull/148#discussion_r4897693808 |
| 2026-12-12 08:17 | Mail: `[RFC PATCH 0/2] tools/xenstored: fix use-after-free after XS_RELEASE with a stubdomain` (bundle 03 split; Carbon review PASS_WITH_NITS, nits applied) | xen-devel; Cc Juergen Gross, Julien Grall, Anthony PERARD, security@xenproject.org | `<179706346248.2832069.3370258683460011985@proton.me>` (+2 patches), refused={} |
| 2026-12-12 08:18 | Mail reply adding security@ to Cc: any unprivileged guest can stall xenstored ~30 s per transaction (Xen triage: may count as security; already public) | xen-devel thread `<179702201014.2145917.10148309666026579964@proton.me>` | `<179706349954.2832371.18017839594614428137@proton.me>`, refused={} |
| 2026-12-12 08:18 | Mail reply adding security@ to Cc: XSA-514 follow-up `pad` bug breaks the next C xenstored live update (in staging and 4.22.1) | xen-devel thread `<179702205200.2146249.12105238401246341791@proton.me>` | `<179706350778.2832444.2870362529386535794@proton.me>`, refused={} |
| 2026-12-12 08:18 | Mail reply: hvm-mmio RFC superseded by XSA-549 (`0822fd6794ae`), please disregard | xen-devel thread `<179702196653.2145731.1021571642061709653@proton.me>` | `<179706351617.2832488.1531453003000128130@proton.me>`, refused={} |
| 2026-12-12 08:24 | Edited our issue body in place to match #148: event names use `_` (the earlier `:` spelling is rejected by qrexec), SshAgent filter left to upstream, endpoint claim narrowed per review | `ben-grande/qusal#147` | body PATCH |
| 2026-12-12 08:27 | Mail (user: "use email"; GRUB takes only freedesktop GitLab MRs, no account): `[RFC PATCH 0/2] Two small loader fixes for a maintainer to carry` (Multiboot ELF p_filesz/p_memsz + 32-bit wrap; Xen cmdline allocation checks), asking a maintainer to carry them; notes that the 12 Dec copy went to the old list | grub-devel@lists.freedesktop.org; Cc the 4 GRUB maintainers (Leo Sandoval, Marta Lewandowska, Alex Burmashev, Vladimir Serbinenko) and Aaron Rainbolt (cmdline.c author) | `<179706402945.2837119.16591537542667985791@proton.me>` (+2 patches), refused={} |
- 2026-12-12 ~09:20 UTC lane Q: force-pushed mirage/qubes-mirage-firewall#242 to `e76dc9a2` (3 signed commits, +24/-9, title "rules: enforce specialtarget=dns with proto=, and do not skip unresolved drop rules") and #241 to `15dbfed1` (commit message only); both briefly drafted until live E2E passed on bare metal, then ready again with results in the bodies.
- 2026-12-12 tracker `925d946`: new `proofs/` folder with `proofs/README.md` index and `proofs/mirage__qubes-mirage-firewall__241-242/` (E2E records + raw logs/pcaps).
- 2026-12-12 edited bodies of mirage/qubes-mirage-firewall#241 and #242: added permalink to the E2E records at `925d946`.
- 2026-12-12 tracker `925d946..78db55c`: corrections pass (split-gpg self-check and clean-up corrected in WORKAROUNDS section 11 and advisory 07 with a bare-metal proof in `proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/`; AGENTS.md end-to-end rule; XSA-549..551 mapping and reduced Xen claims in `verification/xen-recheck-2026-12-12/`; community/app findings updated; coverage ledger `docs/coverage-ledger-2026-12-12.md`; manifest completion-pass log; qusal patch 53 v3).
- 2026-12-12 ~10:00 UTC lane L6b: pushed signed commit `f9fcab55` ("update hashsum") to robur-coop/qubes-miragevpn#25 so the committed qubes-miragevpn.sha256 matches the reproducible build of the PR head.
- 2026-12-12 tracker `82c02b4`: proofs for the pdf-converter archive fix, the pdf-converter "Pages:" bug and the split-ssh agent filter.
- 2026-12-12 opened QubesOS/qubes-issues#11393 "[low priority] qvm-convert-pdf fails to archive PDFs stored outside the home filesystem" (template, P: default, Bug) and QubesOS/qubes-app-linux-pdf-converter#67 "[low priority] client: archive originals stored on another filesystem" (signed `f8dd1e68`, Fixes #11393); issue body edited to link #67.
- 2026-12-12 opened QubesOS/qubes-issues#11394 "[low priority] PDF converter fails on a PDF whose title contains "Pages:"" (issue only, names the one-line fix).
- 2026-12-12 commented on QubesOS/qubes-issues#1962 (issuecomment-7649654888): tested split-ssh filtering proxy, hardening, offer of a PR.
- 2026-12-12 tracker `be0f65d`: `.gitignore` excluded every `*.log` under `proofs/`, so the logs of the split-gpg, pdf-converter and split-ssh proofs were missing; added `!proofs/**/*.log` and committed them.
- 2026-12-12 (user rule: full traces in PR descriptions) edited in place: pdf-converter#67 body, qubes-issues#11393 and #11394 bodies, qubes-issues#1962 comment 7649654888, mirage/qubes-mirage-firewall#241 and #242 bodies: verbatim traces of every run in collapsed <details> blocks with links to the full files at `be0f65d`; old proof links re-pointed from `82c02b4` to `be0f65d`.
- 2026-12-12 10:27 UTC mailed `[RFC PATCH 0/4] usbip: fix use-after-free and cleanup bugs in stub and vhci` (+4 patches) to Valentina Manea, Shuah Khan, Greg KH; Cc Hongren Zheng, Suwan Kim, Anirudh Rayabharam, linux-usb. Cover letter `<179707125195.2941208.7396187423049414477@proton.me>`, all refused={}. End-to-end proof (two KVM guests, KASAN kernels, unpatched vs patched, regression) in tracker `1b27a25` `proofs/linux__usbip__stub-rx-vhci-four-fixes/`; verbatim before/after output below `---` in each patch. Watcher hydroxide restored.
- 2026-12-12 11:00 UTC sent follow-up with end-to-end proof to the xenstored RFC thread (xen-devel, Cc Juergen Gross, Julien Grall, Anthony PERARD, security@xenproject.org): <179707316281.3086952.18110411252814334992@proton.me> in reply to <179706346248.2832069.3370258683460011985@proton.me>; proof tracker da5601b proofs/xen__xenstored__release-stubdom-uaf; also reports that on staging a soft-reset guest with a stubdomain is never cleaned up after poweroff (patch 1 fixes it).
- 2026-12-12 11:00 UTC ops: tracker ed77127 adds ops/ (rules, skills, orchestration notes, tools, encrypted credentials bundle ops/secrets/resume-secrets.tar.gpg); encrypted transcripts backup uploaded as GitHub release asset ops-backup-2026-12-12 (535 MB) and to the lab host /srv/qubes-lab/backups/workstation/.
- 2026-12-12 11:03 UTC TR-issues: edited QubesOS/qubes-issues#11372 body in place (text restore/correction from restore/restore.json)
- 2026-12-12 11:03 UTC TR-issues: edited QubesOS/qubes-issues#11375 body in place (text restore/correction from restore/restore.json)
- 2026-12-12 11:03 UTC TR-issues: edited QubesOS/qubes-issues#11381 body in place (text restore/correction from restore/restore.json)
- 2026-12-12 11:03 UTC TR-issues: edited QubesOS/qubes-issues#11373 body in place (text restore/correction from restore/restore.json)
- 2026-12-12 11:04 UTC force-pushed signed commit e56b3410 (lease against 93ff8087) on Kicksecure/systemcheck#8 removing leftover /usr/sbin/anondate sudoers rule to match commit/PR claim
- 2026-12-12 11:04 UTC edited arkenoi/qubes-win-idd-driver#11 body: Tested paragraph + traces + screenshots at 9241de6
- 2026-12-12 11:05 UTC edited QubesOS/qubes-core-qrexec#259 body: Tested paragraph + traces at f1115627 (L3)
- 2026-12-12 11:08 UTC edited QubesOS/qubes-core-qrexec#257 body: Tested paragraph + traces at c6cdab7c (L3)
- 2026-12-12 11:09 UTC edited QubesOS/qubes-gui-daemon#191 body: Tested paragraph + screenshots + traces at 1f8acb8 (L2)
- 2026-12-12 11:09 UTC edited QubesOS/qubes-app-linux-split-gpg2#43 body: Tested paragraph + traces at cc5270ef (L3)
- 2026-12-12 11:09 UTC edited QubesOS/qubes-linux-utils#156 body: Tested paragraph + traces at 648727ff (L3)
- 2026-12-12 11:09 UTC edited QubesOS/qubes-core-vchan-xen#49 body: Tested paragraph + traces at 56ad82e8 (L3)
- 2026-12-12 11:10 UTC TR-issues: appended full traces (<details>) to Rudd-O/ansible-qubes#22 body in place (spec aq22, tracker d99ad3f)
- 2026-12-12 11:10 UTC edited QubesOS/qubes-core-admin-linux#250 body: Tested paragraph + traces at 79b5d74 (L2)
- 2026-12-12 11:10 UTC TR-issues: appended full traces (<details>) to James333666999/qubes-core-wg#1 body in place (spec corewg1, tracker d99ad3f)
- 2026-12-12 11:10 UTC TR-issues: appended full traces (<details>) to arkenoi/qubes-dispvm-fetch#1 body in place (spec dvf1, tracker d99ad3f)
- 2026-12-12 11:10 UTC TR-issues: appended full traces (<details>) to TrenchBoot/grub#49 body in place (spec grub49, tracker d99ad3f)
- 2026-12-12 11:11 UTC TR-issues: appended full traces (<details>) to linuxboot/heads#2280 body in place (spec heads2280, tracker d99ad3f)
- 2026-12-12 11:11 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11318 body in place (spec i11318, tracker d99ad3f)
- 2026-12-12 11:11 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11319 body in place (spec i11319, tracker d99ad3f)
- 2026-12-12 11:11 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11320 body in place (spec i11320, tracker d99ad3f)
- 2026-12-12 11:11 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11321 body in place (spec i11321, tracker d99ad3f)
- 2026-12-12 11:11 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11325 body in place (spec i11325, tracker d99ad3f)
- 2026-12-12 11:11 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11330 body in place (spec i11330, tracker d99ad3f)
- 2026-12-12 11:12 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11331 body in place (spec i11331, tracker d99ad3f)
- 2026-12-12 11:12 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11351 body in place (spec i11351, tracker d99ad3f)
- 2026-12-12 11:12 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11355 body in place (spec i11355, tracker d99ad3f)
- 2026-12-12 11:12 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11356 body in place (spec i11356, tracker d99ad3f)
- 2026-12-12 11:12 UTC edited QubesOS/qubes-core-qrexec#261 body: Tested paragraph + traces at 1b96483a (L3)
- 2026-12-12 11:12 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11358 body in place (spec i11358, tracker d99ad3f)
- 2026-12-12 11:12 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11359 body in place (spec i11359, tracker d99ad3f)
- 2026-12-12 11:12 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11362 body in place (spec i11362, tracker d99ad3f)
- 2026-12-12 11:12 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11363 body in place (spec i11363, tracker d99ad3f)
- 2026-12-12 11:13 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11364 body in place (spec i11364, tracker d99ad3f)
- 2026-12-12 11:13 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11365 body in place (spec i11365, tracker d99ad3f)
- 2026-12-12 11:13 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11366 body in place (spec i11366, tracker d99ad3f)
- 2026-12-12 11:13 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11368 body in place (spec i11368, tracker d99ad3f)
- 2026-12-12 11:13 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11371 body in place (spec i11371, tracker d99ad3f)
- 2026-12-12 11:13 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11372 body in place (spec i11372, tracker d99ad3f)
- 2026-12-12 11:13 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11373 body in place (spec i11373, tracker d99ad3f)
- 2026-12-12 11:14 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11374 body in place (spec i11374, tracker d99ad3f)
- 2026-12-12 11:14 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11375 body in place (spec i11375, tracker d99ad3f)
- 2026-12-12 11:14 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11376 body in place (spec i11376, tracker d99ad3f)
- 2026-12-12 11:14 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11377 body in place (spec i11377, tracker d99ad3f)
- 2026-12-12 11:14 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11378 body in place (spec i11378, tracker d99ad3f)
- 2026-12-12 11:14 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11379 body in place (spec i11379, tracker d99ad3f)
- 2026-12-12 11:15 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11380 body in place (spec i11380, tracker d99ad3f)
- 2026-12-12 11:15 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11381 body in place (spec i11381, tracker d99ad3f)
- 2026-12-12 11:15 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11382 body in place (spec i11382, tracker d99ad3f)
- 2026-12-12 11:15 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11383 body in place (spec i11383, tracker d99ad3f)
- 2026-12-12 11:15 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11384 body in place (spec i11384, tracker d99ad3f)
- 2026-12-12 11:16 UTC edited Whonix/kloak#60 body: Tested paragraph + traces at 0d7b914
- 2026-12-12 11:16 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11385 body in place (spec i11385, tracker d99ad3f)
- 2026-12-12 11:16 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11386 body in place (spec i11386, tracker d99ad3f)
- 2026-12-12 11:16 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11387 body in place (spec i11387, tracker d99ad3f)
- 2026-12-12 11:16 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11388 body in place (spec i11388, tracker d99ad3f)
- 2026-12-12 11:16 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11389 body in place (spec i11389, tracker d99ad3f)
- 2026-12-12 11:16 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11390 body in place (spec i11390, tracker d99ad3f)
- 2026-12-12 11:16 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11391 body in place (spec i11391, tracker d99ad3f)
- 2026-12-12 11:17 UTC TR-issues: appended full traces (<details>) to QubesOS/qubes-issues#11392 body in place (spec i11392, tracker d99ad3f)
- 2026-12-12 11:17 UTC TR-issues: appended full traces (<details>) to arkenoi/qubes-win-idd-driver#10 body in place (spec idd10, tracker d99ad3f)
- 2026-12-12 11:17 UTC TR-issues: appended full traces (<details>) to Whonix/kloak#59 body in place (spec kloak59, tracker d99ad3f)
- 2026-12-12 11:17 UTC TR-issues: appended full traces (<details>) to TrenchBoot/landing-zone#78 body in place (spec lz78, tracker d99ad3f)
- 2026-12-12 11:17 UTC edited QubesOS/qubes-core-qrexec#256 body: Tested paragraph + traces at 8d7f7073 (L3)
- 2026-12-12 11:17 UTC edited QubesOS/qubes-core-admin#1017 body: Tested paragraph + traces at c049dbb (fixed exception name to ProtocolError, dropped 'Not tested on a live dom0')
- 2026-12-12 11:17 UTC TR-issues: appended full traces (<details>) to mirage/qubes-mirage-firewall#238 body in place (spec mirage238, tracker d99ad3f)
- 2026-12-12 11:17 UTC TR-issues: appended full traces (<details>) to mirage/qubes-mirage-firewall#239 body in place (spec mirage239, tracker d99ad3f)
- 2026-12-12 11:17 UTC TR-issues: appended full traces (<details>) to mirage/mirage-qubes#83 body in place (spec mq83, tracker d99ad3f)
- 2026-12-12 11:17 UTC TR-issues: appended full traces (<details>) to Kicksecure/open-link-confirmation#5 body in place (spec olc5, tracker d99ad3f)
- 2026-12-12 11:18 UTC edited QubesOS/qubes-core-qrexec#262 body: Tested paragraph + traces at 35e3b7fc (L3)
- 2026-12-12 11:18 UTC TR-issues: appended full traces (<details>) to BawdyAnarchist/quBSD#13 body in place (spec qb13, tracker d99ad3f)
- 2026-12-12 11:18 UTC TR-issues: appended full traces (<details>) to Whonix/qubes-whonix#10 body in place (spec qw10, tracker d99ad3f)
- 2026-12-12 11:18 UTC TR-issues: appended full traces (<details>) to rust-vmm/rust-vmm#221 body in place (spec rv221, tracker d99ad3f)
- 2026-12-12 11:18 UTC TR-issues: appended full traces (<details>) to reynir/qubes-mirage-ssh-agent#19 body in place (spec sa19, tracker d99ad3f)
- 2026-12-12 11:18 UTC TR-issues: appended full traces (<details>) to Kicksecure/systemcheck#7 body in place (spec sc7, tracker d99ad3f)
- 2026-12-12 11:19 UTC TR-issues: appended full traces (<details>) to freedomofpress/securedrop-workstation#2070 body in place (spec sdw2070, tracker d99ad3f)
- 2026-12-12 11:19 UTC TR-issues: appended full traces (<details>) to Whonix/Whonix-Installer#4 body in place (spec wi4, tracker d99ad3f)
- 2026-12-12 11:19 UTC TR-issues: appended full traces (<details>) to Kicksecure/tor-control-panel#6 body in place (spec tcp6, tracker d99ad3f)
- 2026-12-12 11:19 UTC edited QubesOS/qubes-core-admin#1010 body: Tested paragraph + traces at d07a6ff
- 2026-12-12 11:19 UTC edited QubesOS/qubes-core-admin#1014 body: Tested paragraph + traces at 993fe4e (dropped 'Not run live for this exact commit')
- 2026-12-12 11:20 UTC edited QubesOS/qubes-core-admin-client#544 body: Tested paragraph + screenshots/GIF + traces at e392257 (L2)
- 2026-12-12 11:21 UTC edited QubesOS/qubes-desktop-linux-common#84 body: Tested paragraph + full-screen screenshots + traces at 0dc2a69
- 2026-12-12 11:23 UTC opened QubesOS/qubes-issues#11395 "[low priority] Qube Settings: OK after Apply starts a new Allow full access for N min period" (issue only; full-screen screenshots, MP4 + GIF of the real screen, traces; proof tracker f118f90)
- 2026-12-12 11:23 UTC opened QubesOS/qubes-issues#11396 "split-ssh on a Fedora vault loads keys without their .ssh-add-option restrictions" and PR QubesOS/qubes-app-linux-split-ssh#3 "start-agent: read .ssh-add-option without a -r test" (signed b17a6d9a, Fixes #11396); issue edited to link the PR; proof tracker 9b40a2f
- 2026-12-12 11:23 UTC opened QubesOS/qubes-issues issue "[low priority] qvm-convert-pdf --password fails because qubes-pdf-converter doesn't depend on qpdf" (issue only; proof tracker 7ce19f5)
- 2026-12-12 11:23 UTC (the pdf-converter qpdf issue above is QubesOS/qubes-issues#11397)
- 2026-12-12 11:23 UTC edited QubesOS/qubes-core-admin-client#542 body: CI test paragraph + CI traces at ae0668f
- 2026-12-12 11:25 UTC edited QubesOS/qubes-core-qubesdb#88 body: Tested paragraph + traces at 8e1d88f9 (L3)
- 2026-12-12 11:25 UTC edited Gizooyx/qubes-os-helper#2 body: Tested paragraph + traces at 41efbb3e (L8)
- 2026-12-12 11:25 UTC edited QubesOS/qubes-core-qubesdb#89 body: Tested paragraph + traces at face0ce4 (L3)
- 2026-12-12 11:26 UTC edited Rudd-O/ansible-qubes#23 body: Tested paragraph + traces at 67b2aea3 (L8)
- 2026-12-12 11:26 UTC edited arkenoi/qubes-dispvm-fetch#2 body: Tested paragraph + traces at 4393a11d (L8)
- 2026-12-12 11:29 UTC edited QubesOS/qubes-builderv2#272 body: Tested paragraph + traces at 1f686374 (L8)
- 2026-12-12 11:30 UTC edited BawdyAnarchist/quBSD#14 body: Tested paragraph + traces at 87acd18f (L8)
- 2026-12-12 11:30 UTC edited QubesOS/rust-vmm#1 body: Tested paragraph + traces at d2197b9d (L8)
- 2026-12-12 11:31 UTC converted QubesOS/rust-vmm#1 to draft (L8: live Xen 4.19.6 grant proof complete; QEMU vhost-user grant frontend not shipped in Qubes 4.3.2)
- 2026-12-12 11:32 UTC force-pushed QubesOS/qubes-builder-gentoo#15 bc829d15 -> 5c2610a7 (L8: signed commit fixing greedy portage-*.tar.bz2 HTML href match caught by live distfiles.gentoo.org test)
- 2026-12-12 11:34 UTC edited QubesOS/qubes-core-admin-client#544 body: removed the screen-recording GIF (no cursor/input overlay; screenshots suffice) (L2)
- 2026-12-12 11:35 UTC edited QubesOS/qubes-gui-agent-linux#280 body: Tested paragraph (RPM rerun) + screenshots + traces at 52d6bc4 (L2)
- 2026-12-12 11:37 UTC edited QubesOS/qubes-core-agent-linux#707 body: Tested paragraph + traces at 6c924e6 (L2)
- 2026-12-12 11:39 UTC K3: edited QubesOS/qubes-issues#11395 in place: MP4 and GIF links moved from tracker f118f900 to 59a0e091 (videos regenerated with cursor, click and key overlay drawn from the run log); no other text changed
- 2026-12-12 11:40 UTC CL-qi: edited QubesOS/qubes-issues#11318 body in place (clarity pass): added a visible verbatim excerpt (drop -> accept after qubesd restart, no firewall.xml, HTTP=200) and a one-line after result; trimmed the after fold to this issue's test; dropped duplicate blob/main log links
- 2026-12-12 11:40 UTC CL-qi: edited QubesOS/qubes-issues#11319 body in place (clarity pass): added a visible verbatim excerpt (qvm-firewall shows drop, sys-firewall QubesDB still accept, ping passes) plus the workaround and post-fix result; trimmed the shared after fold to this issue's test; dropped duplicate blob/main links
- 2026-12-12 11:40 UTC CL-qi: edited QubesOS/qubes-issues#11320 body in place (clarity pass): made the PR link a plain line and added the decisive counter line (3 upstream packets forwarded to the dummy non-vif interface) visibly; trace fold unchanged
- 2026-12-12 11:40 UTC CL-qi: edited QubesOS/qubes-issues#11321 body in place (clarity pass): added visible verbatim conntrack lines and a one-line ICMP and post-fix result; trimmed the shared after fold to this issue's test; dropped duplicate blob/main links
