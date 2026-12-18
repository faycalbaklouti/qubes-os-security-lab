# Council DOCS-PATCHES-2-A2-4, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut patches__verified__linux-kernel__README.md: openai/gpt-6.3-astra | 21 cuts applied, 0 not found | - | - | 47 s |
| reader patches__verified__linux-kernel__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |
| cut patches__verified__saturation__README.md: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 47 s |
| reader patches__verified__saturation__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |
| cut patches__verified__userspace-c__README.md: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 43 s |
| reader patches__verified__userspace-c__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |
| cut patches__verified__xen-qemu__README.md: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 51 s |
| reader patches__verified__xen-qemu__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## patches__verified__linux-kernel__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-4/round-2/cut-patches__verified__linux-kernel__README.md` (21 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "These 14 patches fix bugs in the Xen and USB/IP drivers of the Qubes OS 4.3 kernel. They include use-after-free bugs and races" WITH "These 14 patches fix bugs including use-after-free bugs and races"
- REPLACE "The two most important, a dom0 `xen-blkback` use-after-free and a `xen-netback` multicast race that panicked the net qube, are fixed upstream as XSA-544 and XSA-546 and ship with" WITH "The two main fixes, XSA-544 for a dom0 `xen-blkback` use-after-free and XSA-546 for a `xen-netback` multicast race that panicked the net qube, are upstream and ship with"
- REPLACE "`xen-netback` doesn't bound the XDP headroom of each packet" WITH "`xen-netback` doesn't bound per-packet XDP headroom"
- REPLACE "Teardown and key handling of the Toeplitz hash in `xen-netback`" WITH "Toeplitz hash teardown and key handling in `xen-netback`"
- REPLACE "`grefs[]` of each VMA in `xen-gntalloc`" WITH "Per-VMA `grefs[]` in `xen-gntalloc`"
- REPLACE "## Where they were sent" WITH "## Upstream status"
- REPLACE "The hardening went to netdev and xen-devel as an RFC on 11 December 2026." WITH "Hardening RFC sent to netdev and xen-devel on 11 December 2026."
- REPLACE "The double fetch of `11329a` went to netdev and xen-devel on 12 December 2026 as" WITH "The `11329a` double fetch went to netdev and xen-devel on 12 December 2026 as"
- REPLACE "Sent on 12 December 2026 as an RFC, with the Xen security team in Cc." WITH "RFC sent on 12 December 2026, copying the Xen security team."
- REPLACE "Not sent: it needs a compromised stubdomain or a real AER event, and the effect is availability only" WITH "Not sent: requires a compromised stubdomain or a real AER event and affects only availability"
- REPLACE "At a maintainer's request for separate issues, it was narrowed on 3 December 2026 to a `qrexec-daemon` bug and no longer tracks these kernel patches." WITH "A maintainer requested separate issues. Since 3 December 2026 it tracks only a `qrexec-daemon` bug, not these kernel patches."
- REPLACE "The claim of a bulletin-class attack through the frontend drivers of `11329a` to `11329d` was" WITH "The bulletin-class attack claim for the frontend drivers in `11329a` to `11329d` was"
- REPLACE "Each one fails an ASan, UBSan and LSan test linked against the real source before the fix and passes it after, with zero `#ifdef FIXED` switches." WITH "Each ASan, UBSan and LSan test links to the real source, fails before the fix and passes after, with zero `#ifdef FIXED` switches."
- REPLACE "For these 14 patches, live Qubes OS 4.3.2 kernel boots and 10,000-round post-fix runs are in" WITH "Live Qubes OS 4.3.2 kernel boots and 10,000-round post-fix runs for all 14 patches are in"
- REPLACE "Kbuild target and sanitizer log of each patch" WITH "Kbuild targets and sanitizer logs by patch"
- REPLACE "Sanitizer proof on the real source, before -> after" WITH "Real-source sanitizer results, before -> after"
- REPLACE "Qubes `stable-6.18` moved to kernel 6.18.66 (`4d5ced87b9`) on 5 December 2026; this was checked on 8 December." WITH "Qubes `stable-6.18` moved to kernel 6.18.66 (`4d5ced87b9`) on 5 December 2026 (checked 8 December)."
- DELETE "These patches apply to 6.18.65."
- REPLACE "The other 34 of 37 published in-tree kernel patches still apply." WITH "The remaining 34 of 37 published in-tree patches still apply."
- REPLACE "Only patch application was checked on 6.18.66; no rebase or build." WITH "On 6.18.66 we checked only application, not a rebase or build."
- REPLACE "## Stacking with the later kernel series" WITH "## Applying the later kernel series"

