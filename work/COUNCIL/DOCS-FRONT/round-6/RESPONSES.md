# DOCS-FRONT round 6: responses

Claude Opus 5.5 wrote these responses and the fixes (ninth session, 15 Dec, from 21:10Z). Round 6 has one valid critique: Gemini 4 Neon, with 6 blocking and 10 non-blocking points. GPT 6.3 Astra ended after its routing line without a review (no `VERDICT:`), and Gemini 4 Carbon hit the 900 s timeout. So the round is incomplete, and round 7 runs on the fixed pages.

Diff size against base `32f9e19e` (`git diff --shortstat`): round-6 input `1150 insertions(+), 184 deletions(-)`, after these fixes `1159 insertions(+), 184 deletions(-)`. The 9 added lines are link definitions for the corrected facts (an issue, PRs and proofs that the rows now link).

Sources read this round, on tracker main `6ba87e62`: `docs/community-devuan-template-audit.md` (line 7 and rows 2 and 6, corrected 12 Dec), `proofs/waterfish__allinone__mail-series/README.md`, `patches/verified/baremetal-and-community-20261211/README.md`, Advisory 07 (corrected 12 Dec) and `proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/README.md`, the file lists of every linked patch folder and `patches/verified/README.md`, `patches/WITHDRAWN.md`, the Trace 65 table of `docs/mirage-firewall-openbsd-flip-audit.md`, `council-r5.log`, `docs/uncovered-territories-coverage-2026-12-12.md`, row 12 of `docs/baremetal-xen-419-verification-2026-12-11.md`, Advisory 45, `docs/submissions.md` of 15 Dec 20:54 UTC, `proofs/QubesOS__qubes-core-admin-linux__254-keyring/README.md` with the GitHub record of that PR, the status lines of Advisories 41 and 55, and `proofs/Whonix__Whonix-Installer__5/README.md`.

## Blocking (Gemini 4 Neon)

1. Devuan row and the 11 December fold. Fixed on both pages. The README row now says "`/rw` mounted without `nodev`" instead of "missing `nodev` and `nosuid` mount options", because row 2 of the audit page (corrected 12 Dec) shows that a running AppVM already mounts `/home` with `nosuid,nodev`. The 5-of-5 and 0-of-5 sentence now describes the case the patch fixes and the clean stop that leaks either way, as line 7 of the audit page says: "What the patch fixes is the case where `qubes-network` (re)starts while `qubes-firewall` isn't running: stock packages turn on forwarding and leaked 5 of 5, the patched ones refuse (`ip_forward=0`) and leaked 0 of 5. In every case the test stopped the daemon by hand, so this shows a fail-open state, not a way for a qube to cause it." The row links the same-build retest. The index fold now reads: "Bare-metal Traces 63 and 65 closed the caveats about `qubes-core-wg` IPv6 and the real OpenBSD HVM. Trace 64 tested the Devuan fail-open, but a same-build retest showed that its before-and-after comparison had used two different ways of stopping the daemon." Both old claims came from the base pages, which predate the correction.
2. Gemini 4 Carbon missing from the model line. Fixed on all three pages. Round 5 has a valid Carbon critique (`council-r5.log`), so the line now reads "review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5".
3. Advisory 07 "neither was shown live". Fixed: "Its trust change was later shown live on bare-metal Qubes OS 4.3.2, in throwaway qubes with such a policy (proof), and was filed as #11398. `split-ssh` is opt-in and was not shown live." The cell keeps the reasons 07 stays in folder `02`: the non-default `qubes.Gpg` policy and the attacker's key already in the vault. The old wording came from the base.
4. Patch counts. Fixed: `(23)` for `s6` and `(15 files)` for `p5`, as on disk and in `patches/verified/README.md`. The base had 22 and 14, written before the `-r43-v434` and `-r43-v438` files of 8 and 9 December. Every other count in that column was checked against its folder and matches: `p1` 19, `s1` 20, `p2` 13, `p3` 20, `s3` 20, `s2` 8, `e4` 12, `c1` 8, `p6` 6, `s5` 27, `e1` 7, `e2` 15, `c2` 11, `c3` 12, and the 82 of the source-fix row (25 + 25 + 14 + 18).
5. SECURITY.md, withdrawn patches. Fixed: "All 18 historical third-pass and fourth-pass bundles there are withdrawn in full, and so are the two second-pass patches that it lists as still withdrawn." The base named only the eight of the first withdrawal table; `WITHDRAWN.md` now lists all 18 as withdrawn.
6. Trace 65 wording. Fixed: "There none of the 5 packets to the blocked name reached OpenBSD, and all 3 to the allowed name passed." The Trace 65 table shows 0 packets and 0 `pf` states on `xnf0` for the blocked name, and 3 packets passed for the allowed one.

