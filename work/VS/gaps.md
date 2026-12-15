# Lane VS: completeness sweep, gaps (12 Dec 2026)

Inputs: tracker `faycalbaklouti/qubes-os-security-lab` at `7e0e5a1` (start) and `7f99c9e` (end), the GitHub API (all 343 issues and PRs authored by `faycalbaklouti` at 14:15 UTC; 233 after dropping 4 unrelated personal repos), the shared inbox (45 messages, read-only), `ACTIONS.md` and the manifest. Row-level data is in `inventory.csv` (281 rows: one per upstream submission unit, mail thread, not-sent patch target, forum-guide set and retracted advisory).

Tracker commits from this lane: `d5e1476` (sections 1 and 4, 18 files), `63f322f` (count time fix), `ea23f98` (advisory 55). Every changed sentence is marked "Corrected 12 Dec". No file was renamed and no history was rewritten.

## 1. Claims stronger than their evidence

### Applied in the tracker

| Where | Was | Now (Corrected 12 Dec) | Evidence |
|---|---|---|---|
| Advisory 41, Classification row | "HIGH / complete `dom0` lockscreen & login auth bypass" | "YubiKey factor skipped at `dom0` login ... not a complete bypass, since a configured `login-pass` is still required; only the `dom0` PAM stack was run, with `pamtester`, not the screen locker or `lightdm`" | `proofs/QubesOS__qubes-app-yubikey__empty-key-login` uses a dedicated test PAM service and stand-in token tools |
| Advisory 41, plain-English paragraph and summary item 1 | "unlock the `dom0` screen locker or log in through `lightdm`" stated as shown | same sentence plus "shown with `pamtester` ...; the screen locker and `lightdm` were not run" | same proof |
| `README.md` line 3 | "**405 verified patches**" | adds what "verified" means (harness, container, lab, review) and points to `proofs/` for the end-to-end ones | most of the 405 have no end-to-end run |
| `advisories/README.md` | "closed the deferred duplicate-IP firewall guard (#11365, PR #1011)" | "filed ..."; `#11365` is open, `#1011` not merged, and marmarek said on 11 Dec that `qvm-clone` copying the IP is intended | GitHub state; marmarek's comment on #11365 |
| Advisory 55, reviews row and Classification row | Wyng chain "confirmed end-to-end" and "symlink extraction in `dom0`" | both now say it ran with the real tools against a stand-in for `qubesd` in a private namespace, not on a live dom0 | the review file itself: "dom0 was never contacted, so nothing here is a live-Qubes result" |

### Not applied: public titles that claim more than the tracker does

These are post edits, so they belong to a title or clarity lane with the priority judge, not this lane.

| Item | Title now | Tracker evidence | Suggested |
|---|---|---|---|
| `QubesOS/qubes-issues#11351`, `QubesOS/qubes-gui-daemon#193` | `[sec:high]` | advisory 08 is MEDIUM; lab-assisted (a test program replaced the GUI agent); "no window was made to look like another qube's or dom0's" | `[sec:mid]` |
| `linuxboot/heads#2280` | `[sec:high]` | harness only (real Heads scripts and BusyBox, "not flashed to a board or booted in QEMU") | keep only if the QEMU boot run in batch 2-D shows it; otherwise `[sec:mid]` |
| Advisory 58 (split-gpg2 RSA `[S]` subkey) | tracker says HIGH; `#11366` and `split-gpg2#43` are `[sec:mid]` | bare-metal Trace 56 | decide one rating; the tracker file name stays as is because upstream posts link it |

## 2. Findings that would gain from a live run and lack one

Each batch is self-contained. "Must show" is the observable a before/after run has to produce. All runs follow the end-to-end rules: shipped package versus patched package, a regression check, KSM state recorded, and the proof published under `proofs/`. Recommendations follow rules 7d and 7e (fewer, better PRs).