### Reader

1. This is an index of 14 Linux 6.18.65 driver patches for Qubes OS 4.3. It describes what each patch fixes, which fixes have reached upstream, how they were tested and how they fit into the larger kernel patch series.

2. A qube can trigger a use-after-free in dom0's disk backend or a multicast race that crashes its network qube. As of 18 December 2026, both fixes were in the testing repositories, so users running stable kernels could still be affected. The other patches have varying impact, including local hardening and bugs that don't affect Qubes users.

3. The patches address driver object lifetimes, synchronization, bounds checking and cleanup. The README also distinguishes the fixes shipped under QSB-129 from those still under discussion or never submitted.

4. The reasons for submitting or withholding several patches are clear. Why the individual implementation approaches were chosen is not stated.

5. I'd check three things before merging:
   - The three series listed contain 14, 20 and 13 patches, totaling 47. Where do the other eight patches in the stated 55-patch stack come from?
   - Do the linked traces establish that all 14 patches underwent 10,000 live post-fix rounds, or were some exercised only through sanitizer tests?
   - What exactly is wrong with the XDP tailroom in `11329a` and `dmabuf` in `11331c`? Both table entries read like unfinished sentences.

6. I would have skimmed these sentences:

   > A maintainer requested separate issues.

   > All passed a hostile kernel review: [round-1 report](../../../verification/verified-patches/linux-kernel/adversarial-review-round1.md), [resolved round-1 PoC verification](../../../verification/verified-patches/linux-kernel/adv-review-pocs-verification.log), [full summary](../../../verification/verified-patches/linux-kernel/SUMMARY.md).

   > [`../saturation/s3-linux-kernel/`](../saturation/s3-linux-kernel/), 20 patches: 10 in-tree `6.18.65` patches for `usbip-host`, `xen-pciback`, the `xen-netback` control ring and Toeplitz bounce-buffering, `gntdev-dmabuf`, `gntalloc`, `xenbus`, `xen-blkback` and `privcmd`, plus 10 out-of-tree and packaging patches for `v4l2loopback v0.15.3`, `dummy-psu` and `u2mfn` ([`39-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/39-MEDIUM-linux-618-usbip-host-uaf-pciback-netback-v4l2loopback-and-oot.md)).

   > They cover the DMA flags and URB lifecycle of `usbip` / `vhci`, `0006` (`xen-gntdev` calls `copy_to_user()` outside `priv->lock`), the AER wait queue and `aer_lock` of `xen-pciback`, the reconnect `BUG_ON` and `INVALID_GRANT_REF` of `xen-blkfront` / `xen-netfront`, and `alloc_discontig_frames()` in `mmu_pv` ([`48-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/48-MEDIUM-linux-618-usbip-dma-flag-mismatch-pciback-aer-and-pv-frontends.md)).

7. There is no collapsed section called “Testing and verification.” I'd open “Kbuild targets and sanitizer logs by patch” to check individual test coverage. I'd also follow the live trace links, since the build and sanitizer results alone don't establish what ran on a booted Qubes kernel.

