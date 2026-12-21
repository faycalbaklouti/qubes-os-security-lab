# DOCS-REFRESH-20261221-0343: notes

- skills loaded: clear-human-communication, qubes-description-quality, qubes-submission-council, qubes-code-quality (sections 0-5 read; no code in this lane) 2026-12-21T03:44Z
- model: anthropic/claude-opus-5-5 (PI_MODEL), writer gate moved the lane from Fable 5.2 at start (family.note 03:43:20Z)
- host: aws2 qubes-lab-aws2 boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636; lab host <cloud-host> boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88
- base: lab tracker HEAD 56a3124fbb009591b3667e40161c691827b64047 (2026-12-21T03:25:07Z); the last refresh was published as 2256a3754 (22:41 UTC on 20 Dec)

## Window and sources

Window: after the last refresh (its checks ran up to about 22:24 UTC on 20 Dec, snapshot of 22:11:18 UTC) to 21 Dec about 04:10 UTC.

| Source | What it gave |
|---|---|
| tracker `git log 2256a3754..HEAD` | only `docs/submissions.md` (00:04 UTC), `work/` and `ops/` mirrors. No new proof folder, no other user-facing file |
| `docs/submissions.md` diff 9446a2304..HEAD | five openQA bot updates (23:47 UTC) on mgmt-salt#50, gui-agent-linux#280, core-agent-linux#705, core-admin-client#543 and #541; #712 22:29, fwupd#11617 22:11, #263 21:02, #11425 20:58; closed issues #11310 and #11315 gained `r4.3-host-stable`, `r4.3-stable` (23:18 and 23:24) |
| JUDGE-QUEUE done/ since 21:40 | REV-11617 reply (21:40), REV-712 revision (22:07) and reply (22:20), all covered by the last refresh; REBASE-RUSTVMM1 (00:46 UTC 21 Dec): rust-vmm#1 rebased onto Val Packett's new `os-handle`, no code change. held/: nothing modified. items/: XEN-11325-followup-mail (03:01), a mail not sent yet (no done note at 04:05) |
| GITHUB-SNAPSHOT (taken 03:28:19 UTC) | fwupd#11617: marmarek comment 22:11:57 UTC (issuecomment-7895558828, association CONTRIBUTOR). The five 23:47 updates are the qubesos-bot "OpenQA test summary" comment edited (created 17 Dec). #712 22:29:51 = our reply's thread update. rust-vmm#1 00:46 = our rebase. #1047 unchanged since 19 Dec 13:44 |
| lane STATUS since 21:40 | 189 XF44-*, XV-*, XFC-* (Xen per-file wave: internal leads, nothing published); XEN-RECHECK-20261221 (61 items regraded, tracker update list in its step 6) and its review XEN-RECHECK-20261221-rev (6 disagreements, none about the pages changed here); XEN-QI-PLAN-20261221 (plan only); XEN-11325-FOLLOWUP-20261221 (mail queued); REBASE-RUSTVMM1; REFUSAL-RETRY (tooling). No EXP-* or *-ver lane changed a verdict |

## Facts used, with source and check time

