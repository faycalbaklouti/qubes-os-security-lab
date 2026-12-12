# Ecosystem, `xenstored` and core-tool patches (11 December 2026)

54 patches for Heads, Xen `xenstored` and `xenconsoled`, Qubes core and dom0 tools, and sibling or community projects, plus 11 ready-to-submit Qubes core PR patches in [`qubes-core-pr-queue/`](qubes-core-pr-queue/README.md). Each one passed a hostile re-review that re-ran its tests. Where that review found a bug in the first patch, only the revised `v2` is here.

The advisories that explain these patches are [`59-HIGH-SIBLING`](../../../advisories/02-outside-threat-model-worth-fixing/59-HIGH-SIBLING-linuxboot-heads-boot-media-eval-cpio-and-restricted-boot.md) (Heads), [`60-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/60-MEDIUM-xenstored-send-event-stall-xsa514-pad-and-xenconsoled-log-cap.md) (Xen tools), [`61-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/61-MEDIUM-core-qubes-getdate-gntalloc-backup-usb-proxy-qvc-and-aem.md) (Qubes core and dom0 tools) and [`62-HIGH-SIBLING`](../../../advisories/02-outside-threat-model-worth-fixing/62-HIGH-SIBLING-alpine-qports-gentoo-whonix-kicksecure-rust-vmm-mirage-qubsd-qusal-ansible.md) (sibling and community projects). The full list of verdicts is in [`docs/audit-completion-and-submission-manifest-2026-12-11.md`](../../../docs/audit-completion-and-submission-manifest-2026-12-11.md).

Check the files with `sha256sum -c SHA256SUMS.txt` from this directory. Files use `.patch` for `git format-patch` mails and `.diff` for plain diffs. The `From:` line of the Heads, `xenstored` and `xenconsoled` mails uses the GitHub no-reply address; the patch bodies are unchanged.

## How to read the evidence column

| Tier | Meaning |
|---|---|
| Harness | Real upstream source compiled or imported into a test harness with mocked neighbours. Pre-fix fails, post-fix passes. |
| Container | Real packages or tools run in a Linux container or network namespace on the lab host |
| Live dom0 (read-only) | A query on the lab's Qubes 4.3.2 dom0, no change made |
| Source | Code reading only |

None of these patches was installed and run in a live Qubes qube, and none of the firmware patches was flashed.

## Patches