## patches__verified__saturation__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-4/round-2/cut-patches__verified__saturation__README.md` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "None is a Qubes security bulletin issue. Their advisories, `37` to `44`, are in the [outside-threat-model folder](../../../advisories/02-outside-threat-model-worth-fixing/README.md)." WITH "None qualifies for a Qubes security bulletin. See [advisories `37` to `44` outside the threat model](../../../advisories/02-outside-threat-model-worth-fixing/README.md)."
- REPLACE "The most important fixes are a lock leak that stops qube shutdown when domain IDs run out, YubiKey login that skips the key, PCI options that turn on in dom0 when set to `False` (merged upstream), and qube popups above the lock screen." WITH "The main fixes cover a lock leak that blocks qube shutdown when domain IDs run out, YubiKey login without the key, PCI options enabled in dom0 despite `False` (merged upstream), and qube popups above the lock screen."
- REPLACE "## Where they were sent" WITH "## Upstream status"
- REPLACE "Status on 17 December 2026. Each advisory's upstream section has the full table." WITH "As of 17 December 2026. Full tables are in each advisory's upstream section."
- REPLACE "Three USB/IP RFC series went to linux-usb on 11 and 12 December 2026, and the USB maintainer refused them." WITH "The USB maintainer refused all three USB/IP RFC series sent to linux-usb on 11 and 12 December 2026."
- REPLACE "The `xen-netback` control-ring fix went to netdev and xen-devel on 12 December, with a copy to the Xen security team, and has no reply." WITH "The `xen-netback` control-ring fix went to netdev and xen-devel on 12 December, copying the Xen security team. No reply."
- REPLACE "The window-manager patches were not sent: no user or security impact was shown, and marmarek asked that we not send minor pull requests." WITH "Window-manager patches weren't sent: no user or security impact was shown, and marmarek asked us to avoid minor pull requests."
- REPLACE "See [`../qwt-win64-upstream/`](../qwt-win64-upstream/README.md), for the upstream versions. Issues and pull requests are open. The maintainer approved three pull requests." WITH "See [`../qwt-win64-upstream/`](../qwt-win64-upstream/README.md) for upstream versions. Issues and pull requests are open. The maintainer approved three PRs."
- REPLACE "Every patch here was audited and tested **on top of** this project's earlier `102` verified replacement and frontier patches" WITH "Every patch here was audited and tested **on top of** the `102` earlier verified replacement and frontier patches"
- REPLACE "for a repository total of **395 verified patch files** across **56 non-QSB advisories**" WITH "for **395 verified patch files** across **56 non-QSB advisories** in total"
- REPLACE "In `qubes-core-admin-s5b-main.patch`, only one 82-character line in commit 3/7 was wrapped for upstream's `black -l80` job, as part of the lint-cleaned `qubes-core-admin` `main` stack on `da440b65e2`." WITH "In `qubes-core-admin-s5b-main.patch`, commit 3/7 only wrapped one 82-character line for upstream's `black -l80` job in the lint-cleaned `qubes-core-admin` `main` stack on `da440b65e2`."
- REPLACE "In `qubes-core-admin-linux-s5b-r43.patch` the code is unchanged: `release4.3` doesn't have `cfea834`, so commit 1/3 keeps its own limit check." WITH "`qubes-core-admin-linux-s5b-r43.patch` is unchanged in code: `release4.3` lacks `cfea834`, so commit 1/3 keeps its own limit check."
- REPLACE "the old script printed 0 for partitions p1 to p9, while for p10 and above it failed and left udev's default in place." WITH "the old script printed 0 for p1 to p9 but failed on p10 and above, leaving udev's default in place."
- REPLACE "Container builds, unit tests and sanitizer probes only. No live test." WITH "Container builds, unit tests and sanitizer probes only; no live test."
- REPLACE "the new `qubes-core-qubesdb-r43-v434.patch` carries the same 2 commits as `qubes-core-qubesdb-main.patch`, exported from `release4.3` `v4.3.4` (`ec6e82998c`); the older `qubes-core-qubesdb-r43.patch` stays for `v4.3.3` trees." WITH "`qubes-core-qubesdb-r43-v434.patch` carries the same 2 commits as `qubes-core-qubesdb-main.patch`, exported from `release4.3` `v4.3.4` (`ec6e82998c`). Use `qubes-core-qubesdb-r43.patch` for `v4.3.3` trees."