## Non-blocking (Gemini 4 Neon)

- Section 1b date. Fixed: "These were submitted on 12 December." The coverage page says one of them was an older installer finding, run end to end that day.
- IOMMU caveat in the precedent fold. Fixed: "It had source review and sanitizer models only and was never triggered on a running hypervisor. The nested test system has no IOMMU." Advisory 45 says `0013` "has not been triggered on a running hypervisor".
- Rank-1 lab assistance in the index. Fixed in both cells: "The lab gave root in `sys-usb-dm` and assisted the dom0 execution. No unassisted guest-to-dom0 chain was shown." The pre-fix path row carries the same facts.
- "487 posts". Fixed. The linked audit page has no post count, so the row now names the forum topic, "(topic 20685)", which the audit page cites. The count came from the base.
- "`05`..`07`". Fixed: "patches `05` and `06`, and the hardening script `07`". The patch folder README lists two `.diff` files and one `sh -n`-checked script.
- The 54 weak-evidence repositories. Fixed: "A line-by-line source review of the 54 weak-evidence repositories found no security defect." Ledger row 12 says "`0` security defects" from a line-by-line source review at `origin/HEAD`.
- S6. Fixed in every spot listed: the rank-4 popup sentence, the `sys-net` LVM row, the Btrfs proof sentence, Advisory 45 (XSA-549), Advisory 47, the Advisory 49 proof, the bare-metal ledger cell, and the folder-02 row of the index.
- S11. Fixed in the Advisory 33 proof (counts without parentheses), the Advisory 49 proof and the ledger cell. Kept in the Wyng row: the two counts (`257`, `21+110+6+30`) stay in parentheses, because Advisory 55 doesn't say what they count, and a rewrite would have to guess the unit.
- W11. Followed in part: the Advisory 39 heading and the component list of the frontier audits in the index lose their backticks. The other dense rows keep their identifiers: they are file names, package versions and patch numbers that a reader has to find on the linked pages.
- T6 in SECURITY.md. Fixed: "The audit never demonstrated `11327-01` and makes no claim about who reported it."

## Other corrections this round, found while reading the round-6 sources

- Advisory 65 row. The coverage page (12 Dec) and the Whonix-Installer#5 proof show, on a live Windows 11 run, that the installer's `where /r C:\` branch never picks up a planted file. What the installer does run is a `VBoxManage.exe` or `cmd.exe` planted in the folder it starts from, usually the same user's Downloads folder, and upstream retagged the issue `[bug:low]`. The row now says this, links issue #4 and PR #5, and its proof line names the live Windows 11 run. Advisory 65 itself still has the old sentence; that is listed in SUMMARY.md as a follow-up outside this lane.
- Advisory 41 row: links PR qubes-app-yubikey#25 (open), sent on 12 Dec (status line of Advisory 41, submissions page).
- Advisory 55 row: the Wyng maintainer answered on 11 Dec and opened tasket/wyng-backup#311 with a mitigation (upstream line of Advisory 55).
- Section 1b, first row: our PR qubes-core-admin-linux#254, merged into `main` on 15 Dec at 18:59 UTC, makes dom0 verify update packages with the keys of the enabled repositories only (PR title, its proof README, GitHub record).
- Every issue and PR state on the three pages was compared with `docs/submissions.md` of 15 Dec 20:54 UTC: no mismatch.

## GPT 6.3 Astra and Gemini 4 Carbon

Astra's answer was only its routing line, with no `VERDICT:`, and Carbon timed out. Neither counts as a review, and neither is credited for round 6. Round 7 runs all three critics again.
