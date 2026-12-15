# Lane L3b: community, contrib and third-party submission kits (2026-12-12)

Nothing was posted or mailed. All kits are under `/srv/qubes-lab/runs/completion-20261212/L3b-community-misc/kits/`. Upstream clones are in `up/` (blobless) and patch branches in `work/`. Commits are unsigned, authored `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`.

| Item | Upstream HEAD | Still present | Verdict | `[low priority]` | Evidence tier | Kit |
|---|---|---|---|---|---|---|
| Rudd-O/qubes-shared-folders: subfolder request follows a symlink out of the share | `0a2fd60` | yes | SUBMIT issue + PR | no | container, real qfsd + real dom0 Python, qrexec stand-in. pre: outside exported, 30/400 race escapes. fix: refused, 0/400 | `kits/shared-folders/` |
| unman/shaker: sys-git ignores the qrexec argument (per-repo policy bypass) | `963a992` | yes | SUBMIT issue + PR | no | container, real git 2.39, qrexec stand-in. pre: clone and force-push into another repo. fix: refused, normal use OK | `kits/shaker-git/` |
| unman/shaker: expired GitHub CLI key in qubes-builder / qubes-doc | `963a992` | yes | SUBMIT PR only | yes | container, real rpm 4.20.1 + gh 2.107.0 rpm: NOT OK -> OK | `kits/shaker-gh-key/` |
| Rudd-O/qubes-pass: PassRead exits 0 when pass/gpg fails | `528bff5` | yes | SUBMIT PR only | yes | container, real pass + gpg: exit 0 -> exit 2 | `kits/qubes-pass/` |
| unman/qubes-sync: rsyncd on all addresses, chmod 777 advice | `2a439e0` | yes | DO_NOT_SEND (no impact: Qubes input firewall drops 873; same-qube only; dormant) | n/a | source | `kits/qubes-sync/VERDICT.md` |
| QubesOS-contrib/qubes-app-split-git | `12fd145` | yes | DO_NOT_SEND (fetch has never worked, so no users exposed; not built for R4.3; optional low-priority issue text in VERDICT) | (yes if sent) | shell re-check + earlier container | `kits/split-git/VERDICT.md` |
| QubesOS-contrib/qubes-tunnel | `3085492` | yes | DO_NOT_SEND (fails closed; nftables breakage known upstream in tasket/Qubes-vpn-support #72, PRs #71/#76; fix is a port) | n/a | source + earlier netns model | `kits/qubes-tunnel/VERDICT.md` |
| QubesOS-contrib bridge-device (admin + agent addon) | `81eac87` / `c7312f2` | yes | DO_NOT_SEND (maintainer PR #3 already fixes busy loop, async, device_protocol; agent patch withdrawn as cosmetic) | n/a | source | `kits/bridge-device/VERDICT.md` |
| TrouSerS `system.data` SRK bound (17) | `94144b0` (2020) | yes | DO_NOT_SEND (project dormant since 2020, list silent; effect = DoS equal to deleting the file) | n/a | earlier ASan harness | `kits/trousers/VERDICT.md` |
| TrenchBoot/grub (16b, 19), issue #49 | `tb-dev` `7abf7b6` | 16b yes; 19 already fixed on `tb-dev` by `d1abbef` (2025-02-18) | do not open PR: de-facto real-name sign-off; EDIT #49 in place to say item 2 is fixed on `tb-dev` | already set | source + dry-run on `tb-dev`; earlier harness on other branches | `kits/trenchboot-grub/` (`issue-edit.md`) |
| TrenchBoot/landing-zone (18), issue #78 | `60bba22` (2021) | yes | do not open PR: real-name sign-off on 100/100 commits; unmaintained; #78 already has the fix | already set | earlier build + harness | `kits/landing-zone/VERDICT.md` |
| v4l2loopback (now `v4l2loopback/v4l2loopback`): unclamped QBUF bytesused | `1023148` | yes | SUBMIT PR only (SECURITY.md prefers a confidential git.iem.at issue; already public in our tracker) | no (upstream); same-qube only on Qubes | QEMU/KVM boot of host kernel 7.0.0-1018-aws: usercopy BUG -> clean | `kits/v4l2loopback/` |

Notable corrections for the tracker:
- `TrenchBoot/grub#49` item 2 (slrt.c ternary) is stale for the maintained branch: fixed on `tb-dev`/`tb-dev-qubes` by `d1abbefce` on 2025-02-18. Advisory 65 row 7 should say "only on the frozen `grub-sl-2.12-v16` branch; fixed on `tb-dev`".
- v4l2loopback's canonical GitHub repo is now `v4l2loopback/v4l2loopback`.
- The new patches are much smaller than the published bundles: shared-folders +9/-1 (server script only, no dom0 protocol change, and it also closes the "two overlapping grants" case the old patch left open), shaker +3, qubes-pass 1 line, v4l2loopback 1 line.

Not done: no live Qubes runs (all four SUBMIT items are opt-in community tools, and the test hops used stand-ins). No Fable/Gemini adversarial review of the new minimal patches.