### Reader

1. This is an index of 133 patch files from an audit of 124 Qubes OS, Whonix and Kicksecure repositories. It groups the fixes by component, links to the findings and records which fixes upstream has accepted, declined or hasn't received.

2. Qubes R4.3 users can get stuck shutting down qubes when Xen runs out of domain IDs. Users who enable YubiKey login can log in without the key if its secret file is empty or malformed. Other examples include PCI options taking effect despite being disabled and qube popups appearing above the lock screen.

3. The README documents the fixes, their upstream status, the order in which to apply them and exceptions for specific repository versions. It doesn't introduce a new code change.

4. Grouping patches by component lets me find the relevant files and advisory without reading the whole audit. The patch order matters because the patches were tested on top of earlier fixes. Why none qualifies for a Qubes security bulletin is not stated here.

5. I'd check whether the claim that every file was compiled with `-Werror` applies to the Python and shell patches too. I'd also ask how the 233 patches recorded on 4 December relate to the 102 earlier patches and 133 files here. Can the QubesDB exception and other instructions that affect patch order move out of the refresh history and into the patch-order section?

6. I would have skipped these sentences:

   - “It applies there in two commits.”
   - “In `s2-qemu-stubdom/` the descriptions in `01b-qubes-gui-agent-xen-hvm-stubdom-main.patch` and `02-qubes-vmm-xen-stubdom-linux-s2.patch` were corrected (commit messages, and in `02` also one comment in `rootfs/init`; no code change).”
   - “In `s4-dom0-wm-gui/` the author line of `qubes-desktop-linux-manager-main.patch` was corrected.”
   - “On **7 December 2026**, three files in `s5-admin-salt-ansible-aem/` were replaced.”
   - “In `qubes-core-admin-s5b-main.patch`, commit 3/7 only wrapped one 82-character line for upstream's `black -l80` job in the lint-cleaned `qubes-core-admin` `main` stack on `da440b65e2`.”
   - “`SHA256SUMS.txt` is updated.”
   - “Both `main` files and their `release4.3` twins (`qubes-manager-r43.patch` here and in `../frontiers/`) were re-authored to `faycalbaklouti <faycalbaklouti@users.noreply.github.com>`, with the trees `c60c200445db` and `5e43de682497` unchanged.”
   - “`SHA256SUMS.txt` is updated in all three folders.”

7. There is no “Testing and verification” section in the rendered page. I'd open “Review records” to see which checks ran on each patch and whether the results support the opening claim.

