# Security reports and workarounds

These independent, AI-assisted Qubes OS 4.3.2 audit reports are **not official Qubes Security Bulletins**. Each report distinguishes live results from source checks and standalone models.

Install the [official Qubes updates][readme-1a] first, then [check your system and apply tested workarounds][workarounds-here]. The [ranked overview][ranked] lists the most important live observations first, and [where the findings stand upstream](UPSTREAM-STATUS.md) gives the current upstream state of every confirmed security finding.

> **Confidentiality:** This audit used third-party AI services. Material shared with them and published here cannot be treated as confidential. See the [security and disclosure guidance][security].

## The five folders

| Folder | What it holds |
|---|---|
| [`01` Qubes threat-model reports][adv-01] | 9 reports: effects shown live on Qubes OS 4.3.2 in a default or very common setup |
| [`02` Outside folder 01: hardening and opt-in][adv-02] | 87 reports: hardening bugs outside the threat model, opt-in components and other findings excluded from folder `01`. |
| [`03` Community VPN guides and custom VPN qubes][adv-03] | 3 reports: leak audits of popular Qubes Forum guides, with fail-closed reference configurations |
| [`04` Community projects][adv-04] | 11 reports: security findings in community projects that run on Qubes OS, rated under each project's own trust model |
| [Retracted reports][adv-retracted] | 7 former advisories |

Counts as of 18 December 2026.

### Folder 01: Qubes threat-model reports

See the [ranked overview][ranked], ranks 1 to 5 and 7 to 10, for evidence and fixes.

| Report | What was shown live |
|---|---|
| [00a-HIGH][a1-00a] | A compromised device-model stubdomain of `sys-usb` or `sys-net` can leave its paired HVM qube with read and write access to a host page that Xen has freed and given to another qube. The lab gave root in `sys-usb-dm` and assisted the dom0 execution. No unassisted guest-to-dom0 chain was shown. |
| [04-HIGH][a1-04] | Named disposables lose their inherited firewall rules after `qubesd` restarts. |
| [01-HIGH][a1-01] | The `xen-blkback` driver in dom0 uses a freed pointer on unbind. |
| [02-HIGH][a1-02] | Popup windows appear without the colored border. |
| [05-HIGH][a1-05h] | A qube keeps receiving microphone audio after the microphone is detached. The test used audio injected in dom0, not a physical microphone. |
| [05-MEDIUM][a1-05m] | A temporary allow rule stays active past its deadline if `qubesd` restarts before it expires. |
| [07-MEDIUM][a1-07] | An active `ping` and TCP `conntrack` entries survive firewall tightening. |
| [08-MEDIUM][a1-08] | A compromised qube covers the `[qube-name]` text and three sides of the colored frame of its own window on the default Xfce desktop (lab-assisted, [Trace 42][t42] and [Trace 43][t43]). |
| [06-MEDIUM][a1-06] | `xen-netback` panics in an isolated throwaway net qube. |

The [pre-fix Qubes 4.3.2 traces][traces] list the package versions tested. The fixes are split patches in [`patches/verified/`][patches], with live post-fix traces on Qubes 4.3.2 ([Traces 26 to 35][traces], [42][t42] and [43][t43], and the bare-metal [Trace 57][t57]).

### Folder 02: outside folder 01, hardening and opt-in

This folder holds hardening bugs outside the Qubes threat model, and issues inside it whose evidence or impact falls short of folder `01`. Some reports passed all three checks for folder `01` but stayed here after review. The [precedent mapping][readme-map] explains why. Placement reflects this repository's criteria, not Qubes' assessment: QSB-127 covers [04-MEDIUM][a2-04]. Examples are the [QubesDB header leak from dom0 userspace][a2-18], the [firewall lag of preloaded disposables][a2-01], the [app-icon path traversal][a2-21], and memory-safety bugs in the GUI, audio, `qrexec` and kernel code. The [Xen IO-APIC crash][a2-45] lets a compromised HVM qube stop the whole computer, is rated HIGH as an upstream Xen denial of service, and was shown only in an isolated nested-Xen test machine.

Five reports were added on 15 December: [67-LOW][a2-67-low], [67-MEDIUM-OPTIN][a2-67-medium], [69-LOW-OPTIN][a2-69], [75-LOW][a2-75] and [76-MEDIUM-OPTIN][a2-76]. Sixteen more were added on 16 December: [66-MEDIUM][a2-66], [77-LOW][a2-77], [78-LOW][a2-78], [79-LOW-UPSTREAM][a2-79], [80-HIGH-UPSTREAM][a2-80], [81-HIGH-UPSTREAM][a2-81], [82-LOW-OPTIN-UPSTREAM][a2-82], [83-MEDIUM][a2-83], [84-LOW-OPTIN][a2-84], [85-MEDIUM][a2-85], [86-LOW][a2-86], [87-LOW][a2-87-low], [87-MEDIUM-OPTIN][a2-87-medium], [88-LOW-OPTIN][a2-88], [89-LOW-OPTIN][a2-89] and [90-MEDIUM-OPTIN][a2-90]. [91-MEDIUM][a2-91] followed on 17 December and [92-LOW-OPTIN][a2-92] on 18 December. The [folder index][adv-02] describes each.

Each report's proof section distinguishes live tests, harness runs and source review. For bugs within one qube, note that `%qubes` members already have passwordless root for all commands in a default dom0 and qubes with passwordless root (`NOPASSWD: ALL` in `/etc/sudoers.d/qubes`).

### Folder 03: community VPN guides and custom VPN qubes

