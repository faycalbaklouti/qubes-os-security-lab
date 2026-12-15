# Held: EXP-U3-ver-xen-efi-install-pr (judge lane JQ13-U3, 12 Dec 2026)

Verdict: **held (option c). No PR and no qubes-issues ticket today.**

Live state of QubesOS/qubes-core-admin-linux, checked 12 Dec 2026: we have four open PRs there, #250 (10 Dec),
#251 (10 Dec), #253 (11 Dec) and #254 (12 Dec). None of them has a maintainer comment or review yet, only
codecov bots. #252 is besendorf's. `main` is still `f2120f69f8`, and there's no duplicate issue or PR about
efibootmgr 18 or `xen.cfg` not being updated.

Why hold rather than (a) or (b):
- **Who it affects.** Only dom0s that the firmware boots straight into `xen.efi`. R4.1+ installers use GRUB on UEFI,
  and the R4.0 to R4.1 upgrade moves the entry to `grubx64.efi`. The failure is silent and real, but it isn't urgent,
  and it has gone unreported since R4.2.
- **Pacing (7d/7e, marmarek on #230, ben: "Less PRs, but more quality").** A fifth untriaged PR from us in the same
  repo within three days, for a `[bug:low]` that hits very few users, is the review-queue load marmarek warned about.
  An issue instead (a) wouldn't help: it's still one more item in their queue. ben also said the PR explains things
  better than model-written issue text, and the real question here ("drop the plugin or take the 5-line fix?") reads
  best next to the diff.
- **End-to-end bar (6a).** The run used Qubes' `xen.efi` 4.19.6 and the shipped 4.3.26 plugin, but on a Fedora 41
  dom0, not a Qubes R4.3.2 dom0. That gap can be closed: a nested R4.3.2 lab VM under OVMF with an `efibootmgr -c`
  entry for `\EFI\qubes\xen.efi` would let us run the real `qubes-core-dom0-linux-kernel-install` package through a
  real dom0 kernel update. Rule 6a says to close that kind of blocker before submitting.

Clarity notes for the eventual PR: the visible part is already good. The lead is plain, the two `efibootmgr -v` lines
are decisive, the table covers before and after, the untested scope is stated, and it asks whether to drop the
plugin. Before posting:
1. Replace "dom0 is Fedora 41 ... not a full Qubes install" with the R4.3.2 nested-lab result once it exists.
2. Keep the folds to three: before, after, and regression (old efibootmgr format plus GRUB). Leave the efivar matrix
   and custom-dir runs behind the proof link. The body is 25.6 KB now.
3. Keep `Written with AI assistance.` as the last line. The draft already ends with it.
4. Sign with C639016166787AC6. Keep the patch's commit message and add the Co-authored-by trailer.

Unblock (all three):
1. At least two of #250, #251, #253 and #254 have a maintainer response (review, merge, close or label), or a
   maintainer says they're fine with more PRs.
2. A real R4.3.2 dom0 run as described above (before: `xen.cfg` unchanged; after: new kernel added, boots, old one
   removed), published in the tracker.
3. `main` re-checked: plugin unchanged, no one else fixed or removed it.

Then open the PR against `main` as `kernel-install: find the xen.efi directory with efibootmgr 18 [bug:low]`, with
no separate qubes-issues ticket. If a maintainer says direct `xen.efi` boot is unsupported, send a PR that removes
the plugin instead, or drop the item.

Kit: `EXP-U3-ver/0001-kernel-install-find-xen.efi-directory-with-efibootmg.patch`, `EXP-U3-ver/planned/xen-efi-pr-*`.
Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/06e42d48699105fbe859b1ed9e23cfc1d252da57/proofs/QubesOS__qubes-core-admin-linux__xen-efi-install-efibootmgr18/README.md