## patches__verified__userspace-c__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-4/round-2/cut-patches__verified__userspace-c__README.md` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The Qubes OS 4.3 fixes cover a dom0 stack leak in QubesDB headers, the 2-pixel border of override-redirect windows, `qubes-guid` and GUI-agent parsing bugs, the audio helper `pacat-simple-vchan`, `qrexec-daemon` failure handling, and `vchan` and toolstack helpers. Upstream fixed the QubesDB header leak and the missing border (QSB-128)." WITH "On Qubes OS 4.3, upstream fixed the dom0 stack leak in QubesDB headers and the missing 2-pixel border on override-redirect windows (QSB-128). Other patches cover GUI parsing, audio, `qrexec-daemon` failure handling, `vchan` and toolstack helpers."
- REPLACE "Every patch was built with its component's real build system" WITH "Each patch used its component's build system"
- REPLACE "For each patch, the production source failed a deterministic ASan, UBSan, LSan or MSan test before the fix and passed it after." WITH "For each patch, a deterministic ASan, UBSan, LSan or MSan test on production source failed before the fix and passed after."
- REPLACE "## The patches and where they were sent" WITH "## Patches and upstream status"
- REPLACE "The cardinal parser of `qubes-guid -p`" WITH "`qubes-guid -p` cardinal parser"
- REPLACE "The PR contains only the one-line allocation fix; `11330a` also fixes the empty item" WITH "The PR fixes only the allocation in one line; `11330a` also fixes the empty item"
- REPLACE "The NULL dereference was not sent: it is not in 4.3.2." WITH "The NULL dereference wasn't sent because it doesn't affect 4.3.2."
- REPLACE "No submission of the `qubes-core-vchan-xen` files is recorded." WITH "No submission recorded for `qubes-core-vchan-xen`."
- DELETE "The original bundled issues have changed since."
- REPLACE "Live verification on Qubes OS 4.3.2 is in" WITH "Live Qubes OS 4.3.2 tests:"
- REPLACE "So the three `11322-*-main.patch` files are **superseded on `main`**:" WITH "All three `11322-*-main.patch` files are **superseded on `main`**:"
- REPLACE "the combined file and `11322-02` no longer apply there, and `11322-01` still applies but must not be used, because the rebased `s6` file contains it." WITH "the combined file and `11322-02` no longer apply. `11322-01` still applies, but don't use it: the rebased `s6` already includes it."
- REPLACE "These are superseded on the `release4.3` head since `v4.3.4` (`ec6e82998c`, 8 December 2026), where they no longer apply; use the `main` `s6` and `pass2` files there." WITH "Superseded on `release4.3` since `v4.3.4` (`ec6e82998c`, 8 December 2026). They no longer apply there; use the `main` `s6` and `pass2` files."
- REPLACE "At that time `qubes-gui-daemon-4.3.20-1.fc41` was published in R4.3 `current-testing` and `security-testing`, while R4.3 `current` still shipped `4.3.18-1.fc41`." WITH "R4.3 then shipped `qubes-gui-daemon-4.3.20-1.fc41` in `current-testing` and `security-testing`, and `4.3.18-1.fc41` in `current`."
- REPLACE "## Later patches that stack on this folder" WITH "## Later patches to apply on top"

### Reader

1. This is a guide to the verified C userspace patches for Qubes OS 4.3. It tells maintainers which patches still apply, which upstream has replaced, and where to find the test results.

2. QubesDB leaked dom0 stack data in message headers, and some windows lacked their two-pixel security border. Upstream fixed both. Maintainers working on older trees still need to choose the right patches. The user impact of most remaining bugs isn't stated.

3. The README maps each patch to its upstream status, build and sanitizer results, and applicable branches. It gives separate instructions for QubesDB and the GUI daemon where upstream fixes changed which patches to apply.

4. Upstream already includes some fixes, so applying the original patches can fail or duplicate changes. The older files remain available for earlier source trees and existing links.

5. I'd check whether the `main` versions of `s6` and `pass2` actually apply to `release4.3` at `v4.3.4`. The final table mentions a separate `r43` version of `pass2`. I'd also check the GUI daemon patch order on 4.3.20 and which patches the live traces cover.

6. I would have skimmed these sentences:

   > Each patch used its component's build system on Fedora 41 (`gcc 14.3.1` / `clang 19.1.7`, matching the Qubes 4.3 dom0) and Fedora 44 (`gcc 16.2.1` / `clang 22.1.8`, matching the Qubes 4.3 templates), under `-Wall -Wextra -Werror` with zero suppressed warnings.

   > Upstream pull request `#86` of `QubesOS/qubes-core-qubesdb` ("Zero-initialize struct qdb_hdr across client and daemon", the fix for `#11322`) was merged on 5 December 2026.

   > On 5 December 2026 `QubesOS/qubes-gui-daemon` merged its own fixes for `#11316` (`Merge branch 'border-bypass'`, `4d8c2519ec` on `main`, `v4.3.20` `0542143e1b` on `release4.3`) and 9 clipboard metadata and buffer commits (the `w2-5-05` area).

   > R4.3 then shipped `qubes-gui-daemon-4.3.20-1.fc41` in `current-testing` and `security-testing`, and `4.3.18-1.fc41` in `current`.

   > 4.3.20 reached the R4.3 stable repositories on 16 December 2026.

