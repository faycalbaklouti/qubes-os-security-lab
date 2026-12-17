# Lane L3c: 13 community projects never contacted upstream

Two of the 13 are worth a PR. Both fix a user-visible bug that someone has already reported in an open
issue, and each patch is a few lines. The other 11 should not be sent, and the reason for each is recorded below.
Nothing was posted.

All upstream default branches were checked on 2026-12-12. Every HEAD is the same commit the audit used,
so every finding is still present (for securedrop-workstation-keyring, the FPF origin repo was checked too).

| Project | HEAD | Recommendation | [low priority] | Why |
|---|---|---|---|---|
| nil0x42/qubes-screenshooter | 8ac06ad8e06a | SUBMIT (PR only, refs open #3) | yes | Without xwininfo or ImageMagick, the screenshot is still sent with the qube-name title bar, border and metadata. New 22-line patch (+19/-3) fails closed with a notification. Container test with the real xfce4-screenshooter, xfwm4 and ImageMagick: pre FAIL / post PASS. |
| codewhitesec/qubes-keepass | cd22a3850988 | SUBMIT (PR only, fixes open #10) | yes | The dom0 script does nothing on Xfce (the default desktop) because it parses xfwm4's two-value `_NET_ACTIVE_WINDOW` as `0x0`. 3-line fix. Container test with real xfwm4 and i3: xfwm4 pre FAIL / post PASS, i3 PASS both. |
| Qubes-Community/Contents | bb88fb959597 | DO_NOT_SEND | n/a | Read-only since Aug 2023 (README), content moved to the forum. |
| 3hhh/qcrypt | 149df8b327e2 | DO_NOT_SEND | n/a | `chmod 666` on a dom0 key backup is dom0-on-dom0. The spaces-in-mountpoint failure is a rare corner case and it reports the error. |
| Rudd-O/qubes-network-server | 4ca06ceae5b0 | DO_NOT_SEND | n/a | Tidying only. The `connected_vms` typo has no effect because the NetVM is already down at that point. |
| raffaeleflorio/qubes-url-redirector | f2d953621378 | DO_NOT_SEND | n/a | Only the Google redirect hop skips the whitelist. Later requests are filtered again, so nothing is shown to leak. |
| hkbakke/qubes-wireguard | 240ebdca0054 | DO_NOT_SEND | n/a | Rule hygiene. The audit measured 0 leaked packets before the change. |
| kushaldas/qubes_ansible | 9fdbedde7b5b | DO_NOT_SEND | n/a | Superseded by QubesOS/qubes-ansible, which has the same `put_file` bug. That copy is covered by the S5 lane. |
| TommyTran732/QubesOS-Scripts | b363084b2888 | DO_NOT_SEND | n/a | The missing `curl --fail` only matters if a URL starts returning 404. All 39 download URLs return 200 today. |
| freedomofpress/securedrop-client | 72630be6f5c6 | DO_NOT_SEND | n/a | Hardening bundle with no demonstrated impact. FPF's review time is better spent on the accepted securedrop-workstation #2070/#2071. |
| QubesOS-contrib/securedrop-workstation-keyring | 2652d2fc9b29 (fork of FPF d842b5b2f133) | DO_NOT_SEND | n/a | Developer-only CI and Makefile bugs in a fork. FPF already tracks the branch bug (#52) and is moving its CI code (#54). |
| maqp/tfc | ab76f2d8a829 | DO_NOT_SEND | n/a | Pre-MAC DoS needs the Networked Computer, and TFC's threat model already lists DoS as out of scope. Pinned installer hashes all match (254/254). |
| Rudd-O/git-remote-qubes | 57a877f462e2 | DO_NOT_SEND | n/a | The assert-only allow-list only fails under `python -O`, and no shipped entry point or qrexec service uses that. |

Evidence tiers: the two SUBMIT kits used real tools in a Fedora 41 container (Xvfb, xfwm4 4.18.0, i3 4.24,
xfce4-screenshooter 1.11.1, ImageMagick <public-ip>). The Qubes commands were recording stubs. Neither kit was
tested live: the lab dom0 transport (`dom0-exec-locked.sh`) timed out twice during this lane
(about 07:48 and 08:08 UTC), so whether ImageMagick and xwininfo come installed in a 4.3.2 dom0 rests on
source reading (qubes-meta-packages) and the project README. The DO_NOT_SEND verdicts rest on source reading,
plus URL and hash checks for TommyTran732 and TFC (`kits/*/logs/`).

The two new patches are much smaller than the tracker's bundled versions. The tracker's screenshooter patch
also misses the missing-`xwininfo` case: mogrify accepts the empty geometry and returns 0, so the bordered
image is still sent. This lane's patch handles that case.

AI and contribution policies: neither SUBMIT project has a CONTRIBUTING file, an AI policy, a DCO or a CLA.
securedrop-client's SECURITY.md asks for private reports of vulnerabilities. Nothing from it is being sent.

Proposed tracker notes for the 11 DO_NOT_SEND items: see `tracker-notes.md`.