### Batch 2-A: bare-metal Qubes, Windows qube (the host from `proofs/QubesOS__qubes-core-agent-windows__20` already has one)

| Finding | Upstream | Must show | Worth it? |
|---|---|---|---|
| `qubes.OpenInVM` runs `.exe`/`.bat` sent from another qube | `qubes-issues#11364`, `qubes-core-agent-windows#21` | stock: `qvm-open-in-vm win-qube evil.exe` from a Linux qube starts the program; patched: opens in an editor, does not run | yes, but first rework #21: omeg asked on 10 Dec to drop the extension blocklist for an explicit editor |
| Any local Windows user can get a SYSTEM handle | `qubes-issues#11362`, `qubes-core-agent-windows#19` | as a standard Windows user, obtain the handle on stock; denied with the PR | yes (MEDIUM, opt-in QWT) |
| GUI agent uses a stale screen size before grants | `qubes-gui-agent-windows#15` (approved by omeg) | resolution change in the Windows qube: stock garbage or crash in dom0's window, PR correct | optional; already approved |
| Keycodes outside the keymap | `qubes-gui-agent-windows#16` (approved) | none needed | no run; no impact claimed |

### Batch 2-B: bare-metal Qubes, Linux qubes and dom0

| Finding | Upstream | Must show | Worth it? |
|---|---|---|---|
| usb-proxy passes the frontend VM as the backend of attached devices | `qubes-issues#11379`, `qubes-app-linux-usb-proxy#65` | `qvm-usb attach` then `qvm-usb detach` of a device already attached at start: stock fails or leaves it attached; PR detaches. A real stick in `sys-usb`, or `dummy_hcd` + `g_mass_storage` in `sys-usb` | yes |
| Webcam streams `/dev/video0` on an unsupported port id | `qubes-issues#11380`, `qubes-video-companion#48` | request a non-default port: stock streams video0, PR exits non-zero. `v4l2loopback` in the source qube stands in for a camera | low; run only if cheap |
| IPv6 `nexthdr`/PadN bypass of `qubes-firewall` (opt-in IPv6) | advisory 24 (no artifact) | qube with the `ipv6` feature: crafted packet passes a drop rule on stock, dropped on patch. Also check whether upstream `573c5c057134` already contains the fix (the advisory says the patch matches it) | only if not already upstream |
| `qubes-firewall` stop/restart leak | advisory 05; `qubes-issues#11352` (not ours, filed by emanruse) | `systemctl stop qubes-firewall` in `sys-firewall`: packets to a blocked host pass on stock and are dropped on patch | yes, then offer the patch as a comment on #11352 (nobody has decided not to) |
| Wyng downgrade chain into dom0 | advisory 55; maintainer issue `codeberg tasket/wyng-backup#311` | real `wyng` + `wyng-util-qubes` in dom0 with a forged archive: stock restores attacker metadata, patched refuses | no for now; the maintainer is already mitigating. Run only if he asks |

### Batch 2-C: real Whonix (Qubes-Whonix 18 on bare metal, or Whonix 18 KVM images)

| Finding | Upstream | Must show | Worth it? |
|---|---|---|---|
| `whonix-workstation-firewall` matches non-TCP only for IPv4 | `Whonix/whonix-firewall#21`/`#22` | IPv6 non-TCP from the workstation: leaves on stock, dropped with the PR (`tcpdump` in the gateway) | yes |
| onion-grater profiles allow cross-VM onion control | `Whonix/anon-gw-anonymizer-config#10`/`#11` | second workstation issues `ADD_ONION`/`DEL_ONION` for the first one's service: works on stock, refused with the PR | yes (the `HS_DESC` part already has a live proof, `onion-grater#16`) |
| `replace-ips` follows user symlinks as root | `Whonix/qubes-whonix#10`/`#11` | user symlink under `/home` makes root overwrite a file outside it on stock; not with the PR | yes, cheap |
| `privleap`, `open-link-confirmation`, `systemcheck`, `tor-control-panel` | `Kicksecure/privleap#11`/`#12`, `open-link-confirmation#5`/`#6`, `systemcheck#7`/`#8`, `tor-control-panel#6`/`#7` | each: the harness case on a real Kicksecure/Whonix image | low; all `[bug:low]`, same-qube. Run one shared image pass, or leave |
| Elevated installer searches `CWD`/`%PATH%` | `Whonix/Whonix-Installer#4`/`#5` | needs a Windows host VM; planted `VBoxManage.exe` in the working directory runs elevated on stock, not with the PR | optional (Windows hosts only) |