| Fact | Source, checked |
|---|---|
| R4.3 dom0 stable uploads on 20 Dec: linux-kernel 6.18.68-1 23:11:07 UTC (#7107), linux-kernel-latest 7.3.9-1 23:19:00 (#7108), linux-kernel-612 6.12.122-1 23:25:08 (#7109), vmm-xen 4.19.6-9 host 23:26:59 and vm-archlinux 23:03:10 (#7112). marmarek's signed "Upload-component ... current all" at 23:02:37-40 | QubesOS/updates-status issue comments, API, about 03:53 UTC |
| dom0 `current` listing now has kernel-6.18.68-1, kernel-latest-7.3.9-1, kernel-612-6.12.122-1 and xen-hypervisor-4.19.6-9 (no 4.19.6-8); newest GUI daemon there 4.3.20-1; qubes-db 4.3.3-1 (4.3.4-1 only in current-testing); at the last refresh (about 22:05 UTC) the newest file in dom0 `current` was from 10 Dec | yum.qubes-os.org r4.3 listings about 03:50 UTC; previous lane's checks-2205.txt |
| QSB-132's qubes-gui-daemon 4.3.21 still only in security-testing and current-testing | same listings |
| No new QSB: qubes-secpack main 32b11ee0 "QSB-132: sign" (17 Dec) | git clone, 03:56 UTC |
| qubes-gui-agent-linux `release4.3` c96eb681 "version 4.3.22" (marmarek, 23:01 UTC 20 Dec); d315ac92 "archlinux: derive Xorg module ABI dependencies from pkg-config", author Janik Besendorf, committed by marmarek 22:42 UTC; `main` still da90c4ff | git ls-remote and fetch, 03:55 UTC |
| gui-agent-linux v4.3.22 (r4.3): vm-archlinux uploaded to current-testing 23:28:45 UTC (#7117); Arch current-testing listing has qubes-vm-gui-4.3.22-1 (23:26); Arch current still only 4.3.21-1 | updates-status#7117 API; archlinux.qubes-os.org listings 03:50 UTC |
| qubes-vm-gui 4.3.22-1 `.PKGINFO`: depend X-ABI-VIDEODRV_VERSION=28.0, X-ABI-XINPUT_VERSION=26.0, X-ABI-EXTENSION_VERSION=11.0 | package downloaded from current-testing, 03:52 UTC |
| Arch xorg-server is still 26.1.0-4 (last update 18 Dec), provides exactly 28.0, 26.0, 11.0 | archlinux.org JSON and the package's .PKGINFO, 03:55 UTC |
| Xen upstream FEMMS fix "x86emul: add get_fpu() to FEMMS handling" (Jan Beulich): staging 867580e 9 Dec, stable-4.20 575fa8a 10 Dec, stable-4.22 8d6db32 10 Dec; stable-4.19 (head f671f965a517 of 15 Dec) has no such commit | github.com/xen-project/xen fetch (shallow since 5 Dec), 03:58 UTC |
| qubes-vmm-xen `release4.3` head 60777e87 "version 4.19.6-9" (15 Dec), no XSA-549 patch after it; `main` (R4.4) head 9b0525df of 8 Dec, version 4.22.0-1 | git fetch, 03:58 UTC |
| Qubes XSA tracker: XSA-549 (2026-12-11) "No" | qubes-os.org/security/xsa, 03:56 UTC |
| Xen advisory list: 550 entries, newest XSA-552 (15 Dec); only XSA-166 and XSA-276 mention ioreq | xenbits xsa.json, 04:07 UTC |
| marmarek on fwupd#11617, 22:11:57 UTC: quotes hughsie; "I'm kinda hesitant to rely _only_ on fwupd/jcat tools"; shows `jcat-tool verify` passing a jcat with only sha1/sha256 ("It happily accept "signature" consisting of only hashes."); `fwupdmgr refresh` "seems to actually require a signature"; "I would like to put some standalone verification in front of it, that is simple enough that is easy to verify it actually does things correctly"; "I'm not really attached to openssl specifically here"; "Are there any plans for supporting Heads update in fwupd itself? Or maybe it's already there, and the custom handling can be dropped?" | snapshot 03:28 UTC |
| Our open items behind folder 01 rows: qubes-core-admin#1000, #999, qubes-gui-daemon#198, qubes-core-agent-linux#704, qubes-issues#11325, #11318, #11319, #11321, #11368 all in the snapshot of open items | snapshot 03:28 UTC |
| Final check before STATUS: dom0 `current` still has qubes-gui-daemon 4.3.20, qubes-db 4.3.3 and xen-hypervisor 4.19.6-9; Arch `current` newest qubes-vm-gui 4.3.21-1; GitHub search `involves:faycalbaklouti updated:>=2026-12-21T04:10:00Z` returned 0 items | listings and API, 04:58 UTC |