7. There is no collapsed “Testing and verification” section. I'd read the visible “How patches were tested” table and open the logs for the patches I intended to apply, especially where the table reports only `FAIL -> PASS`.

## patches__verified__xen-qemu__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-4/round-2/cut-patches__verified__xen-qemu__README.md` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "These 18 patches fix the Xen `4.19.6-6` / `4.19.6-7` hypervisor, the C `xenstored` and QEMU `9.0.2` in the stubdomains of Qubes OS 4.3.2, plus the shared GUI buffer code." WITH "These 18 patches cover Xen, C `xenstored`, stubdomain QEMU and the shared GUI buffer code."
- REPLACE "The most important is `11325`: after `XENMEM_decrease_reservation`, Xen puts a legacy `ioreq` GFN back into the P2M, which leaves a freed host page mapped, a Ring -1 use-after-free with read and write across domains" WITH "The most important is `11325`: after `XENMEM_decrease_reservation`, Xen restores a legacy `ioreq` GFN to the P2M, leaving a freed host page mapped. This Ring -1 use-after-free allows reads and writes across domains"
- DELETE "No Xen fix or XSA for it exists yet."
- REPLACE "All patches target the Qubes OS 4.3.2 `release4.3` trusted computing base: `xen-4.19.6-6` / `4.19.6-7` with the Qubes R4.3 patches applied, and `qemu-9.0.2` with the R4.3 patches of `qubes-vmm-xen-stubdom-linux` applied." WITH "All patches target the Qubes OS 4.3.2 `release4.3` trusted computing base: `xen-4.19.6-6` / `4.19.6-7` with the Qubes R4.3 patches and `qemu-9.0.2` with the R4.3 patches from `qubes-vmm-xen-stubdom-linux`."
- REPLACE "State on 18 December 2026, from the advisories and" WITH "As of 18 December 2026, from the advisories and"
- REPLACE "Keep it until Qubes `qubes-vmm-xen` rebases past `4.19.6-7`." WITH "Keep it until `qubes-vmm-xen` rebases past `4.19.6-7`."
- REPLACE "Both fix the symptom. Only `staging` has the root fix, non-XSA `1c07278d90`." WITH "Both fix the symptom. Only `staging` fixes the cause (non-XSA `1c07278d90`)."
- REPLACE "The PoD half overlaps upstream `ca76983599`, in Xen 4.20 and later." WITH "The PoD half overlaps upstream `ca76983599` in Xen 4.20 and later."
- REPLACE "The L1 superpage half can't leak foreign references: `p2m_is_special()` guards refuse such ranges, and only the page count of `p2m_ioreq_server` can drift, which needs device-model privilege" WITH "The L1 superpage half can't leak foreign references: `p2m_is_special()` rejects those ranges. Only the `p2m_ioreq_server` page count can drift, and that requires device-model privilege"
- REPLACE "This audit closed both original bundled issues:" WITH "This audit closed both bundled issues:"
- REPLACE "so that connections pinned to a target also drop the `conn->ref_list` request accounting, `conn->delayed`, orphaned transaction keys and `lu_status`." WITH "so connections pinned to a target also drop `conn->ref_list` request accounting, `conn->delayed`, orphaned transaction keys and `lu_status`."
- REPLACE "The split is 11 Xen hypervisor, 1 C `xenstored` and 6 QEMU 9.0.2 / `double-buffer.c` patches." WITH "Of these, 11 cover the Xen hypervisor, 1 C `xenstored` and 6 QEMU 9.0.2 / `double-buffer.c`."
- REPLACE "Each deterministic ASan, UBSan and LSan test linked against the real source failed before the fix and passed after, without `#ifdef FIXED` switches." WITH "Every deterministic ASan, UBSan and LSan test linked to the real source failed before the fix and passed after, without `#ifdef FIXED`."
- REPLACE "Post-fix runs on a booted hypervisor and a live `xenstored`, in an isolated copy-on-write Qubes OS 4.3.2, are in" WITH "For post-fix runs on a booted hypervisor and live `xenstored` in isolated copy-on-write Qubes OS 4.3.2, see"
- REPLACE "For the QEMU `9.0.2` stubdomain, stack the 4 `11326a..d` QEMU patches (plus `11326e` `double-buffer`) with" WITH "For the QEMU `9.0.2` stubdomain, stack the 4 `11326a..d` patches and `11326e` (`double-buffer`) with"