### Batch 2-D: firmware and boot loaders in QEMU or nested Xen

| Finding | Upstream | Must show | Worth it? |
|---|---|---|---|
| Heads: boot config reaches `eval`/`sed` as root; `cpio ../` overwrite; Restricted Boot offers unsigned ISOs | `linuxboot/heads#2280` (`[sec:high]`) | a Heads QEMU board (for example `qemu-coreboot-fbwhiptail-tpm2`) booting a crafted USB image: a marker command runs as root before the flash lock on stock, not on the patched build; unsigned ISO refused in Restricted Boot | yes; this decides whether `[sec:high]` stands |
| TrenchBoot GRUB Multiboot ELF `p_filesz > p_memsz` / 32-bit wrap | `TrenchBoot/grub#49` | boot a crafted ELF with the TrenchBoot `grub-sl-2.12` tree in QEMU: stock overwrite or crash, fixed build refuses. GNU GRUB already has `proofs/gnu-grub__grub__multiboot-xen-cmdline` | optional; reuse the GNU GRUB setup |
| `landing-zone` PCR18 hashes the stack pointer | `TrenchBoot/landing-zone#78` | needs AMD SKINIT/DRTM; no emulator does this | no; leave as harness-only, issue only |
| Four prepared Xen RFCs: vPIC poll race, vCPU time area, MSI-X descriptor race, grant-table `-EPERM` | not mailed (`verification/xen-recheck-2026-12-12/`) | nested Xen `staging` boot, guest trigger before and after. Fix the wrong `Fixes:` hashes in `H3-xen-boundary/kits/*` first (`c2e285ea0e6c`, `753cb68e653f`) | vCPU time and gnttab: low (no harm to Xen or other domains shown; debug builds only). Mail only what a booted run confirms |

### Batch 2-E: Linux kernel in KVM or nested Xen guests (needed before deciding section 3-A)

| Finding | Must show |
|---|---|
| `11331g` `xen-scsiback` indirect SG validation | KASAN report from a frontend guest's crafted request on stock; none patched (scsiback is opt-in on Qubes) |
| `11331f` and `p2/0007`, `p2/0008` `xen-pciback` op_work and AER paths | KASAN or hang triggered from a guest with a passed-through device |
| `p2/0009`–`0012` blkfront/netfront ring handling | only with a malicious backend; frontends trust backends in Qubes, so likely "not sent" |
| `11331b/c/e` `gntalloc`, `gntdev`, `privcmd`; `p2/0006` | dom0-local or needs root; `p2/0006` is fixed upstream (`7620a997e4`). Likely "not sent" |

### Batch 2-F: FreeBSD (quBSD)

| Finding | Must show |
|---|---|
| `_is_x11_app` host-root `chroot` lead (held, source reading only; corrections row 27) | on the FreeBSD 14.5 KVM setup from `proofs/BawdyAnarchist__quBSD__14`: jail root gets a host-root effect through `_is_x11_app` on stock, not with `#14`. Until then it stays out of the advisories |

Not worth a live run (the container is the real environment): builder and build-host items (`qubes-issues#11385`, `#11386`–`#11388`, `#11390`, `#11391`, `#11392`, `qubes-builderv2#272`/`#273`, `qubes-builder-rpm#161`, `qubes-builder-gentoo#15`, `qubes-gentoo#41`, `qvm-create-windows-qube#102`), and `freedomofpress/securedrop-workstation#2070`/`#2071` (functional; legoktm asked for the PR, which is open).

