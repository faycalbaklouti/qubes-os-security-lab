# Tracker corrections collected from lanes (to apply in the final integration pass)

## From lane A (coverage)
- XSA-549 (2026-12-11, `0822fd6794`) fixes the bug of advisory 45 (vIOAPIC MMIO straddle) and RFC kit-04-xen-02; credits AMD automated scan / Anthropic OSS-Scanner (not this audit). Not yet in qubes-vmm-xen release4.3 or main.
- XSA-550 (compat XENMEM_increase_reservation BUG, `5bbc5247c3`) and XSA-551 (PV NULL cpu_policy, `2bd1a40c2a`); XSA-548 (soft reset shared info). Map to our items via lane N1/H3 results.
- Coverage ledger: 369 records; nothing shipped in R4.3 unaudited; 28 not-audited repos are not built for R4.3 (EOL R4.2 or older, archived, infra). Publish the ledger summary.
- `QubesOS/qubes-vhost-frontend` (history rewritten) and `QubesOS/xen` `dev-qubes` (56 commits) were partial: results from lanes N1/N3.

## From lane L1a
- Advisory 41 (yubikey) and 42 (remote-support): applied on the calibration branch (`33ac24a`).

## From lane L3b
- Advisory 65 row 7 and `TrenchBoot/grub#49`: the `slrt.c` bug is fixed on TrenchBoot's maintained `tb-dev` branch by `d1abbefce` (2025-02-18); it remains only on the frozen `grub-sl-2.12-v16` branch. Edit #49 in place (our issue) and fix the advisory.
- v4l2loopback moved from `umlaeute/v4l2loopback` to `v4l2loopback/v4l2loopback` on GitHub; update links.
- The new minimal shared-folders patch also closes the "two overlapping grants" case the older published patch left open.
- Rows in "Not sent upstream, and why": qubes-sync (port 873 dropped by input firewall; dormant), split-git (fetch broken since 2018; not built for R4.3), qubes-tunnel (fails closed; nftables port pending upstream #71/#76), bridge-device (maintainer PR #3 already fixes), TrouSerS (no activity since 2020; crash-only), TrenchBoot grub/landing-zone (real-name sign-off; landing-zone unmaintained).

## From lane L3a
- Rudd-O/qubes-vpn (unmaintained since 2017, no licence), tasket/Qubes-vpn-support (covered by open community PR #71), Qubes-VM-hardening (archived), evq nixos sshd (hardening only), CertainLach GetDate (project AGENTS.md requires naming the model in commits; conflicts with our no-model-names rule).

## From lane F
- Manifest mail table and missing threads: applied on the calibration branch (`63621a9`).

## From lane H3 (Xen boundary items)
- `11327-03` compat memory: fixed upstream by XSA-550 (`5bbc5247c3fb`; 4.19 backport `272fc1e923`); `11327-05` PV soft interrupt: fixed by XSA-551 (`2bd1a40c2a34`; 4.19 `43da705865`). Both credit AMD scan / Anthropic OSS-Scanner; our patches were public from 3 Dec; do not claim credit.
- Advisory 00c (now `advisories/retracted/RETRACTED-00c-...`): reduce claims for `11327-02` (only a stale write established, not foreign-memory corruption) and `11327-09` (`-EPERM` reaches `ASSERT_UNREACHABLE()`, debug builds only; read-only half only affects the guest itself).
- Advisory 22 (`h10-02` physmap M2P race): relabel "no security impact demonstrated" (interleaving possible, no harm to Xen or another domain found).
- `11327-08` L1 superpage: foreign-reference leak refuted by `p2m_is_special()` guards; correct the text.
- hvm-mmio RFC (kit-04-xen-02, `<179702196653.2145731.1021571642061709653@proton.me>`) superseded by XSA-549 (`0822fd6794ae`); ioreq and pt_irq RFCs not superseded (still apply to staging).

## From lane H1 (xenstored)
- Bundle 03 split: two fixes sent as kit `01-xenstored-release-stubdom-uaf` (do_release stub target dangling; domain_conn_reset conn->in); other 7 parts dropped with reasons (`publish/xenstored-bundle-03-parts-not-sent.md`). Advisories 26 and 60 must point to the kit and the new notes instead of the bundle.
- Mailed 04..08 and 11 apply independently on staging `fd1959f8f6f5`.

## From lane N1 (Xen/kernel freshness) — exact wording in `/srv/qubes-lab/runs/completion-20261212/N1-xen-fresh/xsa-mapping.md`
1. Advisory 45: fixed by XSA-549 (CVE-2026-142566, `0822fd6794` / 4.19 `37d0932fff`); found independently (credits AMD automated scan / Anthropic OSS-Scanner), not credited to this audit; upstream fix preferred (ours still crashes the guest; upstream refuses the access).
2. `patches/verified/xen-qemu/README.md`: `11327-03` superseded by XSA-550, `11327-05` by XSA-551 (upstream fixes 3 more emulation paths: prefer upstream); overlap notes for `11327-07` (`fefe9682f9`, prefer upstream: ours refuses enabling an ioreq server before pages are mapped, may break some device models), `11327-08` PoD part (`ca76983599`), `s1/0006` (`867580e850`). `11327-04` = XSA-548 symptom; root cause fixed by non-XSA `1c07278d90`.
3. `verification/verified-patches/xen-upstream-staging-2026-12-10.md` and retracted `00f`: XSA check "through XSA-551"; `staging-02` / `stable-4.19-02` fixed in XSA-549.
4. `advisories/README.md` (~line 50): "XSA-544..548" -> "XSA-544..551".
5. `00a`: not fixed by `1c07278d90` (ioreq pages are ordinary guest RAM); still unfixed in `staging` `fd1959f8f6`.
6. Advisory 37: `dev-qubes` `0bc9cd4722` repeats the domctl lock leak and adds a `domid_free()` ASSERT failure on debug hypervisors (harness `harness-domid/run-devqubes.log`); only dom0 can trigger; `main`'s 4.22 version is correct; no new PR.
7. WORKAROUNDS: add the user-facing table from `qubes-packaging-status.md` (R4.3 Xen 4.19.6-7 has XSA-543 but not 542/548/549/550/551, all host DoS; Qubes' XSA tracker classes DoS as not security; kernel XSA-545/547 not carried in any branch yet; fixes only in mainline `a05103f55401`).
8. Advisory 26 correction: by source reading XSA-548 is reachable on Qubes HVM qubes (libxl issues the soft reset before the `qemu-save` rename failure that advisory 26 relies on). Not tested live.

## From lanes N4 / S (quBSD)
- quBSD PR #14 still covers all of #13 after upstream's `qb-cmd` rewrite (`f433e66`); its own `.Xresources` check had a race (harness: jail read back a host hash line), closed by `86d7cc8`.
- Unconfirmed lead (source reading only, needs a live FreeBSD/quBSD test; do not claim impact): `_is_x11_app` probes the jail root with host-root `chroot` instead of `jexec`; with `SCHG=none` or a planted `/var/run/ld-elf.so.hints` it may run jail-supplied code as host root.
- `QubesOS/qubes-builder-github` is retired for R4.3 (v1 builder plugin; R4.2+ use builderv2's `Upload-component`; replacement `qubes-builderv2-github` was audited at `4d5630ed`).

## From lane L3c
- 11 "not sent" reasons in `/srv/qubes-lab/runs/completion-20261212/L3c-community-13/tracker-notes.md` (Contents read-only since 2023; qcrypt dom0-on-dom0; network-server typo no effect; url-redirector no leak shown; qubes-wireguard tidying; kushaldas/qubes_ansible superseded by QubesOS/qubes-ansible; QubesOS-Scripts URLs all 200; securedrop-client hardening with private-report policy; keyring CI issues tracked by FPF #52/#54; tfc DoS out of its threat model; git-remote-qubes assert only under -O).

## From lane I (qusal#148)
- Advisory 62 qusal row: downgrade "HIGH, VPN kill switch bypass" to hardening/LOW (ben-grande: a compromised sys-wireguard can pick any single endpoint anyway; the fix only stops widening to all hosts/ports). SshAgent opcode filter: dropped from #148, belongs upstream (record as "not sent: maintainer prefers an upstream filter").
- Patch `ecosystem-xenstored-20261211/53-qusal-...-v2.diff` and our issue #147 item 4 used `property-*:audiovm`; qrexec policy rejects `:`; correct spelling `property-pre-set_audiovm` etc. (#147 edited in place 12 Dec; replace patch 53 with the #148 head `5d329b7a16` diff). The `pre-` events are needed (live check on 4.3.53: only `property-pre-set` reaches the old audio qube).

## From lane H2 (Xen tools/boot, GRUB, win-pv)
- GRUB moved (March 2026) to merge requests on gitlab.freedesktop.org/gnu-grub/grub; old grub-devel on lists.gnu.org no longer takes patches. Our 12 Dec Multiboot RFC went to the old list (not archived). GRUB Multiboot ELF and `kern/xen/cmdline` alloc fixes: blocked on a freedesktop GitLab account (issue asking a maintainer to carry the patch); record as blocked.
- WinPV: qwt-09 xeniface WMI bounds and s7 xeniface/xenbus/xenvif patches are SUPERSEDED hunk by hunk (Mounah's xeniface series merged `9a029c7`..`e2ae4b0` on 11 Dec; xenbus 1/2 upstream `b1ca5ca`, 2/2 covered by Rafał Wojdyła's v3 1/2; xenvif covered by Tu Dinh's v2 01/02/03/07).
- Xen boot/hardening verdicts: p1/0016 MTRR save SEND (real bug since 4.12, live read-only xen-hvmctx evidence); s1/0003 half, s1/0004, p1/0015, libxl-qmp-01, m2-04 EAGAIN SEND_LOW; s1/0001, s1/0002, s1/0003 fault-index half, p1/0002, p1/0004 HOLD (impact not established); s1/0007, p1/0006-0009, 0019 HOLD (decompressor series should sync with Linux `b822ad8d702d`, `d4dba3b9c03a`, `69919be2b93e`); s1/0005, 0008, 0009, 0011, 0013, 0014, 0015, p1/0011 DROP (dom0-trusted input, dead paths, impossible hardware cases); s1/0010 FIXED_UPSTREAM (`38492dc098`).

## From lane L1c (QubesOS apps)
- New: qubes-ctap 2.0.8 (`0df9e9b`) broke sign-in with a second registered key through the CTAP proxy (only the key holding the first listed credential works); harness with real python-fido2 2.2.1; SUBMIT issue+PR.
- pdf-converter: EXDEV archiving failure (USB/tmpfs source; untrusted original left beside the trusted copy) and "Pages:" in metadata breaks conversion: SUBMIT issue+PR each, [low priority].
- split-ssh: one client can remove/lock/add keys for all clients of one shared agent; design gap (no isolation promise); ISSUE_ONLY design question, [low priority].
- Not sent with reasons: u2f s6/h07/p5 (duplicates qubes-issues#10981, #11131, app-u2f#42/#44; same-qube only), pdf-converter rest (no impact beyond design), split-ssh 1-2/5 + s6 (`-P ""` breaks PKCS#11 users; same-qube), input-proxy frontiers/p5/s4 (no gain beyond design; kernel drops codes; overlaps input-proxy#43).

## GRUB route (12 Dec)
- Advisory 65 line 3 links the GRUB RFC on lore.kernel.org, which does not archive grub-devel: replace with "sent to the old grub-devel@gnu.org list (no longer takes patches)" and add the 12 Dec mail to grub-devel@lists.freedesktop.org with the 4 current maintainers Cc'd: `<179706402945.2837119.16591537542667985791@proton.me>` (patch 1 Multiboot ELF, patch 2 kern/xen/cmdline allocation checks; GRUB master `3f18b9a49`).
- GRUB maintainers now: Leo Sandoval, Marta Lewandowska, Alex Burmashev, Vladimir Serbinenko; Daniel Kiper is a past maintainer.

## From lane N2 (core fresh)
- New upstream core commits: no security bug; `a1bc31ab` docs regression on release4.3 (our #1018 restores it); `e26d1027` logs 10-16 lines per failed qube call (low concern, not sent).
- Advisory 42: the PCI `permissive=False` fix (`2ae2cf76`, our #1009) is on `main` only; R4.3 installs still treat `permissive=False` as on until a backport.

## From lane R (#253 live)
- `qubes-core-admin-linux#253` udev rule run live in the lab dom0 (kernel 6.18.64, systemd 256.17): limit 1024 -> 65536 on `add`; a custom 2048 kept; `change` ignored; rule removed and limit restored afterwards.

## Standing rules (12 Dec)
- Mirror the new end-to-end-proof rule into the tracker's public `AGENTS.md` (section 3, "Strict verification"): every patch is tested end to end in its real environment before submission, and each submission links its published proof (commands, versions, before/after output, screenshots for anything visible).

## From lane J2
- qubes-app-u2f multi-credential sign-in bug (qubes-ctap 2.0.8 `0df9e9b`): NOT new; reported with a fix by maceodoumene on `QubesOS/qubes-app-u2f#43` (25 Nov), acknowledged by piotrbartman; record as "known upstream, not sent". Our harness reproduces it.

## From lane J1
- split-gpg (`--trusted-key` trustdb poisoning): `gpg --update-trustdb` does NOT clear the planted trust on GnuPG 2.4.5/2.4.7; the published WORKAROUNDS self-check prints nothing after poisoning; correct cleanup is resetting the key's ownertrust (`--import-ownertrust`). Fix advisory 07, WORKAROUNDS, and the kit texts (lane K1a re-tests and writes the corrected text).

## From lane XK-rev (Xen kits)
- Hallucinated Fixes hashes in our kits: `c2e285ea0e6c` -> `c2e285ea0e6d`; `753cb68e653f` -> `753cb68e6530`. Check the tracker's copies of these patches for the same wrong hashes.

## From lane N3v (qubes-vhost-frontend)
- Three bugs at `xenbus` head `890f0694ddef` confirmed with a harness (unmodified crate under `cargo test`, LD_PRELOAD stand-in for `/dev/xen/*`, in-process xenstored): event channel dropped at the end of `XenDevice::setup` (daemon side real; guest effect unproven), guest MMIO writes panic the per-guest thread (availability of the qube's own device), and cross-guest effects through the shared `XenFrontend.guests` (device add/remove stall or deadlock for all qubes until restart; already-connected devices keep working). No confidentiality/integrity/memory-safety effect. Nobody on Qubes OS 4.3 is affected (unreleased preview code; needs unpublished dom0/guest kernel patches). Not sent: hold until the preview is public, then re-run and file the cross-guest issue first. Corrections to the earlier report: `QUEUE_NUM=0x00100400` does not panic (only over-maps the guest's own grants), `0x01000400` does; the `mmio.rs:382` subtraction wraps in release builds without a panic. Texts: `/srv/qubes-lab/runs/completion-20261212/N3v-verify/tracker-proposal.md`.

## Applied 12 Dec (lane T2)
- Lane I items: advisory 62 qusal WireGuard row now LOW hardening, no security impact demonstrated, moved from rank 4 to 12; SshAgent row marked as left for an upstream filter; patch 53 v3 and qusal#147 item 4 already used `_` (issue edited 08:24, not edited again).
- Lane M items: Devuan audit doc (fail-open numbers, /home flags, deb.devuan.org mirror), patches 05 and 07 replaced by v2, advisory 62 Alpine rows (git-remote-qubes and builder live-confirmed, qubes-vm-core patch 39 withdrawn, input-proxy reason corrected, patch 40 message corrected). Proofs: proofs/waterfish__allinone__mail-series/, proofs/ayakael__qports__mail-series/.