The audit covered the 23 most viewed Qubes Forum guides for VPN and `sys-dns` qubes (285k views). Live tests confirmed four leaks: topics 35168, 19141 (GUI), 3354 (OpenVPN GUI) and 13749 (`sys-dns`, [Trace 45][t45]). The folder also has model cross-references for third-party community VPN packages, and for forwarding in a user-made VPN qube under the upstream `qubes-ipv4/6.nft` rules ([#11320][a3-03]).

Evidence and fixes: live packet captures of the VPN and `sys-dns` setups, the [fail-closed drop-in rules for DNS and VPN qubes][w-21], and the [forward fix of `#11320`][p-core-python], verified live in [Trace 28][t28]. Default Qubes networking and `sys-whonix` are not affected.

### Folder 04: community projects

Added on 15 December 2026, this folder covers third-party and community projects, not Qubes OS itself. All three [qubes-mcp][qubes-mcp] 1.2.0 findings were shown live on bare-metal Qubes OS 4.3.2 and were reported to the project on 17 December 2026. [01-MEDIUM][a4-01] covers the first two tester drops of the community OpenBSD 8.0 template, which lack OpenBSD's fix for a DNS resolver buffer overflow. Seven more reports followed on 16 to 18 December, about SeaBIOS, qubes-salt-config, qubes-air, the fwupd Qubes tools, Heads, SecureDrop Workstation and virglrenderer. The [folder 04 index][adv-04] lists all eleven with their fix state. Earlier findings in community projects are in folder `02` and on the audit pages linked from that index.

### Retracted reports

The seven retracted advisories are: `00b`, `00c`, `00e`, `00f`, `03` and `06` from folder `01`, and `19` from folder `02`. No security impact was demonstrated for them, and they moved out of the ranked folders on 12 December 2026.

## Did the tests show control of the instruction pointer after patching?

No. With the verified patches applied, all 31 suites report `PC_CONTROLLED = 0` in the tested models and binaries. [Trace 46][t46] and [Trace 47][t47] of 9 and 10 December record those runs. They cover the findings analyzed in the 73 advisories then available: 66 in folders `01` to `03` and 7 later retracted. Before patching, cross-boundary control of the CPU instruction pointer (`PC` / `RIP`) was not observed in 69 of those 73 advisories.

Each of the 66 older reports links to its check using standalone C and Python harnesses and ELF disassembly. The 44 reports added after those runs have no such check: [05-HIGH][a1-05h], Advisories 57 to 65, the 23 reports of 15 to 18 December in folder `02`, and the eleven of folder `04`. See the [runnable suite][pc-suite] and [full ledger][pc-ledger] for the 12 mechanisms `M1` to `M12`. The four advisories with a pre-fix path are:

| Advisory | Pre-fix path, and how far it was tested |
|---|---|
| [00a-HIGH][a1-00a] | A reassigned host page, shown live with root in `sys-usb-dm` given by the lab and with lab-assisted dom0 execution. No unassisted guest-to-dom0 chain was shown. `ioreq` itself has 0 indirect branches. Proof 19 models it as reaching a Xen `vcpu` timer callback before the fix. That step was not tested on a live hypervisor. |
| [00c-CRITICAL][ar-00c], retracted | `#11327-01` / XSA-543 / QSB-126: a modeled stale writable grant mapping across domains. Not tested live here. |
| [40-MEDIUM-OPTIN][a2-40], opt-in | In Linux harnesses: a mock `ShellExecuteExW` chain through the permissive named pipe of Qubes Windows Tools to `SYSTEM`, and a 2-step grant-revoke chain in the Windows PV drivers (`Attempt == 101`) that reuses a page. Later live tests in a Windows 11 qube showed individual QWT steps, not the full chain. |
| [53-HIGH-OPTIN][a2-53], build hosts only | On a `qubes-builderv2` build host, `git` ran helpers from the `.git/config` of an already compromised fetch cage, only when the developer ran `qb package diff` by hand. Outside the TCB of an end-user Qubes R4.3 system. |

The [overview][readme-pc] details all five paths.

## Withdrawn claims, and the source bugs that remain

Three early attack-chain claims were withdrawn. The verified patch suite fixes the confirmed source bugs.

### QEMU stubdomain and Linux frontends

This covers the closed [#11326][i11326] and [#11329][i11329], the frontends that face an untrusted backend. The default-install CRITICAL and QSB labels, the invalid `-DFIXED=0` [Trace 20][t20] and patches 11 to 13, 15 and 18 to 21 are withdrawn ([detailed correction][corr-qemu]).

All 9 C bugs are verified in upstream source. The [fixes][patches] were built with `-Werror` and tested under ASan and UBSan.

| Component | Source bugs with a verified fix |
|---|---|
| QEMU 9.0.2, as deployed | The `dirty_bitmap` capacity in `xen-hvm.c`, chained lookup and invalidation in `xen-mapcache.c`, and `lsi53c895a.c` |
| `qubes-gui-daemon` | The reconnect leak and stale count in `double-buffer.c` |
| Linux 6.18.64 | The shared-ring double fetch in `xen-netfront.c`, the use-after-free in `vhci_tx.c`, the out-of-bounds `memmove` in `usbip_pad_iso`, the `grants_used` double free and `BLKIF_OP_DISCARD` in `xen-blkfront.c`, and `usbip_recv_xbuff` |

### Xen 4.19.6 ring -1 and the C `xenstored`

Closed issue: [#11327][i11327]. The historical `00c` and `00f` QSB labels and the broken post-fix runs 02 to 04 of [Trace 18][t18] are withdrawn ([evidence notes][notes-11327]).

[`patches/verified/xen-qemu/`][p-xen-qemu] holds fixes for all 7 Xen 4.19.6 hypervisor source bugs and for both use-after-free bugs in the C `xenstored`, built with `-Werror` and tested under ASan. On Qubes 4.3 three `libxl` patches block the soft-reset path of the C `xenstored`: `0612`, `1003` and `0618`.

Xen `4.19.6-7` (XSA-543 / [QSB-126][qsb-126], 4 December 2026) includes only the `11327-01` fix, and the other Xen fixes still apply on it. Other Xen advisories match these defects: XSA-542 as `11327-06`, XSA-548 as `11327-04`, XSA-550 as `11327-03` and, in part, XSA-551 as `11327-05` ([mapping][xen-mapping]). XSA-552 of 15 December fixes the race that `11327-02` fixes ([retracted 00c][ar-00c]).

### Paranoid backup restore and device policy

Closed issues: [#11317][i11317] and [#11323][ar-19]. The bulletin-level claim of an unassisted chain from a malicious archive to a child qube is withdrawn ([note on the bounded Trace 14 observation][note-11317]).

All narrower source defects in `qubes-core-admin` and `admin-client` are fixed in [`patches/verified/core-python/`][p-core-python]: the protected-tag bypass in `on_tag_add`, tag and feature filtering on restore, and the firewall overwrite with a duplicate IP. `#11323` was closed upstream as intended behavior.

### Do not apply withdrawn patches

Read [WITHDRAWN.md][withdrawn] before you test any diff. Check the [maintainer triage matrix][triage] and the [review-only candidates][candidates] (`11318`, `11320`, `11324`) too. The [traces][traces] and [reproducers][reproducers] document each test's scope. Run the reproducers that panic a kernel only in a disposable pair of guest and net qube.

## Official Qubes bulletins that match these reports

The Qubes Security Team has published QSB-001 to QSB-132 in `qubes-secpack`, whose main branch was at `32b11ee` on 18 December 2026. Seven bulletins match these reports:

| Bulletin | What it matches here |
|---|---|
| [QSB-126][qsb-126] | XSA-543, the Xen grant-unmap check of patch `11327-01`. |
| [QSB-127][qsb-127] | Global clipboard injection ([04-MEDIUM][a2-04]). It credits hippalecryon, then faycalbaklouti. |
| [QSB-128][qsb-128] | The window-border bypass of `#11316` ([02-HIGH][a1-02]). It credits faycalbaklouti. |
| [QSB-129][qsb-129] | XSA-544 and XSA-546. It fixes the bugs in [01-HIGH][a1-01] and [06-MEDIUM][a1-06]. Both Qubes issues, `#11315` and `#11328`, are closed as completed. This audit claims no credit. |
| [QSB-130][qsb-130] | XSA-537 and XSA-538, found by the Xen Project and described in [80-HIGH-UPSTREAM][a2-80] and [81-HIGH-UPSTREAM][a2-81]. |
| [QSB-131][qsb-131] | XSA-552, the race on the vCPU time area that patch `11327-02` fixes ([retracted 00c][ar-00c]). |
| [QSB-132][qsb-132] | The title-bar and frame cover of `#11351` ([08-MEDIUM][a1-08]), fixed in `qubes-gui-daemon` 4.3.21. |

Other close precedents include:

| Kind of bug | Bulletins |
|---|---|
| Disposables with unexpected network access | [QSB-047][qsb-047] |
| Override-redirect window bugs | [QSB-072][qsb-072], [QSB-073][qsb-073] |
| A qube attacking the kernel of its service qube | [QSB-042][qsb-042], [QSB-092][qsb-092] |
| Hypervisor bugs reachable from a device-model stubdomain | [QSB-115][qsb-115], [QSB-088][qsb-088] |

A matching precedent alone does not move a report into the threat-model folder here. That folder also needs a default or very common setup, a live before-and-after run on Qubes OS 4.3.2, and a finished hostile review by both review models, which the [review record][readme-review] names. See the [overview][readme-map] and [folder `02` index][a2-index-bulletins] for the full mapping.

## Status changes by date

The [submissions page][submissions] tracks every issue and pull request this audit opened. The [ranked overview][ranked] tracks findings.

<details>
<summary>4 and 5 December 2026: Xen XSA-543, the GUI daemon update 4.3.20, a Whonix fix</summary>

Xen: XSA-543 / [QSB-126][qsb-126] of 4 December fixes the grant-unmap check that this repository tracked as `11327-01`. Xen `4.19.6-7` adds only XSA-543, and it was then in R4.3 `security-testing`. See [workarounds §0E][w-0e] for the other Xen bugs.

GUI daemon: `qubes-gui-daemon` `4.3.20` of 5 December has the upstream fix for the `#11316` border bypass ([QSB-128][qsb-128]) and 9 clipboard fixes ([QSB-127][qsb-127], "Global clipboard injection", see [04-MEDIUM][a2-04]). It was then in `current-testing` and `security-testing`, while `current` had `4.3.18`, as it still did on 15 December. It does **not** fix [08-MEDIUM][a1-08] (shown live with the 4.3.20 binary in Trace 42), the `_NET_WORKAREA` exit in [Advisory 47][a2-47], or [27-LOW-LOCAL][a2-27].

Whonix: `anon-gw-anonymizer-config` `3:22.1-1` of 4 December has the upstream `has.bsh` fix for `anon-verify` ([Advisory 44][a2-44]).

</details>

<details>
<summary>6 December 2026: upstream merged the QubesDB fix, and the qubesd patches were rebased</summary>

QubesDB: `QubesOS/qubes-core-qubesdb` `main` (`ec67cc96a3`) merged pull request `#86`, the fix of this project for the [#11322][i11322] header leak ([18-MEDIUM][a2-18]). The original links still serve the `11322-*-main.patch` files superseded on `main`. The rebased `s6` and Pass-2 QubesDB files apply directly onto `ec67cc96a3`.

Upstream released `v4.3.4` (`ec6e82998c`) on 8 December 2026, bringing the fix to both `main` and `release4.3`. The `r43` files (`11322-*-r43`, the `s6` `r43` file and the 4-commit `qubes-core-qubesdb-pass2-r43.patch`) are for `v4.3.3` (`aeb3c8d848`) source trees only and no longer apply to the `release4.3` head. There the `main` files apply ([patch notes][p-userspace-c]). So do the same commits exported from `release4.3` as `qubes-core-qubesdb-r43-v434.patch` and `qubes-core-qubesdb-pass2-r43-v434.patch`. These two were rebased on 8 December 2026 and built and tested in a container. Review: dual `claude-fable-5-2` [Dec-08 review](../verification/verified-patches/post-saturation/reviews/fable-5-2-dec08-rebases-review.md) R1 / [P7 review](../verification/verified-patches/post-saturation/reviews/fable-5-2-p7-pass2-and-rebases-review.md) R7 + `gemini-4-carbon` [cross-signoff](../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-post-saturation-cross-signoff-review.md) R8 PASS. A non-blocking Fable note: the message of `s6` commit 2/2 writes `sanitize_hdr()` instead of `verify_hdr()`.

`qubesd`: `QubesOS/qubes-core-admin` `main` (`da440b65e2`) contains pull requests `#992` and `#979`. Neither fixes any report here. The `11317c`, `11318`, `11319` and P6 `main` patches of this repository were rebased onto it. On 7 December they were cleaned up for the upstream lint jobs, together with the `s5b` and Pass-2 `main` files. With the unchanged `11317a` the seven-file stack applies cleanly ([patch notes][p-pass2]).

Upstream `main` has since moved to `73933dd1f5` (pull requests `#929`, `#991` and `#993`, 7 December 2026). There `11317a`, `11317c`, `11318`, `11319` and the Pass-2 file still apply, but the `s5b` file (`qubes/ext/pci.py`) and the P6 `main` file (`qubes/vm/qubesvm.py`) did not. Both were rebased onto `73933dd1f5` on 8 December 2026, replacing the older files. The stack gives tree `035f75e8fb0c`, with container builds, `pylint`/`black`/`mypy` and unit tests with no new failure. Review: dual `claude-fable-5-2` [Dec-08 review](../verification/verified-patches/post-saturation/reviews/fable-5-2-dec08-rebases-review.md) R1 / [P7 review](../verification/verified-patches/post-saturation/reviews/fable-5-2-p7-pass2-and-rebases-review.md) R7 + `gemini-4-carbon` [cross-signoff](../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-post-saturation-cross-signoff-review.md) R8 PASS. A non-blocking Fable note: the unchanged `pass2-unified/qubes-core-admin-main.patch` adds `qubes/tests/test_security_hardening.py` without a `%files` line in `rpm_spec/core-dom0.spec.in` if building an RPM. The rebased files no longer apply on `da440b65e2`.

</details>

<details>
<summary>7 December 2026: upstream took over half of the dom0 update unpacker fix</summary>

`QubesOS/qubes-core-admin-linux` `main` (`062c87ba0d`) merged pull request `#238`. Its commit `cfea834` makes `qfile-dom0-unpacker.c` check `UPDATES_MAX_BYTES` and `UPDATES_MAX_FILES` itself. Negative, non-numeric and too-large values are refused, and 0 still means "no limit".

On `main` this supersedes the limit checks in the first `s5b` commit for [42-MEDIUM][a2-42]. The rebased patch keeps only the user-name check. `release4.3` does not have `cfea834`, so its file keeps both parts ([patch notes][p-saturation]).

</details>

<details>
<summary>8 December 2026: the title-bar report moved to folder 01, files were rebased, kernel 6.18.66</summary>

The title-bar report moved to the threat-model folder as [08-MEDIUM][a1-08]. The grounds: live, lab-assisted [Trace 42][t42] on the stock `qubes-gui-daemon` 4.3.18 and 4.3.20 binaries (5 of 5 faulty on each, 0 of 5 with the fix and with the workaround), and placement reviews by `claude-fable-5-2` and `gemini-4-carbon` (both "promote, MEDIUM"). The `_NET_WORKAREA` exit stays in [Advisory 47][a2-47] with no security impact demonstrated.

Rebased and re-authored: the `qubes-core-admin` `s5b` and P6 `main` files onto `73933dd1f5`; the `qubes-manager` `frontiers` and `s4` `main` files onto `55a87fe7ae`, together with their re-authored `release4.3` twins; and two new `qubes-core-qubesdb` files for `release4.3` `v4.3.4` (`qubes-core-qubesdb-r43-v434.patch`, `qubes-core-qubesdb-pass2-r43-v434.patch`). All six Dec-08 rebased files and both `release4.3` twins passed `claude-fable-5-2` ([`fable-5-2-dec08-rebases-review.md`](../verification/verified-patches/post-saturation/reviews/fable-5-2-dec08-rebases-review.md) R1 to R2 / [`fable-5-2-p7-pass2-and-rebases-review.md`](../verification/verified-patches/post-saturation/reviews/fable-5-2-p7-pass2-and-rebases-review.md) R7 to R8) and `gemini-4-carbon` ([`gemini-4-carbon-post-saturation-cross-signoff-review.md`](../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-post-saturation-cross-signoff-review.md) R8 to R9). Builds and tests ran in containers, not live.

Qubes `stable-6.18` moved to 6.18.66 on 5 December 2026. The published kernel patches target 6.18.65. On 6.18.66, `11331c`, `s3/0004` and `p2/0006` no longer apply (an apply-only check), and 6.18.66 has the upstream fix for the `gntdev` deadlock that `p2/0006` fixes ([48-MEDIUM][a2-48]).

</details>

<details>
<summary>9 and 10 December 2026: Traces 43 to 56, the 204-repository expansion, the Xen advisories XSA-544 to XSA-551</summary>

**Live Traces 43 to 45.** [Trace 43][t43] covers the popup border of QSB-128 with `qubes-gui-daemon` `4.3.20`, the `gui-override-redirect` workaround on `4.3.20`, and the `_NET_WORKAREA` exit of [Advisory 47][a2-47]. [Trace 44][t44] verifies the upstream `#11322` fix in `qubes-db` `4.3.4` and the `s6` and Pass-2 patches. It ran after `/usr/sbin/qubesdb-daemon` in the lab dom0 was restored to the stock `4.3.3` symlink, with a strict `rpm -V` clean. [Trace 45][t45] is the 24-phase capture of forum topics 13749 (`sys-dns`) and 3354 (OpenVPN) with `50-sys-dns-fail-closed` and `50-vpn-fail-closed`.

**Rebases, RPM `%files` and extensions of the post-saturation sets.** The `qubes-core-admin` `release4.3` stack was lint-cleaned (0 new `pylint`/`black`/`mypy` issues across 35 `main`+`r43` states). Fedora 41 `rpmbuild -bb` `%files` fixes went into `qubes-core-admin`, `qubes-core-agent-linux` and `qubes-mgmt-salt-dom0-update`. `qubes-app-linux-usb-proxy` was rebased onto `v4.3.8`, and the commit message of `qubesdb` `s6` now says `verify_hdr()`. Also added after dual review: `p1-xen-419/0019` (`bunzip2`), `p3-qemu-902/0019` and `0020` (`DSM_TRIM`, `usb-uas`) and `qubes-gui-agent-windows-gw1.patch`.

**Expansion to 204 repositories and 34 community repositories (Advisories 51 to 56).** Advisories and patch sets with dual review were published.

| Scope | Reports |
|---|---|
| 52 more Whonix 18 and Kicksecure repositories | [51-MEDIUM][a2-51], [52-MEDIUM][a2-52] |
| 15 extra `QubesOS` repositories, among them the `pacman` master secret key shipped in the Arch Linux template | [53-HIGH-OPTIN][a2-53], filed as [#11350][i11350] and the PGP-signed PR [qubes-builder-archlinux#83][pr-qubes-builder-archlinux-83] |
| All 34 top-used third-party community repositories and 2 Codeberg dev branches | [54-MEDIUM][a2-54], [55-HIGH-COMMUNITY][a2-55], [56-MEDIUM][a2-56] |

Also filed: [#11348][i11348] (`qubes-core-admin#1005`, cleanup of an R4.3 disposable that failed to start, a PR that is now merged), and [#11351][i11351] with the PGP-signed PR [qubes-gui-daemon#193][pr-qubes-gui-daemon-193] for [08-MEDIUM][a1-08].

**The upstream Xen advisories of 10 December (`XSA-544..551`).** Confirmed: `XSA-544` (`#11315`, queued for Linux `stable` by Greg KH on 10 Dec 2026), `XSA-545`, `XSA-546`/`XSA-547` (`#11328`) and `XSA-548` (`11327-04`). XSA-549, 550 and 551 followed on 11 December. They fix advisory 45 and the patches `11327-03` and `11327-05`, were found independently by others and are not credited to this audit ([Xen re-check][xen-recheck]).

**[Traces 48 to 50][traces].** The `XEN_DOMCTL_bind_pt_irq` ring -1 `#GP` on a booted `xen.git` `staging` with Intel VT-d ([Trace 48][t48]). The Win64 PE binaries of QWT under Wine 10.0 ([Trace 49][t49]). Compiled objects of QEMU `master` under ASan and UBSan ([Trace 50][t50]).

**18 more PGP-signed `QubesOS/*` pull requests.** They include [qubes-linux-kernel#1426][pr-qubes-linux-kernel-1426] and [#1427][pr-qubes-linux-kernel-1427], which were approved, [qubes-vmm-xen#226][pr-qubes-vmm-xen-226], and [#227][pr-qubes-vmm-xen-227], closed pending the official Xen Project XSA patch. They also include the QWT pull requests across `qubes-windows-utils`, `qubes-core-agent-windows` and `qubes-gui-agent-windows`. Since then `#1426` was merged and `#1427` was closed unmerged. Filed as well: [#11354][i11354] to [#11364][i11364] and [`mirage/qubes-mirage-firewall#238`][is-qubes-mirage-firewall-238]. Notified: `security@xenproject.org`, `security@qubes-os.org`, Kicksecure/Whonix and Wyng ([full tracker][triage]).

**Full-TCB verification of 238 repositories, [Traces 51 to 56][traces], and 4 new pull requests.** The 238-repository source census and the compositional closure over 4 properties were completed ([`verification/full-tcb-proof-2026-12-10/`][census]). Verified live: [58-HIGH-OPTIN][a2-58], where `split-gpg2` signs through `PKDECRYPT` with an RSA `[S]` subkey ([#11366][i11366], PR [qubes-app-linux-split-gpg2#43][pr-qubes-app-linux-split-gpg2-43], [Trace 56][t56]). Three more fixes were filed.

| Filed | Issue, pull request and trace |
|---|---|
| The duplicate-IP firewall guard | [#11365][i11365], PR [qubes-core-admin#1011][pr-qubes-core-admin-1011], [Trace 55][t55]. `#11365` is open and PR `#1011` is not merged. marmarek said on 11 Dec that `qvm-clone` copying the IP is intended. |
| The Whonix `anon-timezone` fix | [#11308][i11308], PR [qubes-core-admin-addon-whonix#32][pr-qubes-core-admin-addon-whonix-32], [Trace 54][t54] |
| Clipboard metadata in `gtk_utils.py` of `qubes-desktop-linux-manager` | PR [#365][pr-qubes-desktop-linux-manager-365], [Trace 54][t54] |

`qubes_firewall.xen` was booted live on Xen ([Trace 51][t51]), and the OpenBSD flip of the Mirage firewall was audited ([`docs/mirage-firewall-openbsd-flip-audit.md`][doc-mirage]). The published study of `/dev/xen/*` permissions for [#9717][i9717] included a booted Stage-1 `IOCTL_EVTCHN_STATUS` prototype ([`docs/qubes-issue-9717-dev-xen-permissions-research.md`][doc-9717], [Trace 53][t53]).

</details>

<details>
<summary>11 December 2026: bare-metal runs, the microphone report, community audits, four new reports</summary>

Bare-metal verification on Xen 4.19.6 with Intel VT-d ([Traces 57 to 62][traces]). A qube kept receiving microphone audio after the detach in `qubes-audio-daemon` `4.3.20`, shown live with test audio injected in dom0, and the proposed patch stopped it. It is the `pacat-simple-vchan` report [05-HIGH][a1-05h] ([#11368][i11368], PGP-signed PR [qubes-gui-daemon#198][pr-qubes-gui-daemon-198], [Trace 57][t57]).

The scope of the `ask` prompt in an interface qube other than dom0 was observed on bare metal. The maintainer then confirmed that it is intended behavior: [#11367][i11367] is closed as not planned and PR [qubes-core-qrexec#260][pr-qubes-core-qrexec-260] is closed ([20-MEDIUM-OPTIN][a2-20], [Trace 59][t59]).

Hardened `qemu-stubdom-linux` rootfs images were booted under Intel VT-d with the physical `00:14.0` xHCI controller passed through ([Trace 58][t58]).

Four community audits were published. The [`qubes-core-wg` audit][doc-core-wg] has [Trace 60][t60], and the [Devuan 6 OpenRC template audit][doc-devuan] has [Trace 62][t62]. The [Forum "Audio qube" guide][doc-audio] was audited too. The [audit of the OpenBSD flip of the Mirage firewall][doc-mirage] has [Trace 61][t61], which used a Linux HVM as the gateway, and [Trace 65][t65] with a real OpenBSD 7.6 HVM. All 54 weak-evidence repositories were reviewed ([summary][doc-baremetal]).

Four reports joined folder `02`: [59-HIGH-SIBLING][a2-59] (Heads boot media), [60-MEDIUM][a2-60] (`xenstored` stall and `xenconsoled` disk fill), [61-MEDIUM][a2-61] (Qubes core and dom0 tools) and [62-HIGH-SIBLING][a2-62] (sibling and community projects). Bare-metal [Traces 63 and 65][traces] closed the caveats about `qubes-core-wg` IPv6 and the real OpenBSD HVM. A retest on the same build showed that Trace 64's Devuan fail-open comparison stopped the daemon differently before and after. The [Devuan audit][doc-devuan] has the corrected result. Verdicts, refuted claims and ready patches are in the [manifest][manifest].

</details>

<details>
<summary>12 December 2026: three more reports, and six open upstream pull requests checked live</summary>

Folder `02` gained three reports with 24 patches in [`final-completion-20261212/`][p-final]. [63-MEDIUM][a2-63] covers the Qubes ISO builder installing unverified cached templates ([#11391][i11391], reopened on 15 December and closed on 16 December by the fix in `qubes-builderv2#275`) and `qvm-create-windows-qube` verifying the wrong commit ([#11392][i11392]). [64-HIGH-COMMUNITY][a2-64] covers community dom0 and Windows tools. [65-MEDIUM][a2-65] covers the Whonix Windows installer, Kicksecure, GRUB, TrenchBoot, TrouSerS and C QA fixes.

Refuted: the `derivative-maker` security claim, and the Mullvad IPv6 failure of `qubes-formulas` on 4.3.2. The `liteqube` UDP leak is already fixed by its maintainer's open PR.

Bare-metal [Trace 66][t66] checks six open upstream pull requests live, with [`qui-devices` screenshots][shots-366]. `qubes-core-admin-client#545` was tested with a hand-port to 4.3.36.

</details>

<!-- Link targets used on this page. -->
<!-- Traces -->
[t18]: ../traces/18-asan-xen-419-ring-minus-1-ioreq-grant-vcpu-compat-emul.txt
[t20]: ../traces/20-asan-linux-61864-reverse-netfront-blkfront-usbip.txt
[t28]: ../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt
[t42]: ../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt
[t43]: ../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt
[t44]: ../traces/44-live-qubesdb-v434-upstream-11322-and-s6-pass2-pre-and-post.txt
[t45]: ../traces/45-live-forum-guide-13749-sys-dns-and-3354-openvpn-tcpdump.txt
[t46]: ../traces/46-pc-register-control-absence-and-boundary-proofs.txt
[t47]: ../traces/47-multi-step-cross-boundary-pc-chain-proofs.txt
[t48]: ../traces/48-booted-xen-staging-vtd-bind-pt-irq-ring-minus1-gp.txt
[t49]: ../traces/49-wine10-win64-qwt-openurl-openinvm-pipe-and-gui.txt
[t50]: ../traces/50-qemu-master-xen-usb-hvm-mapcache-asan-ubsan.txt
[t51]: ../traces/51-live-booted-mirage-firewall-xen-unikernel-dns-proto-tcpdump.txt
[t53]: ../traces/53-nested-xen-issue-9717-dev-xen-privcmd-evtchn-status-and-bind-static.txt
[t54]: ../traces/54-live-dom0-11308-whonix-anon-timezone-and-gtk-utils-clipboard.txt
[t55]: ../traces/55-live-dom0-11365-clone-safe-duplicate-ip-firewall-guard.txt
[t56]: ../traces/56-live-qrexec-11366-split-gpg2-rsa-signing-subkey-pkdecrypt.txt
[t57]: ../traces/57-baremetal-pacat-simple-vchan-mic-detach-eavesdropping-pre-and-post.txt
[t58]: ../traces/58-baremetal-hardened-stubdom-vtd-iommu-xhci-and-gui.txt
[t59]: ../traces/59-baremetal-track04-gui-mfndump-and-sysgui-h02.txt
[t60]: ../traces/60-baremetal-qubes-core-wg-v2-pvh-dns-conntrack-injection.txt
[t61]: ../traces/61-baremetal-mirage-v2full-idle-cpu-and-openbsd-flip-239.txt
[t62]: ../traces/62-baremetal-devuan6-openrc-template-audit-and-hardening.txt
[t65]: ../traces/65-baremetal-openbsd76-hvm-mirage-v2full-flip.txt
[t66]: ../traces/66-baremetal-open-prs-live-verify-2026-12-12.txt

<!-- Advisories and workarounds -->
[a1-01]: 01-in-qubes-threat-model-qsb/01-HIGH-dom0-kernel-xen-blkback-uaf.md
[a1-02]: 01-in-qubes-threat-model-qsb/02-HIGH-gui-daemon-override-redirect-border-bypass.md
[a1-04]: 01-in-qubes-threat-model-qsb/04-HIGH-named-disposable-loses-inherited-firewall.md
[a1-06]: 01-in-qubes-threat-model-qsb/06-MEDIUM-xen-netback-multiqueue-mcast-double-free-and-panics.md
[a1-07]: 01-in-qubes-threat-model-qsb/07-MEDIUM-firewall-runtime-tightening-port-and-icmp.md
[a1-08]: 01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md
[a2-01]: 02-outside-threat-model-worth-fixing/01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md
[a2-04]: 02-outside-threat-model-worth-fixing/04-MEDIUM-gui-daemon-stale-clipboard-injection.md
[a2-18]: 02-outside-threat-model-worth-fixing/18-MEDIUM-qubesdb-dom0-stack-aslr-leak.md
[a2-20]: 02-outside-threat-model-worth-fixing/20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm.md
[a2-21]: 02-outside-threat-model-worth-fixing/21-LOW-dom0-appicons-path-traversal.md
[a2-27]: 02-outside-threat-model-worth-fixing/27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md
[a2-40]: 02-outside-threat-model-worth-fixing/40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md
[a2-42]: 02-outside-threat-model-worth-fixing/42-MEDIUM-pci-permissive-truthiness-backup-device-modes-remote-support-salt-ansible-and-aem.md
[a2-44]: 02-outside-threat-model-worth-fixing/44-LOW-whonix-workstation-ipv6-firewall-tirdad-syncookies-replace-ips-and-key-perms.md
[a2-45]: 02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md
[a2-47]: 02-outside-threat-model-worth-fixing/47-MEDIUM-gui-daemon-icccm-titlebar-hide-race-and-workarea-crash.md
[a2-48]: 02-outside-threat-model-worth-fixing/48-MEDIUM-linux-618-usbip-dma-flag-mismatch-pciback-aer-and-pv-frontends.md
[a2-51]: 02-outside-threat-model-worth-fixing/51-MEDIUM-whonix-kicksecure-setup-wizard-tor-control-panel-tb-starter-tb-updater-and-bindp.md
[a2-52]: 02-outside-threat-model-worth-fixing/52-MEDIUM-whonix-kicksecure-apparmor-pam-helpers-corridor-hardened-kernel-kloak-and-live-config.md
[a2-53]: 02-outside-threat-model-worth-fixing/53-HIGH-OPTIN-qubes-archlinux-template-pacman-master-secret-key-builderv2-and-extra-repos.md
[a2-54]: 02-outside-threat-model-worth-fixing/54-MEDIUM-community-vpn-support-mirage-qubes-vm-hardening-and-nixos.md
[a2-55]: 02-outside-threat-model-worth-fixing/55-HIGH-COMMUNITY-wyng-backup-plaintext-downgrade-wyng-util-qubes-securedrop-and-tfc.md
[a2-56]: 02-outside-threat-model-worth-fixing/56-MEDIUM-community-shared-folders-shaker-qusal-ansible-qubes-pass-and-split-tools.md
[a2-58]: 02-outside-threat-model-worth-fixing/58-HIGH-OPTIN-split-gpg2-rsa-pkdecrypt-signing-subkey-bypass.md
[a2-59]: 02-outside-threat-model-worth-fixing/59-HIGH-SIBLING-linuxboot-heads-boot-media-eval-cpio-and-restricted-boot.md
[a2-60]: 02-outside-threat-model-worth-fixing/60-MEDIUM-xenstored-send-event-stall-xsa514-pad-and-xenconsoled-log-cap.md
[a2-61]: 02-outside-threat-model-worth-fixing/61-MEDIUM-core-qubes-getdate-gntalloc-backup-usb-proxy-qvc-and-aem.md
[a2-62]: 02-outside-threat-model-worth-fixing/62-HIGH-SIBLING-alpine-qports-gentoo-whonix-kicksecure-rust-vmm-mirage-qubsd-qusal-ansible.md
[a2-63]: 02-outside-threat-model-worth-fixing/63-MEDIUM-qubes-builderv2-iso-template-sigcheck-and-qvm-create-windows-qube.md
[a2-64]: 02-outside-threat-model-worth-fixing/64-HIGH-COMMUNITY-qwt-ng-arkenoi-qubes-os-helper-and-liteqube.md
[a2-65]: 02-outside-threat-model-worth-fixing/65-MEDIUM-whonix-installer-kicksecure-remaining-trenchboot-grub-trousers-and-c-qa.md
[a2-66]: 02-outside-threat-model-worth-fixing/66-MEDIUM-dom0-initramfs-sd-card-booted-as-dom0-root.md
[a2-67-low]: 02-outside-threat-model-worth-fixing/67-LOW-qubes-core-admin-1013-sriov-pool-from-paranoid-restore.md
[a2-67-medium]: 02-outside-threat-model-worth-fixing/67-MEDIUM-OPTIN-xenvbd-live-sector-size-change-leaks-windows-qube-memory.md
[a2-69]: 02-outside-threat-model-worth-fixing/69-LOW-OPTIN-linux-igb-vf-mac-filter-takeover-and-reset-leak.md
[a2-75]: 02-outside-threat-model-worth-fixing/75-LOW-openqa-trigger-api-repo-artifact-symlinks.md
[a2-76]: 02-outside-threat-model-worth-fixing/76-MEDIUM-OPTIN-zfs-dom0-zpool-import-mounts-qube-pools.md
[a2-77]: 02-outside-threat-model-worth-fixing/77-LOW-xen-r43-lazy-fpu-avx-activity-between-qubes.md
[a2-78]: 02-outside-threat-model-worth-fixing/78-LOW-qubesd-net-qube-keeps-old-firewall-rules.md
[a2-79]: 02-outside-threat-model-worth-fixing/79-LOW-UPSTREAM-xen-422-fred-page-fault-address-leak.md
[a2-80]: 02-outside-threat-model-worth-fixing/80-HIGH-UPSTREAM-xen-xsa-537-iommu-flush-pci-qubes.md
[a2-81]: 02-outside-threat-model-worth-fixing/81-HIGH-UPSTREAM-xen-xsa-538-amd-npt-gfn-truncation.md
[a2-82]: 02-outside-threat-model-worth-fixing/82-LOW-OPTIN-UPSTREAM-xen-xsa-534-and-xsa-540-non-default-hosts.md
[a2-83]: 02-outside-threat-model-worth-fixing/83-MEDIUM-qubes-manager-qube-text-images-decoded-in-dom0.md
[a2-84]: 02-outside-threat-model-worth-fixing/84-LOW-OPTIN-sys-gui-keeps-global-admin-write-access.md
[a2-85]: 02-outside-threat-model-worth-fixing/85-MEDIUM-xen-msix-descriptor-race-crashes-host.md
[a2-86]: 02-outside-threat-model-worth-fixing/86-LOW-xen-msix-stale-entry-after-forced-pci-detach.md
[a2-87-low]: 02-outside-threat-model-worth-fixing/87-LOW-xen-msi-enable-leaves-next-qube-without-msix.md
[a2-87-medium]: 02-outside-threat-model-worth-fixing/87-MEDIUM-OPTIN-qubes-ansible-restored-disp-mgmt-qube-gets-root.md
[a2-88]: 02-outside-threat-model-worth-fixing/88-LOW-OPTIN-qubes-ansible-collections-split-gpg-import-without-prompt.md
[a2-89]: 02-outside-threat-model-worth-fixing/89-LOW-OPTIN-limited-gui-domain-sees-names-and-activity-of-other-qubes.md
[a2-90]: 02-outside-threat-model-worth-fixing/90-MEDIUM-OPTIN-kde-plasma-dom0-qube-popup-hides-focused-qrexec-prompt.md
[a2-91]: 02-outside-threat-model-worth-fixing/91-MEDIUM-qube-popup-hides-focused-qrexec-prompt.md
[a2-92]: 02-outside-threat-model-worth-fixing/92-LOW-OPTIN-limited-gui-domain-can-assign-dom0-pci-devices.md
[a3-03]: 03-community-vpn-guides-leaks/03-MEDIUM-user-created-vpn-qube-upstream-forwarding.md
[a1-00a]: 01-in-qubes-threat-model-qsb/00a-HIGH-xen-ioreq-p2m-host-page-uaf.md
[a1-05h]: 01-in-qubes-threat-model-qsb/05-HIGH-pacat-simple-vchan-mic-detach-eavesdropping.md
[a2-index-bulletins]: 02-outside-threat-model-worth-fixing/README.md#closest-official-qubes-bulletins-for-reports-in-this-folder
[a1-05m]: 01-in-qubes-threat-model-qsb/05-MEDIUM-expiring-firewall-rule-survives-qubesd-restart.md
[ar-19]: retracted/RETRACTED-19-HIGH-OPTIN-sys-gui-device-backend-domain-check.md
[ar-00c]: retracted/RETRACTED-00c-CRITICAL-xen-hvm-grant-p2m-type-safety-and-vcpu-time-uaf.md
[w-21]: WORKAROUNDS.md#21-user-created-sys-dns-qube-13749--no-template-edit-vpn-drop-ins-50-sys-dns-fail-closed--50-vpn-fail-closed
[w-0e]: WORKAROUNDS.md#0e-other-ring--1-xen-hypervisor-bugs-xen-419-m5-02-w2-1-01-w2-1-02-w22-02-m5-03-w2-1-03
[workarounds-here]: WORKAROUNDS.md

<!-- Issues and pull requests -->
[i9717]: https://github.com/QubesOS/qubes-issues/issues/9717
[i11308]: https://github.com/QubesOS/qubes-issues/issues/11308
[i11317]: https://github.com/QubesOS/qubes-issues/issues/11317
[i11322]: https://github.com/QubesOS/qubes-issues/issues/11322
[i11326]: https://github.com/QubesOS/qubes-issues/issues/11326
[i11327]: https://github.com/QubesOS/qubes-issues/issues/11327
[i11329]: https://github.com/QubesOS/qubes-issues/issues/11329
[i11348]: https://github.com/QubesOS/qubes-issues/issues/11348
[i11350]: https://github.com/QubesOS/qubes-issues/issues/11350
[i11351]: https://github.com/QubesOS/qubes-issues/issues/11351
[i11354]: https://github.com/QubesOS/qubes-issues/issues/11354
[i11364]: https://github.com/QubesOS/qubes-issues/issues/11364
[i11365]: https://github.com/QubesOS/qubes-issues/issues/11365
[i11366]: https://github.com/QubesOS/qubes-issues/issues/11366
[i11367]: https://github.com/QubesOS/qubes-issues/issues/11367
[i11368]: https://github.com/QubesOS/qubes-issues/issues/11368
[i11391]: https://github.com/QubesOS/qubes-issues/issues/11391
[i11392]: https://github.com/QubesOS/qubes-issues/issues/11392
[is-qubes-mirage-firewall-238]: https://github.com/mirage/qubes-mirage-firewall/issues/238
[pr-qubes-app-linux-split-gpg2-43]: https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/43
[pr-qubes-builder-archlinux-83]: https://github.com/QubesOS/qubes-builder-archlinux/pull/83
[pr-qubes-core-admin-1011]: https://github.com/QubesOS/qubes-core-admin/pull/1011
[pr-qubes-core-admin-addon-whonix-32]: https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/32
[pr-qubes-core-qrexec-260]: https://github.com/QubesOS/qubes-core-qrexec/pull/260
[pr-qubes-desktop-linux-manager-365]: https://github.com/QubesOS/qubes-desktop-linux-manager/pull/365
[pr-qubes-gui-daemon-193]: https://github.com/QubesOS/qubes-gui-daemon/pull/193
[pr-qubes-gui-daemon-198]: https://github.com/QubesOS/qubes-gui-daemon/pull/198
[pr-qubes-linux-kernel-1426]: https://github.com/QubesOS/qubes-linux-kernel/pull/1426
[pr-qubes-linux-kernel-1427]: https://github.com/QubesOS/qubes-linux-kernel/pull/1427
[pr-qubes-vmm-xen-226]: https://github.com/QubesOS/qubes-vmm-xen/pull/226
[pr-qubes-vmm-xen-227]: https://github.com/QubesOS/qubes-vmm-xen/pull/227

<!-- Bulletins and upstream advisories -->
[qsb-042]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-042-2018.txt
[qsb-047]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-047-2019.txt
[qsb-072]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-072-2021.txt
[qsb-073]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-073-2021.txt
[qsb-088]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-088-2023.txt
[qsb-092]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-092-2023.txt
[qsb-115]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-115-2026.txt
[qsb-126]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-126-2026.txt
[qsb-127]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-127-2026.txt
[qsb-128]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-128-2026.txt
[qsb-129]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt
[qsb-130]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-130-2026.txt
[qsb-131]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-131-2026.txt
[qsb-132]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-132-2026.txt

<!-- Patches -->
[p-core-python]: ../patches/verified/core-python/README.md
[p-final]: ../patches/verified/final-completion-20261212/README.md
[p-pass2]: ../patches/verified/post-saturation/pass2-unified/README.md
[p-saturation]: ../patches/verified/saturation/README.md
[p-userspace-c]: ../patches/verified/userspace-c/README.md
[p-xen-qemu]: ../patches/verified/xen-qemu/README.md

<!-- Proofs and screenshots -->
[shots-366]: ../traces/screenshots/qui-devices-366/README.md

<!-- Reviews, ledgers and instruction-pointer proofs -->
[pc-ledger]: ../verification/pc-control-proofs/README.md
[pc-suite]: ../reproducers/pc-control-proofs/README.md

<!-- Other pages -->
[adv-01]: 01-in-qubes-threat-model-qsb/README.md
[adv-02]: 02-outside-threat-model-worth-fixing/README.md
[adv-03]: 03-community-vpn-guides-leaks/README.md
[adv-04]: 04-community-projects/README.md
[a4-01]: 04-community-projects/01-MEDIUM-qubes-bsd-guests-openbsd-drop1-base-errata.md
[qubes-mcp]: https://github.com/alex-schose/qubes-mcp
[adv-retracted]: retracted/README.md
[candidates]: ../verification/maintainer-triage/candidates/README.md
[census]: ../verification/full-tcb-proof-2026-12-10/README.md
[corr-qemu]: ../verification/maintainer-triage/2026-12-02-qemu-and-frontends-correction.md
[doc-9717]: ../docs/qubes-issue-9717-dev-xen-permissions-research.md
[doc-audio]: ../docs/community-forum-audio-qube-policy-audit.md
[doc-baremetal]: ../docs/baremetal-xen-419-verification-2026-12-11.md
[doc-core-wg]: ../docs/community-qubes-core-wg-audit.md
[doc-devuan]: ../docs/community-devuan-template-audit.md
[doc-mirage]: ../docs/mirage-firewall-openbsd-flip-audit.md
[manifest]: ../docs/audit-completion-and-submission-manifest-2026-12-11.md
[note-11317]: ../verification/maintainer-triage/11317-bounded-restore-observation.md
[notes-11327]: ../verification/maintainer-triage/11327-bounded-xen-source-notes.md
[patches]: ../patches/verified/README.md
[ranked]: ../README.md
[readme-1a]: ../README.md#1a-official-qubes-updates-for-issues-listed-here
[readme-map]: ../README.md#upstream-qubes-secpack-qsb-precedent-mapping
[readme-pc]: ../README.md#did-the-tests-show-control-of-the-instruction-pointer-after-patching
[readme-review]: ../README.md#review-record
[reproducers]: ../reproducers/README.md
[security]: ../SECURITY.md
[submissions]: ../docs/submissions.md
[traces]: ../traces/README.md
[triage]: ../verification/maintainer-triage/README.md
[withdrawn]: ../patches/WITHDRAWN.md
[xen-recheck]: ../verification/xen-recheck-2026-12-12/README.md
[xen-mapping]: ../verification/xen-recheck-2026-12-12/xsa-542-551-mapping.md

Models used: text of this page by Claude Fable 5.2 and Claude Fable 5.1, with edits by Claude Opus 5.5 and cuts by GPT 6.3 Astra. Review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
