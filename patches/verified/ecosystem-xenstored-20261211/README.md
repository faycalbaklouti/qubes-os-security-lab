# Ecosystem, `xenstored` and core-tool patches (11 December 2026)

This folder has 54 patches for Heads, the Xen store and console daemons, Qubes core and dom0 tools, and sibling or community projects. Another 11 Qubes core patches prepared as pull requests are in [`qubes-core-pr-queue/`](qubes-core-pr-queue/README.md). A hostile re-review reran each patch's tests. Where it found a bug, only `v2` remains. Patch 39 was withdrawn after a later end-to-end run and is kept as a record.

The advisories that explain these patches are [`59-HIGH-SIBLING`](../../../advisories/02-outside-threat-model-worth-fixing/59-HIGH-SIBLING-linuxboot-heads-boot-media-eval-cpio-and-restricted-boot.md) (Heads), [`60-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/60-MEDIUM-xenstored-send-event-stall-xsa514-pad-and-xenconsoled-log-cap.md) (Xen tools), [`61-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/61-MEDIUM-core-qubes-getdate-gntalloc-backup-usb-proxy-qvc-and-aem.md) (Qubes core and dom0 tools) and [`62-HIGH-SIBLING`](../../../advisories/02-outside-threat-model-worth-fixing/62-HIGH-SIBLING-alpine-qports-gentoo-whonix-kicksecure-rust-vmm-mirage-qubsd-qusal-ansible.md) (sibling and community projects). The full list of verdicts is in [`docs/audit-completion-and-submission-manifest-2026-12-11.md`](../../../docs/audit-completion-and-submission-manifest-2026-12-11.md).

Check the files with `sha256sum -c SHA256SUMS.txt` from this directory. Files use `.patch` for `git format-patch` mails and `.diff` for plain diffs. The `From:` line of the Heads, `xenstored` and `xenconsoled` mails uses the GitHub no-reply address; the patch bodies are unchanged.

## Where they went upstream

On 19 December 2026, [docs/submissions.md](../../../docs/submissions.md) lists these submissions:

- 01 and 02 (Heads): Issue [linuxboot/heads#2280](https://github.com/linuxboot/heads/issues/2280), open
- 15 (backup): [qubes-core-admin-client#545](https://github.com/QubesOS/qubes-core-admin-client/pull/545), for the inner `tar` errors, merged on 19 December
- 16 (device markup): [qubes-desktop-linux-manager#366](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366), open
- 17 (USB proxy backend): Issue [qubes-issues#11379](https://github.com/QubesOS/qubes-issues/issues/11379), closed as completed
- 18 (feature options): [qubes-core-admin#1017](https://github.com/QubesOS/qubes-core-admin/pull/1017), open
- 25 (`sys-gui` password): [qubes-mgmt-salt-dom0-virtual-machines#101](https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/101), which quotes the hash, open
- 26 (SecureDrop USB labels): [freedomofpress/securedrop-workstation#2071](https://github.com/freedomofpress/securedrop-workstation/pull/2071), merged on 21 December 2026
- 36 (Whonix firewall): [Whonix/whonix-firewall#22](https://github.com/Whonix/whonix-firewall/pull/22), open
- 46 (`mirage-qubes`): [mirage/mirage-qubes#84](https://github.com/mirage/mirage-qubes/pull/84) and issue [#83](https://github.com/mirage/mirage-qubes/issues/83), open
- 53 (qusal): [ben-grande/qusal#148](https://github.com/ben-grande/qusal/pull/148), open

The Alpine patches went to their maintainer by mail ([end-to-end test of the mailed series](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6cc675df5f28264c829184c2385d64a8cc78043d/proofs/ayakael__qports__mail-series/README.md)). The [submission manifest](../../../docs/audit-completion-and-submission-manifest-2026-12-11.md) records the mails.

## How to read the evidence

| Tier | Meaning |
|---|---|
| Harness | Real upstream source compiled or imported into a test harness with mocked neighbours. Pre-fix fails, post-fix passes. |
| Container | Real packages or tools run in a Linux container or network namespace on the lab host |
| Live dom0 (read-only) | A query on the lab's Qubes 4.3.2 dom0, no change made |
| Source | Code reading only |

None of these patches was installed and run in a live Qubes qube, and none of the firmware patches was flashed.

## Patches

### Heads

| Patch | Fix, base, evidence and notes |
|---|---|
| [`01`](01-linuxboot-heads-0001-no-eval-untrusted-boot-config-v2.patch) | No `eval` or `sed` on boot config text and ISO names. Base: `linuxboot/heads` `b03f445903af`. Evidence: Harness in `bash`, `bash`+BusyBox and BusyBox `ash`: 12 of 12; 13 real boot entries byte-identical; 49 of 49 upstream ISO tests. Notes: v2. |
| [`02`](02-linuxboot-heads-0002-cpio-traversal-and-restricted-iso.patch) | BusyBox `cpio` `../` traversal, raw-header check, Restricted Boot refuses unsigned ISOs. Base: `linuxboot/heads`, on top of `01`. Evidence: Same harness. Notes: Adds a BusyBox patch. |

### Xen `xenstored` and `xenconsoled`

| Patch | Fix, base, evidence and notes |
|---|---|
| [`03`](03-xen-staging-xenstored-0001-connection-reset-target-release.patch) | Connection reset, release and target fixes, delayed-request purge. Base: `xen.git` `staging` `f0afc445e945`. Evidence: Harness, ASan/UBSan. Notes: RFC, no `Signed-off-by:`. Bundles several fixes; split before posting. |
| [`04`](04-xen-staging-xenstored-0002-account-transaction-accessed-node.patch) | Charge transaction reads of missing nodes. Base: `staging`, series. Evidence: Harness, accounting returns to baseline. Notes: RFC. |
| [`05`](05-xen-staging-xenstored-0003-charge-watch-events-before-scan-v2.patch) | Charge watch events before the duplicate scan (30 s stall to 65 ms). Base: `staging`, series. Evidence: Harness at `-O2` and ASan. Notes: RFC, v2, `Fixes: b5c0bdb96d`. |
| [`06`](06-xen-staging-xenstored-0004-prune-stale-domain-permissions.patch) | Prune permissions of dead domains at commit. Base: `staging`, series. Evidence: Harness. Notes: RFC, defense in depth. |
| [`07`](07-xen-staging-xenstored-0005-domid-any-null-deref-v2.patch) | `DOMID_ANY` NULL dereference on socket connections. Base: `staging`, series. Evidence: Harness. Notes: RFC, v2, dom0-local crash fix. |
| [`08`](08-xen-staging-xenstored-0006-xs-state-watch-ext-pad-v2.patch) | Missing `pad` in the live-update watch record (XSA-514 follow-up). Base: `staging`, series. Evidence: Harness. Notes: RFC, v2, upstream 4.22 and later only. |
| [`09`](09-qubes-vmm-xen-4.19.6-7-xenstored-watch-event-and-ta-accounting-v2.diff) | `04` and `05` for Qubes. Base: Xen `4.19.6` with Qubes `4.19.6-7` patches. Evidence: Harness at `-O2` (64 and 81 ms). Notes: v2. |
| [`10`](10-qubes-vmm-xen-4.19.6-7-xenconsoled-log-cap-v2.diff) | 64 MiB default cap per console log. Base: Xen `4.19.6` with Qubes `4.19.6-7` patches. Evidence: Real `main.c` and `io.c`, `-Wall -Wextra -Werror` ASan/UBSan, 10 of 10 checks. Notes: v2. |
| [`11`](11-xen-staging-xenconsoled-log-cap-v2.diff) | Same. Base: `staging` `f0afc445e9`. Evidence: Same. Notes: v2. |

### Qubes core and dom0 tools

| Patch | Fix, base, evidence and notes |
|---|---|
| [`12`](12-qubes-core-qubesdb-zero-freed-entries-and-slack.patch) | Zero freed entries, watches and buffer slack; `init_vchan()` cleanup. Base: `qubes-core-qubesdb` `ec6e82998c4a`. Evidence: `make -C tests test SANITIZE=1`. Notes: Hygiene, no security impact shown. The new `%check` with `-Werror` may be unwanted upstream. |
| [`13`](13-qubes-core-admin-getdate-timeout-and-singleflight-v2.patch) | Bound `qubes.GetDate` and `qvm-sync-clock` waits and concurrency. Base: `qubes-core-admin` `e27c86b604ad`. Evidence: 20 of 20 container runs; live dom0 check of the dom0-clockvm path. Notes: v2. |
| [`14`](14-qubes-core-admin-linux-dom0-gntalloc-limit-v2.patch) | dom0 `xen_gntalloc` limit 65536, overridable. Base: `qubes-core-admin-linux` `f2120f69f8fa`. Evidence: `kmod` option order; 4 of 4 tests. Notes: v2. |
| [`15`](15-qubes-core-admin-client-backup-security-v2.diff) | `scrypt` header bounds, `qubes.xml` size, verify-only completeness, inner `tar` errors. Base: `qubes-core-admin-client` `9bd168a0688e`. Evidence: Full suite with `ENABLE_SLOW_TESTS=1` (892 tests); 12 new tests. Notes: v2. |
| [`16`](16-qubes-desktop-linux-manager-device-markup-v2.diff) | Escape device names in Pango markup. Base: `qubes-desktop-linux-manager` `d5aefb9de99c`. Evidence: Chain test from QubesDB bytes to the label. Notes: v2. |
| [`17`](17-qubes-app-linux-usb-proxy-attached-backend.diff) | Attached devices use the real backend again. Base: `qubes-app-linux-usb-proxy` `4591e95c053a`. Evidence: 16 of 16 tests. Notes: `main` only regression. |
| [`18`](18-qubes-core-admin-feature-options-validation-v2.diff) | Refuse unknown `+options` in `CheckWithTemplate*`. Base: `qubes-core-admin` `e27c86b604ad`. Evidence: `test_313`. Notes: v2, `main` only. |
| [`19`](19-qubes-video-companion-reject-unsupported-port.diff) | Exit on unsupported webcam port. Base: `qubes-video-companion` `b9a06e94a758`. Evidence: 5 of 5 tests. |
| [`20`](20-qubes-video-companion-core3ext-qdb-hardening-v2.diff) | Strict parent parsing, `UnicodeDecodeError` handling. Base: `qubes-video-companion` `b9a06e94a758`. Evidence: 13 of 14 tests (the dropped shutdown hunk's test is expected to fail). Notes: v2. |

### Qubes build tools, stubdomain, AEM and Salt

| Patch | Fix, base, evidence and notes |
|---|---|
| [`21`](21-qubes-builder-rpm-google-chrome-https-repogpg.diff) | Chrome repo over `https`, `repo_gpgcheck=1`, current key. Base: `qubes-builder-rpm` `0839bbf74a8a`. Evidence: Real `dnf` in Fedora 44. Notes: Pinned key goes stale when Google rotates subkeys. |
| [`22`](22-qubes-vmm-xen-stubdom-linux-0005-rate-limit-surface-allocation-failure-logs.patch) | Log each failed surface size once. Base: QEMU 9.0.2 stubdomain, on top of [`p3-qemu-902/0004`](../post-saturation/p3-qemu-902/README.md). Evidence: qtest with a grant shim, not a live stubdomain: 42 lines to 1; 8 of 8 VGA cases. |
| [`23`](23-qubes-antievilmaid-label-v2.diff) | Validate the AEM label, refuse symlinks, `nosuid,nodev,noexec`, slot glob. Base: `qubes-antievilmaid` `c085d776c499`. Evidence: Container simulation, `bash -n`. Notes: v2. |
| [`24`](24-qubes-builderv2-rpmbuildinfo-names-v2.diff) | Reject unsafe names in `update-rpmbuildinfo`. Base: `qubes-builderv2` `12fc331b`. Evidence: Sign and re-sign tests. Notes: v2, hardening. |
| [`25`](25-qubes-mgmt-salt-dom0-virtual-machines-sys-gui-nopw-v2.diff) | Lock instead of `123456`; quote the hash. Base: `qubes-mgmt-salt-dom0-virtual-machines` `e0836d54`. Evidence: PyYAML render. Notes: v2, hardening. |

### SecureDrop Workstation

| Patch | Fix, base, evidence and notes |
|---|---|
| [`26`](26-securedrop-workstation-usb-folder-v2.diff) | Accept USB labels with spaces; fix the success message. Base: `freedomofpress/securedrop-workstation` `b7f8edbd`. Evidence: `ruff`, new test. Notes: v2, functional only (security claim refuted) |

### rust-vmm

| Patch | Fix, base, evidence and notes |
|---|---|
| [`27`](27-qubes-rust-vmm-lazy-grant-safety-v2.diff) | Lazy grant mapping safety in `vm-memory`. Base: `QubesOS/rust-vmm` `os-handle` `f811a5d05cef`. Evidence: `cargo test`, Miri, `clippy`. Notes: v2. |
| [`28`](28-rust-vmm-upstream-lazy-grant-safety-v2.diff) | Same, upstream. Base: `rust-vmm/rust-vmm` `e2a837dd2831`. Evidence: `git apply --check`. Notes: v2. |

### Gentoo

| Patch | Fix, base, evidence and notes |
|---|---|
| [`29`](29-qubes-gentoo-release4.2-tag-verify-and-netvm-packaging.diff) | Verify the requested tag itself; NetVM packaging. Base: `QubesOS/qubes-gentoo` `release4.2` `b166e173`. Evidence: Real signed tags; `bash -n`. Notes: Reaches users only after a version bump and re-signed `Manifest`. |
| [`30`](30-qubes-builder-gentoo-clearsigned-digests.diff) | Use only the signed part of `DIGESTS`. Base: `QubesOS/qubes-builder-gentoo` `c668a714`. Evidence: Real Gentoo files fetched 11 December 2026. Notes: The shipped Gentoo key has expired. |

### Wayland GUI agent and R4.1 stubdomains

| Patch | Fix, base, evidence and notes |
|---|---|
| [`31`](31-qubes-gui-agent-wayland-clipboard-size.diff) | `wl_array_add()` size handling. Base: `QubesOS/qubes-gui-agent-wayland` `for-review` `f1d8c106`. Evidence: ASan with real `libwayland-server`. Notes: Package not shipped. |
| [`32`](32-qubes-vmm-xen-stubdom-legacy-dhcp-and-runt-frames.diff) | DHCP options and runt frames. Base: `QubesOS/qubes-vmm-xen-stubdom-legacy` `63ae2dad`. Evidence: ASan harness. Notes: R4.1 only. |
| [`33`](33-qubes-gui-agent-xen-hvm-stubdom-legacy-surface-bounds.diff) | GUI conversion bounds. Base: `gui-agent-xen-hvm-stubdom` `5f57a593`. Evidence: ASan harness. Notes: R4.1 only. Review noted QEMU's own renderer path is still unchecked. |

### Whonix and Kicksecure

| Patch | Fix, base, evidence and notes |
|---|---|
| [`34`](34-whonix-onion-grater-isolation-and-merger-v2.diff) | Per-qube onion ownership, `fullmatch`, merger fixes. Base: `Whonix/onion-grater` `347c8f0a`. Evidence: Mocked Tor sessions, 22 of 22. Notes: v2. Cross-qube `HS_DESC` is not fixed. |
| [`35`](35-whonix-anon-gw-anonymizer-config-onion-grater-default.diff) | Default profile for the new merger. Base: `Whonix/anon-gw-anonymizer-config` `d498a4a6`. Evidence: Merger run. Notes: Goes with `34`. |
| [`36`](36-whonix-firewall-workstation-ipv6-nontcp.diff) | `meta l4proto != tcp` on the Workstation. Base: `Whonix/whonix-firewall` `919cbd69`. Evidence: Network namespaces; 95 dry-run checks. Notes: Same rule as the earlier `44-LOW` proposal. |
| [`37`](37-kicksecure-privleap-reset-stream-stdin.diff) | Reset `StreamStdin` between actions. Base: `Kicksecure/privleap` `f78dcfdd`. Evidence: Parse test; `autopkgtest` (same 2 timing failures before and after). Notes: Hardening. |

### Alpine

| Patch | Fix, base, evidence and notes |
|---|---|
| [`38`](38-alpine-qports-git-remote-qubes-qrexec-arg-v2.diff) | Restore the trusted qrexec argument. Base: `ayakael.net/forge/qports` `b4549947`. Evidence: `abuild` verify; server and client test. Notes: v2. |
| [`39`](39-alpine-qports-qubes-vm-core-openrc-firewall-proxy-v3.diff) | OpenRC nftables firewall, DNAT, updates proxy. Base: `qports` `b4549947`. Evidence: `abuild`, `nft -c`, DNAT test. Notes: **Withdrawn 12 Dec 2026, kept as a record.** v3 added the `dnat-to-ns-use-openrc.patch` file that v2 listed but left out. The end-to-end run on bare-metal Qubes OS 4.3.2 then showed v3 fails `abuild verify` on Alpine 3.25 (checksum order) and the firewall role still doesn't work: `qubes-iptables` stops at the `/sbin/nft` check and `qubes-core-netvm` needs a missing `network-proxy-setup` ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6cc675df5f28264c829184c2385d64a8cc78043d/proofs/ayakael__qports__mail-series/README.md)). Also withdrawn in a follow-up to the maintainer. |
| [`40`](40-alpine-qports-qubes-input-proxy-v2.diff) | Input proxy RPC name and arguments. Base: `qports` `b4549947`. Evidence: `abuild`; end to end on bare-metal Qubes OS 4.3.2 with virtual uinput devices ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6cc675df5f28264c829184c2385d64a8cc78043d/proofs/ayakael__qports__mail-series/README.md)). Notes: v2. **Corrected 12 Dec 2026:** the file is now the `git format-patch` with a corrected commit message (same code). The fix covers the device argument and keyboard+mouse devices. The earlier explanation that BusyBox `sed` produced `qubes.Inputumouse` was wrong: the template ships GNU sed. |
| [`41`](41-alpine-qports-ci-https-mirror.diff) | CI mirror over HTTPS. Base: `qports` `b4549947`. Evidence: Source. |
| [`42`](42-alpine-qubes-builder-alpine-hardening-v2.diff) | HTTPS bootstrap with vendored Alpine keys, no `--allow-untrusted`. Base: `ayakael.net/forge/qubes-builder-alpine` `e96243bf`. Evidence: Real 3.21 and 3.25 bootstraps. Notes: v2. |

### Whonix and Kicksecure, accepted as is

| Patch | Fix, base, evidence and notes |
|---|---|
| [`43`](43-whonix-qubes-whonix-replace-ips-no-symlink-follow.diff) | `O_NOFOLLOW` path walk in `replace-ips`. Base: `Whonix/qubes-whonix` `f4176a7`. Evidence: 9 of 9 edge cases. Notes: Accepted as is. |
| [`44`](44-whonix-kloak-find-wl-compositor-env-injection.diff) | Validate socket names and runtime dir. Base: `Whonix/kloak` `bf7ab35`. Evidence: Real `scan()` test. Notes: Accepted as is. |
| [`45`](45-kicksecure-open-link-confirmation-option-injection-v2.diff) | Refuse arguments starting with `-`. Base: `Kicksecure/open-link-confirmation` `064fb33`. Evidence: End-to-end with real browsers in a container. Notes: v2. |

### MirageOS

| Patch | Fix, base, evidence and notes |
|---|---|
| [`46`](46-mirage-qubes-frame-bounds-and-clipboard-v2.diff) | Frame bounds, `read_line`, clipboard decoding. Base: `mirage/mirage-qubes` `9196ab9`. Evidence: Shim harness. Notes: v2. |
| [`47`](47-qubes-mirage-firewall-nat-port-rng-v2-on-top-of-07.diff) | Seeded RNG for NAT ports. Base: `mirage/qubes-mirage-firewall`, on top of [`full-tcb-20261210/07`](../full-tcb-20261210/README.md). Evidence: Source. Notes: v2. Use `47` or `48`, not both. |
| [`48`](48-qubes-mirage-firewall-nat-port-rng-v2-standalone.diff) | Same, standalone. Base: `mirage/qubes-mirage-firewall` `1c582c8`. Evidence: Source. Notes: v2. |
| [`49`](49-qubes-mirage-ssh-agent-functional-v2.diff) | Accept `qubes.SshAgent+`, bound frames. Base: `reynir/qubes-mirage-ssh-agent` `d25eb2a7`. Evidence: Shim harness. Notes: v2, functional only; still needs a `mirage-qubes` API update to build. |
| [`50`](50-qubes-mirage-dnshole-anti-spoofing.diff) | Client source-address check. Base: `palainp/qubes-mirage-dnshole` `2ea93b74`. Evidence: Shim harness. |
| [`51`](51-qubes-miragevpn-fragment-reassembly.diff) | Use the reassembled packet. Base: `palainp/qubes-miragevpn` `10287804`. Evidence: Shim harness; bare metal for #25: fragmented replies 0/6 on `main`, 6/6 with the fix ([record](../../../proofs/robur-coop__qubes-miragevpn__25/README.md)). Notes: Functional. |

### quBSD, qusal and ansible-qubes

| Patch | Fix, base, evidence and notes |
|---|---|
| [`52`](52-quBSD-host-command-and-clipboard-v2.diff) | No host `eval` of jail data; `case` validation; `xrdb -nocpp`; paste gate. Base: `BawdyAnarchist/quBSD` `7e92efc6`. Evidence: Shell suites; C ASan/UBSan. Notes: v2. |
| [`53`](53-qusal-wireguard-endpoint-dns-and-audiovm-events-v3.patch) | `Endpoint` validation, DNS drop rules, `audiovm` policy events. Base: `ben-grande/qusal` `ec65bd82`. Evidence: pytest 11 of 11; qrexec policy parser; nftables in a network namespace; live event check on a 4.3 dom0. Notes: v3, the head of [`ben-grande/qusal#148`](https://github.com/ben-grande/qusal/pull/148) (`5d329b7`). v2 is removed: its policy arguments used `:`, which qrexec rejects, and its agent filter was dropped because the maintainer prefers one upstream. |
| [`54`](54-ansible-qubes-length-bounds.diff) | Bound length fields from managed qubes. Base: `Rudd-O/ansible-qubes` `0134e170`. Evidence: 3 of 3 new tests; 16 of 16 upstream probes. Notes: Accepted as is. |

## What was left out

The optional `oxenstored` history cap is not published here. Its finding was refuted under the default configuration: `oxenstored` already trims history every 50 ms (upstream commit `864a269682`), and Qubes 4.3.2 runs C `xenstored`. The superseded first versions of every `v2` patch above are not published either.

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