## 3. Verified findings with no upstream artifact and no recorded reason

Grouped per target project. "Kit" is what a lane needs to prepare. Recommendation first.

### 3-A Linux kernel, Xen drivers (no ledger row covers them)

Files: `linux-kernel/11331b` gntalloc, `11331c` gntdev, `11331e` privcmd, `11331f` pciback, `11331g` scsiback; `post-saturation/p2-linux-618/0006`–`0013`; `saturation/s3` `s3-05` pciback suspend driver data (advisory 10). `11329a`–`d` are withdrawn with retracted 00e, and `11331d` evtchn went out as the kit-02 RFC.

Recommendation: record "not sent" for the dom0-local and frontend-hardening ones (`11331b/c/e`, `p2/0006` fixed upstream, `p2/0009`–`0013`) with that reason. Consider at most one anonymous RFC (scsiback, or pciback AER) and only after batch 2-E shows a guest-triggered KASAN report. Note: on 11 Dec Roger Pau Monné declined to carry an anonymous blkback RFC under his name ("I don't feel comfortable taking your patches under my name"), so acceptance odds are low. Kit: rebase on mainline, KASAN before/after in KVM Xen guests, RFC without `Signed-off-by:` asking a maintainer to take it over.

### 3-B QEMU

Files: `post-saturation/p3-qemu-902/0001`–`0020`, `saturation/s2-qemu-stubdom/03`, `04`, `01c`; `qemu-upstream-master/01`–`03` (kit-05). The recorded reason ("QEMU's `docs/devel/llm-usage.rst` requires human-authored mail and a non-anonymous DCO") is written only for kit-05.

Recommendation: extend the same reason to all QEMU files in the manifest's not-sent table (one row). Exception: `p3/0004` (Qubes GUI surface handling) is Qubes-specific and belongs to the stubdom repos in 3-C.

### 3-C Qubes stubdomain repositories (manifest says only "Pending.")

`qubes-vmm-xen-stubdom-linux` (`s2/02`, `02b`, ecosystem `22`, full-tcb `18`), `qubes-gui-agent-xen-hvm-stubdom` (`s2/01`, `01b`, full-tcb `17`, ecosystem `33`), `qubes-vmm-xen-stubdom-legacy` (ecosystem `32`, end-of-life branch).

Recommendation: the 11 Dec review found the GUI log flood "contained to the qube's own stubdomain". Send at most one PR, and only if a bare-metal run with an HVM qube shows a user-visible failure (for example the stubdomain GUI dying on viewer disconnect, full-tcb `17`). Otherwise record "not sent: contained to the qube's own stubdomain". Do not send the legacy branch.

### 3-D Xen (items the `xen.git` ledger row does not name)

`h10-02-xen-419-physmap-m2p-race.patch` (advisory 22, relabelled "no security impact demonstrated"); `m2-04-xen-419-vchan-socket-proxy.patch` and `11327b` libxenvchan init cleanup (advisory 31; the performance session mailed a `libxenvchan` RFC on 11 Dec, `<179697601127.1478221.11641778781224378619@proton.me>`, so check for overlap); `libxl-qmp-01` (covered by "pending as low priority").

Recommendation: record "not sent: no impact demonstrated" for `h10-02`; fold `m2-04` and `11327b` into the existing libxenvchan thread if they differ, else mark them covered.

### 3-E Qubes small repos still "Pending"

`qubes-anaconda-addon` (1 file; the manifest gives no detail). Kit: identify the change, run the installer in a nested VM before and after, then decide. Likely "not sent: minor" under marmarek's #230 rule.

### 3-F Per-patch accounting inside repositories that do have artifacts