### Reader

1. This is an index and deployment guide for 18 patches to the Qubes OS 4.3.2 Xen, xenstored, QEMU and GUI code. It explains which fixes are already available upstream, which patches to apply together and where to find the test results.

2. Xen can leave a freed host page mapped, allowing reads and writes across domains. This compromises isolation for users running affected Xen configurations. The page doesn't say which guest configurations can trigger it. Several other entries name the affected code without explaining what users experience.

3. The patches address memory safety, access permissions, resource accounting and device emulation bugs. The guide identifies patches to skip on Xen 4.19.6-7, required companion patches and the order for applying later series.

4. Several upstream fixes haven't reached the targeted Qubes packages. The guide recommends upstream fixes where they cover more cases or avoid compatibility problems. It also explains why the xenstored fix needs three companion patches.

5. I'd check whether the instruction to apply all 11 remaining Xen and xenstored patches includes `11327-07`, despite the warning that it may break device models. I'd also check which patches were tested on a running system and where the build results for xenstored and both GUI buffer implementations are recorded. The listed binaries don't establish that coverage.

6. I skimmed these sentences:

   > This audit closed both bundled issues: qubes-issues#11326 (the QEMU and `double-buffer.c` items) on 4 December 2026 without a maintainer reaction, and qubes-issues#11327 (the Xen and `xenstored` items) as not planned.

   > Of these, 11 cover the Xen hypervisor, 1 C `xenstored` and 6 QEMU 9.0.2 / `double-buffer.c`.

   > Then apply `../saturation/s1-xen-boot/`: `20` patches for the R4.3 `Patch 1011` `domctl_lock` leak, the Ring -1 heap out-of-bounds bit write in `bind_pt_irq`, `x86_emulate`, VT-d, `libelf`, `lz4`, `libxenguest`, `pvgrub2` and `grub2` (`37-MEDIUM`).

   > Finally apply `../post-saturation/p1-xen-419/`: `19` patches, `0001`–`0019`, including `0012` for the HVM crash on a straddling vIO-APIC MMIO access in Trace 40 and the required `11327` `xenstored` companions `0010`, `0017` and `0018` (`45-MEDIUM`).

   > For the QEMU `9.0.2` stubdomain, stack the 4 `11326a..d` patches and `11326e` (`double-buffer`) with `../saturation/s2-qemu-stubdom/` (`8` patches, refreshed on 5 December 2026 for strict `git am --whitespace=error`; `38-MEDIUM`) and `../post-saturation/p3-qemu-902/` (`20` patches, `0001`–`0020`, for the `std VGA` CVEs, the stale BMDMA callback of `piix3-ide`, `usb-uas`, xHCI and SCSI; `46-MEDIUM`).

7. There is no collapsed section titled “Testing and verification.” I'd open “Build and sanitizer logs by patch” to check the coverage behind the claim that all 18 patches built cleanly. I'd also follow Traces 32 and 33 to distinguish live testing from sanitizer results.