| File | Upstream and base | What it fixes | Evidence | Notes |
|---|---|---|---|---|
| [`01`](01-linuxboot-heads-0001-no-eval-untrusted-boot-config-v2.patch) | `linuxboot/heads` `b03f445903af` | No `eval` or `sed` on boot config text and ISO names | Harness in `bash`, `bash`+BusyBox and BusyBox `ash`: 12 of 12; 13 real boot entries byte-identical; 49 of 49 upstream ISO tests | v2 |
| [`02`](02-linuxboot-heads-0002-cpio-traversal-and-restricted-iso.patch) | `linuxboot/heads`, on top of `01` | BusyBox `cpio` `../` traversal, raw-header check, Restricted Boot refuses unsigned ISOs | Same harness | Adds a BusyBox patch |
| [`03`](03-xen-staging-xenstored-0001-connection-reset-target-release.patch) | `xen.git` `staging` `f0afc445e945` | Connection reset, release and target fixes, delayed-request purge | Harness, ASan/UBSan | RFC, no `Signed-off-by:`. Bundles several fixes; split before posting. |
| [`04`](04-xen-staging-xenstored-0002-account-transaction-accessed-node.patch) | `staging`, series | Charge transaction reads of missing nodes | Harness, accounting returns to baseline | RFC |
| [`05`](05-xen-staging-xenstored-0003-charge-watch-events-before-scan-v2.patch) | `staging`, series | Charge watch events before the duplicate scan (30 s stall to 65 ms) | Harness at `-O2` and ASan | RFC, v2, `Fixes: b5c0bdb96d` |
| [`06`](06-xen-staging-xenstored-0004-prune-stale-domain-permissions.patch) | `staging`, series | Prune permissions of dead domains at commit | Harness | RFC, defense in depth |
| [`07`](07-xen-staging-xenstored-0005-domid-any-null-deref-v2.patch) | `staging`, series | `DOMID_ANY` NULL dereference on socket connections | Harness | RFC, v2, dom0-local crash fix |
| [`08`](08-xen-staging-xenstored-0006-xs-state-watch-ext-pad-v2.patch) | `staging`, series | Missing `pad` in the live-update watch record (XSA-514 follow-up) | Harness | RFC, v2, upstream 4.22 and later only |
| [`09`](09-qubes-vmm-xen-4.19.6-7-xenstored-watch-event-and-ta-accounting-v2.diff) | Xen `4.19.6` with Qubes `4.19.6-7` patches | `04` and `05` for Qubes | Harness at `-O2` (64 and 81 ms) | v2 |
| [`10`](10-qubes-vmm-xen-4.19.6-7-xenconsoled-log-cap-v2.diff) | Xen `4.19.6` with Qubes `4.19.6-7` patches | 64 MiB default cap per console log | Real `main.c` and `io.c`, `-Wall -Wextra -Werror` ASan/UBSan, 10 of 10 checks | v2 |
| [`11`](11-xen-staging-xenconsoled-log-cap-v2.diff) | `staging` `f0afc445e9` | Same | Same | v2 |
| [`12`](12-qubes-core-qubesdb-zero-freed-entries-and-slack.patch) | `qubes-core-qubesdb` `ec6e82998c4a` | Zero freed entries, watches and buffer slack; `init_vchan()` cleanup | `make -C tests test SANITIZE=1` | Hygiene, no security impact shown. The new `%check` with `-Werror` may be unwanted upstream. |
| [`13`](13-qubes-core-admin-getdate-timeout-and-singleflight-v2.patch) | `qubes-core-admin` `e27c86b604ad` | Bound `qubes.GetDate` and `qvm-sync-clock` waits and concurrency | 20 of 20 container runs; live dom0 check of the dom0-clockvm path | v2 |
| [`14`](14-qubes-core-admin-linux-dom0-gntalloc-limit-v2.patch) | `qubes-core-admin-linux` `f2120f69f8fa` | dom0 `xen_gntalloc` limit 65536, overridable | `kmod` option order; 4 of 4 tests | v2 |
| [`15`](15-qubes-core-admin-client-backup-security-v2.diff) | `qubes-core-admin-client` `9bd168a0688e` | `scrypt` header bounds, `qubes.xml` size, verify-only completeness, inner `tar` errors | Full suite with `ENABLE_SLOW_TESTS=1` (892 tests); 12 new tests | v2 |
| [`16`](16-qubes-desktop-linux-manager-device-markup-v2.diff) | `qubes-desktop-linux-manager` `d5aefb9de99c` | Escape device names in Pango markup | Chain test from QubesDB bytes to the label | v2 |
| [`17`](17-qubes-app-linux-usb-proxy-attached-backend.diff) | `qubes-app-linux-usb-proxy` `4591e95c053a` | Attached devices use the real backend again | 16 of 16 tests | `main` only regression |
| [`18`](18-qubes-core-admin-feature-options-validation-v2.diff) | `qubes-core-admin` `e27c86b604ad` | Refuse unknown `+options` in `CheckWithTemplate*` | `test_313` | v2, `main` only |
| [`19`](19-qubes-video-companion-reject-unsupported-port.diff) | `qubes-video-companion` `b9a06e94a758` | Exit on unsupported webcam port | 5 of 5 tests | |
| [`20`](20-qubes-video-companion-core3ext-qdb-hardening-v2.diff) | `qubes-video-companion` `b9a06e94a758` | Strict parent parsing, `UnicodeDecodeError` handling | 13 of 14 tests (the dropped shutdown hunk's test is expected to fail) | v2 |
| [`21`](21-qubes-builder-rpm-google-chrome-https-repogpg.diff) | `qubes-builder-rpm` `0839bbf74a8a` | Chrome repo over `https`, `repo_gpgcheck=1`, current key | Real `dnf` in Fedora 44 | Pinned key goes stale when Google rotates subkeys |
| [`22`](22-qubes-vmm-xen-stubdom-linux-0005-rate-limit-surface-allocation-failure-logs.patch) | QEMU 9.0.2 stubdomain, on top of [`p3-qemu-902/0004`](../post-saturation/p3-qemu-902/README.md) | Log each failed surface size once | qtest: 42 lines to 1; 8 of 8 VGA cases | qtest with a grant shim, not a live stubdomain |
| [`23`](23-qubes-antievilmaid-label-v2.diff) | `qubes-antievilmaid` `c085d776c499` | Validate the AEM label, refuse symlinks, `nosuid,nodev,noexec`, slot glob | Container simulation, `bash -n` | v2 |
| [`24`](24-qubes-builderv2-rpmbuildinfo-names-v2.diff) | `qubes-builderv2` `12fc331b` | Reject unsafe names in `update-rpmbuildinfo` | Sign and re-sign tests | v2, hardening |
| [`25`](25-qubes-mgmt-salt-dom0-virtual-machines-sys-gui-nopw-v2.diff) | `qubes-mgmt-salt-dom0-virtual-machines` `e0836d54` | Lock instead of `123456`; quote the hash | PyYAML render | v2, hardening |
| [`26`](26-securedrop-workstation-usb-folder-v2.diff) | `freedomofpress/securedrop-workstation` `b7f8edbd` | Accept USB labels with spaces; fix the success message | `ruff`, new test | v2, functional only (security claim refuted) |
| [`27`](27-qubes-rust-vmm-lazy-grant-safety-v2.diff) | `QubesOS/rust-vmm` `os-handle` `f811a5d05cef` | Lazy grant mapping safety in `vm-memory` | `cargo test`, Miri, `clippy` | v2 |
| [`28`](28-rust-vmm-upstream-lazy-grant-safety-v2.diff) | `rust-vmm/rust-vmm` `e2a837dd2831` | Same, upstream | `git apply --check` | v2 |
| [`29`](29-qubes-gentoo-release4.2-tag-verify-and-netvm-packaging.diff) | `QubesOS/qubes-gentoo` `release4.2` `b166e173` | Verify the requested tag itself; NetVM packaging | Real signed tags; `bash -n` | Reaches users only after a version bump and re-signed `Manifest` |
| [`30`](30-qubes-builder-gentoo-clearsigned-digests.diff) | `QubesOS/qubes-builder-gentoo` `c668a714` | Use only the signed part of `DIGESTS` | Real Gentoo files fetched 11 December 2026 | The shipped Gentoo key has expired |
| [`31`](31-qubes-gui-agent-wayland-clipboard-size.diff) | `QubesOS/qubes-gui-agent-wayland` `for-review` `f1d8c106` | `wl_array_add()` size handling | ASan with real `libwayland-server` | Package not shipped |
| [`32`](32-qubes-vmm-xen-stubdom-legacy-dhcp-and-runt-frames.diff) | `QubesOS/qubes-vmm-xen-stubdom-legacy` `63ae2dad` | DHCP options and runt frames | ASan harness | R4.1 only |
| [`33`](33-qubes-gui-agent-xen-hvm-stubdom-legacy-surface-bounds.diff) | `gui-agent-xen-hvm-stubdom` `5f57a593` | GUI conversion bounds | ASan harness | R4.1 only. Review noted QEMU's own renderer path is still unchecked. |
| [`34`](34-whonix-onion-grater-isolation-and-merger-v2.diff) | `Whonix/onion-grater` `347c8f0a` | Per-qube onion ownership, `fullmatch`, merger fixes | Mocked Tor sessions, 22 of 22 | v2. Cross-qube `HS_DESC` is not fixed. |
| [`35`](35-whonix-anon-gw-anonymizer-config-onion-grater-default.diff) | `Whonix/anon-gw-anonymizer-config` `d498a4a6` | Default profile for the new merger | Merger run | Goes with `34` |
| [`36`](36-whonix-firewall-workstation-ipv6-nontcp.diff) | `Whonix/whonix-firewall` `919cbd69` | `meta l4proto != tcp` on the Workstation | Network namespaces; 95 dry-run checks | Same rule as the earlier `44-LOW` proposal |
| [`37`](37-kicksecure-privleap-reset-stream-stdin.diff) | `Kicksecure/privleap` `f78dcfdd` | Reset `StreamStdin` between actions | Parse test; `autopkgtest` (same 2 timing failures before and after) | Hardening |
| [`38`](38-alpine-qports-git-remote-qubes-qrexec-arg-v2.diff) | `ayakael.net/forge/qports` `b4549947` | Restore the trusted qrexec argument | `abuild` verify; server and client test | v2 |
| [`39`](39-alpine-qports-qubes-vm-core-openrc-firewall-proxy-v3.diff) | `qports` `b4549947` | OpenRC nftables firewall, DNAT, updates proxy | `abuild`, `nft -c`, DNAT test | **Withdrawn 12 Dec 2026, kept as a record.** v3 added the `dnat-to-ns-use-openrc.patch` file that v2 listed but left out. The end-to-end run on bare-metal Qubes OS 4.3.2 then showed v3 fails `abuild verify` on Alpine 3.25 (checksum order) and the firewall role still doesn't work: `qubes-iptables` stops at the `/sbin/nft` check and `qubes-core-netvm` needs a missing `network-proxy-setup` ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6cc675df5f28264c829184c2385d64a8cc78043d/proofs/ayakael__qports__mail-series/README.md)). Also withdrawn in a follow-up to the maintainer. |
| [`40`](40-alpine-qports-qubes-input-proxy-v2.diff) | `qports` `b4549947` | Input proxy RPC name and arguments | `abuild`; end to end on bare-metal Qubes OS 4.3.2 with virtual uinput devices ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6cc675df5f28264c829184c2385d64a8cc78043d/proofs/ayakael__qports__mail-series/README.md)) | v2. **Corrected 12 Dec 2026:** the file is now the `git format-patch` with a corrected commit message (same code). The fix is real (device argument, keyboard+mouse devices), but the earlier stated reason, BusyBox `sed` producing `qubes.Inputumouse`, was wrong: the template ships GNU sed. |
| [`41`](41-alpine-qports-ci-https-mirror.diff) | `qports` `b4549947` | CI mirror over HTTPS | Source | |
| [`42`](42-alpine-qubes-builder-alpine-hardening-v2.diff) | `ayakael.net/forge/qubes-builder-alpine` `e96243bf` | HTTPS bootstrap with vendored Alpine keys, no `--allow-untrusted` | Real 3.21 and 3.25 bootstraps | v2 |
| [`43`](43-whonix-qubes-whonix-replace-ips-no-symlink-follow.diff) | `Whonix/qubes-whonix` `f4176a7` | `O_NOFOLLOW` path walk in `replace-ips` | 9 of 9 edge cases | Accepted as is |
| [`44`](44-whonix-kloak-find-wl-compositor-env-injection.diff) | `Whonix/kloak` `bf7ab35` | Validate socket names and runtime dir | Real `scan()` test | Accepted as is |
| [`45`](45-kicksecure-open-link-confirmation-option-injection-v2.diff) | `Kicksecure/open-link-confirmation` `064fb33` | Refuse arguments starting with `-` | End-to-end with real browsers in a container | v2 |
| [`46`](46-mirage-qubes-frame-bounds-and-clipboard-v2.diff) | `mirage/mirage-qubes` `9196ab9` | Frame bounds, `read_line`, clipboard decoding | Shim harness | v2 |
| [`47`](47-qubes-mirage-firewall-nat-port-rng-v2-on-top-of-07.diff) | `mirage/qubes-mirage-firewall`, on top of [`full-tcb-20261210/07`](../full-tcb-20261210/README.md) | Seeded RNG for NAT ports | Source | v2. Use `47` or `48`, not both. |
| [`48`](48-qubes-mirage-firewall-nat-port-rng-v2-standalone.diff) | `mirage/qubes-mirage-firewall` `1c582c8` | Same, standalone | Source | v2 |
| [`49`](49-qubes-mirage-ssh-agent-functional-v2.diff) | `reynir/qubes-mirage-ssh-agent` `d25eb2a7` | Accept `qubes.SshAgent+`, bound frames | Shim harness | v2, functional only; still needs a `mirage-qubes` API update to build |
| [`50`](50-qubes-mirage-dnshole-anti-spoofing.diff) | `palainp/qubes-mirage-dnshole` `2ea93b74` | Client source-address check | Shim harness | |
| [`51`](51-qubes-miragevpn-fragment-reassembly.diff) | `palainp/qubes-miragevpn` `10287804` | Use the reassembled packet | Shim harness; bare metal for #25: fragmented replies 0/6 on `main`, 6/6 with the fix ([record](../../../proofs/robur-coop__qubes-miragevpn__25/README.md)) | Functional |
| [`52`](52-quBSD-host-command-and-clipboard-v2.diff) | `BawdyAnarchist/quBSD` `7e92efc6` | No host `eval` of jail data; `case` validation; `xrdb -nocpp`; paste gate | Shell suites; C ASan/UBSan | v2 |
| [`53`](53-qusal-wireguard-endpoint-dns-and-audiovm-events-v3.patch) | `ben-grande/qusal` `ec65bd82` | `Endpoint` validation, DNS drop rules, `audiovm` policy events | pytest 11 of 11; qrexec policy parser; nftables in a network namespace; live event check on a 4.3 dom0 | v3, the head of [`ben-grande/qusal#148`](https://github.com/ben-grande/qusal/pull/148) (`5d329b7`). v2 is removed: its policy arguments used `:`, which qrexec rejects, and its agent filter was dropped because the maintainer prefers one upstream. |
| [`54`](54-ansible-qubes-length-bounds.diff) | `Rudd-O/ansible-qubes` `0134e170` | Bound length fields from managed qubes | 3 of 3 new tests; 16 of 16 upstream probes | Accepted as is |

## What was left out

The optional `oxenstored` history cap is not published here. Its finding was refuted under the default configuration: `oxenstored` already trims history every 50 ms (upstream commit `864a269682`), and Qubes 4.3.2 runs C `xenstored`. The superseded first versions of every `v2` patch above are not published either.