The ledger works per repository, so a repository with any PR counts as contacted even when a given advisory's patch is in none. Advisories with no linked artifact whose repositories do have one: 03, 09, 11, 12, 15, 16, 23, 25, 36. One lane should map each of their patch files to a PR or to a written reason. No new posts are needed for that.

## 4. Upstream state changes not reflected in the tracker

### Applied in `d5e1476` and `ea23f98` (all marked "Corrected 12 Dec")

- 12 Dec submissions missing from the tracker: `qubes-issues#11398` (split-gpg trust, issue only), `#11399` (split from `#11331`; `qubes-core-qrexec#256` now fixes both), `#11400` + `qubes-core-admin#1019` (marmarek: "I recently hit this"), `qubes-app-yubikey#25`, `unman/shaker#38`, `v4l2loopback/v4l2loopback#685`, `codewhitesec/qubes-keepass#14`, `nil0x42/qubes-screenshooter#4`. Recorded in the manifest (4 "Pending" rows plus 13 new log rows), the proofs index, and advisories 07, 28, 39, 41 and 56; `check_index.py` and the 12 Dec issue snapshot now include `#11398`–`#11400`.
- Mails missing from the tracker: usbip stub/vhci RFC `<179707125195...>`, `xenstored` end-to-end follow-up `<179707316281...>`, GRUB follow-up `<179707812793...>` (held for moderation, non-member), Devuan correction `<179707757559...>`, Alpine follow-up `<179707759743...>`.
- Replies: Wyng maintainer opened `codeberg tasket/wyng-backup#311` (advisory 55, manifest); palainp's reviews of `qubes-mirage-firewall#241` and `qubes-mirage-dnshole#12`/`#13` (advisory 62); omeg's approvals of `qubes-gui-agent-windows#15`/`#16` and his blocklist objection on `qubes-core-agent-windows#21` (advisory 40); ben-grande's review of `qusal#148` marked as answered (advisory 56).
- Stale text: advisory 62 said Alpine "were not contacted" (they were mailed); advisory 59 said "No upstream issue or PR is linked here yet" next to `heads#2280`; advisories 26, 62 and 64 said nothing was run live, but later proofs exist (nested Xen `staging`, FreeBSD KVM, Mirage/qusal/rust-vmm/Gizooyx/arkenoi bare metal, Whonix KVM, Debian KVM).
- Counts: README and maintainer-triage README now say 102 `QubesOS/*` PRs (85 open, 7 merged, 10 closed) and 67 `qubes-issues` issues (52 open), at 14:15 UTC.

### Not tracker fixes: hand to the owning lanes

| Item | What changed | Who |
|---|---|---|
| `QubesOS/qubes-issues#11391` | ryrona2 asked at 14:09 UTC whether the UpdateVM can get an unintended but validly signed dom0 package installed | needs a calm, factual reply (no instant reply; rule 7) |
| `QubesOS/qubes-core-agent-windows#21` | omeg wants an explicit editor instead of the blocklist | rework before any further push (rule 7e: wait, maintainer-view review, one revision) |
| `mirage/qubes-mirage-firewall#241` | revision `48746c8` was pushed about 3 hours after palainp's review | for palainp's projects rule 7e asks for at least a day; no further quick pushes |
| usbip v2 mails | two Cc addresses bounce (`karo9@interia.eu`, `k.opasiak@samsung.com`); `sashiko-bot` flags the missing `Signed-off-by:` on every patch | drop the dead Cc from future mails; no reply needed |
| Blkback "halted-ring wait freezable" RFC (performance session, not in this tracker) | Roger Pau Monné: "we can't take a patch without a SoB" and declined to carry it | record in the performance session's tracker |
| Performance and feature PRs (`qubes-core-admin#1006`, `qubes-core-agent-linux#703`, `#706`, `#709`, `qubes-core-admin-client#540`, `qubes-core-qrexec#258`, `qubes-linux-utils#155` merged) | ben-grande asked to split `#1006`; valpackett reviewed `#703` | performance session, not this tracker |
