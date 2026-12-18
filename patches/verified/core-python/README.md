# Verified core Python, firewall, paranoid restore, qrexec policy and desktop patches

This folder has 25 patches for the main and release 4.3 branches, each fixing one problem. They cover the Qubes core Python code, the firewall of net qubes, paranoid backup restore, the qrexec policy, `qvm-template`, the U2F proxy and app menu icons. Live runs on Qubes OS 4.3.2 are in [Traces 28, 30 and 31](../../../traces/README.md).

## What every patch here passed

Every patch applies cleanly with `git am --whitespace=error` in its repository's series. All but one also apply alone. The series also works with the second-pass `qubes-core-admin.patch`, `qubes-core-agent-linux-firewall-leaks.patch` and `11331a-qubes-core-qrexec-daemon-safety`. See [apply order](#apply-order) for the exception.

Each patch has deterministic tests that fail before the fix and pass after: `pytest`, Linux kernel `ip netns` tests (`nft`, `conntrack` and `flowtable`), or real Qubes backup archives of format v4 with `scrypt`. Each includes all the fixes from the first round of hostile review ([round-1 report](../../../verification/verified-patches/core-python/adversarial-review-round1.md), [full summary and logs](../../../verification/verified-patches/core-python/SUMMARY.md)).

## The patches

### #11318: firewall of named disposables, and timer cleanup

Finding: [#11318](https://github.com/QubesOS/qubes-issues/issues/11318) (`H05A-01` named DispVM firewall persistence & timer cleanup).

Patches: [`11318-qubes-core-admin-dispvm-firewall-main.patch`](11318-qubes-core-admin-dispvm-firewall-main.patch) for `main`, and [`11318-qubes-core-admin-dispvm-firewall-r43.patch`](11318-qubes-core-admin-dispvm-firewall-r43.patch) for `release4.3`.

Result: `6 FAIL` -> `108 PASS` (`main`) / `90 PASS` (`r43`), PEP 734 loop-safe ([SUMMARY](../../../verification/verified-patches/core-python/SUMMARY.md)).

Upstream fix: [qubes-core-admin#1000](https://github.com/QubesOS/qubes-core-admin/pull/1000), which is open.

### #11319: `expire=` rules resynced on `domain-load` and `clone()`

Finding: [#11319](https://github.com/QubesOS/qubes-issues/issues/11319) (`H05A-02` `expire=` firewall resync on `domain-load` & `clone()`).

Patches: [`11319-qubes-core-admin-firewall-expire-reload-main.patch`](11319-qubes-core-admin-firewall-expire-reload-main.patch) for `main`, and [`11319-qubes-core-admin-firewall-expire-reload-r43.patch`](11319-qubes-core-admin-firewall-expire-reload-r43.patch) for `release4.3`.

Result: `3 FAIL` -> `69 PASS` (`main`) / `71 PASS` (`r43`), malformed XML & loop-safe ([SUMMARY](../../../verification/verified-patches/core-python/SUMMARY.md)).

Upstream fix: [qubes-core-admin#999](https://github.com/QubesOS/qubes-core-admin/pull/999), which is open.

Issue [#11317](https://github.com/QubesOS/qubes-issues/issues/11317) was closed by this audit after its claim was retracted ([retracted reports](../../../advisories/retracted/README.md)). The four `11317` patches fix narrower bugs described in [02-MEDIUM](../../../advisories/02-outside-threat-model-worth-fixing/02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md).


### #11317, 11317a: protected tags and `SystemInfoCache`

Finding: [#11317](https://github.com/QubesOS/qubes-issues/issues/11317) (`11317a` `tag-created-vm-with` & `backup-restore-*` protection + `SystemInfoCache` `DispVM.template`).

Patches: [`11317a-qubes-core-admin-tag-created-vm-with-main.patch`](11317a-qubes-core-admin-tag-created-vm-with-main.patch) for `main`, and [`11317a-qubes-core-admin-tag-created-vm-with-r43.patch`](11317a-qubes-core-admin-tag-created-vm-with-r43.patch) for `release4.3`.

Result: `14 FAIL` -> `PASS` + upstream `api_admin.py` `test_303_feature_prohibited` `29/29 PASS` ([SUMMARY](../../../verification/verified-patches/core-python/SUMMARY.md)); refreshed 5 Dec 2026 for `pylint` `max-returns=6` (`5` returns, `0` warnings).

### #11317, 11317b: paranoid restore cleanup

Finding: [#11317](https://github.com/QubesOS/qubes-issues/issues/11317) (`11317b` `qvm-backup-restore --paranoid-mode` fail-closed cleanup & tag/feature strip).

Patches: [`11317b-qubes-core-admin-client-paranoid-restore-main.patch`](11317b-qubes-core-admin-client-paranoid-restore-main.patch) for `main`, and [`11317b-qubes-core-admin-client-paranoid-restore-r43.patch`](11317b-qubes-core-admin-client-paranoid-restore-r43.patch) for `release4.3`.

Result: Resolves all v3 & round-1 blockers + real `scrypt` v4 archive end-to-end restore ([test](../../../verification/verified-patches/core-python/tests/test_11317b_real_policy.py)).

### #11317, 11317c: duplicate IPs and the firewall owner guard

Finding: [#11317](https://github.com/QubesOS/qubes-issues/issues/11317) (`11317c` strict static duplicate-IP rejection & `/qubes-firewall/<ip>/` owner guard; **deploy together with `11317d`**).

Patches: [`11317c-qubes-core-admin-duplicate-ip-firewall-main.patch`](11317c-qubes-core-admin-duplicate-ip-firewall-main.patch) for `main`, and [`11317c-qubes-core-admin-duplicate-ip-firewall-r43.patch`](11317c-qubes-core-admin-duplicate-ip-firewall-r43.patch) for `release4.3`.

Result: `61 PASS` (`main`) / `53 PASS` (`r43`), `lane7` `4/4`, legacy-XML boot safe ([repair summary](../../../verification/verified-patches/frontiers/repair-4-patches-SUMMARY.md)).

### #11317, 11317d: fresh IPs for cloned qubes

Finding: [#11317](https://github.com/QubesOS/qubes-issues/issues/11317) (`11317d` `qubesadmin.app.clone_vm` skip `ip`/`ip6` so cloned VMs allocate fresh IPs cleanly under `11317c`).

Patches: [`11317d-qubes-core-admin-client-clone-skip-ip-main.patch`](11317d-qubes-core-admin-client-clone-skip-ip-main.patch) for `main`, and [`11317d-qubes-core-admin-client-clone-skip-ip-r43.patch`](11317d-qubes-core-admin-client-clone-skip-ip-r43.patch) for `release4.3`.

Result: `qvm-clone` static-IP regression resolved (`lane7` `4/4` + hostile `5/5` PASS: [repair summary](../../../verification/verified-patches/frontiers/repair-4-patches-SUMMARY.md)).

### #11320: forward drop for uplink packets

Finding: [#11320](https://github.com/QubesOS/qubes-issues/issues/11320) (`qubes-ipv4/6.nft` `iifgroup 1` forward drop).

Patches: [`11320-qubes-core-agent-linux-nft-uplink-forward-main.patch`](11320-qubes-core-agent-linux-nft-uplink-forward-main.patch) for `main`, and [`11320-qubes-core-agent-linux-nft-uplink-forward-r43.patch`](11320-qubes-core-agent-linux-nft-uplink-forward-r43.patch) for `release4.3`.

Result: `nft -c -f` + `14/14` kernel `ip netns` packet scenarios (`group 0` preserved) ([SUMMARY](../../../verification/verified-patches/core-python/SUMMARY.md)).

Upstream fix: [qubes-core-agent-linux#705](https://github.com/QubesOS/qubes-core-agent-linux/pull/705), which is open.

### #11321: port ranges and conntrack eviction

Finding: [#11321](https://github.com/QubesOS/qubes-issues/issues/11321) (`H12-01/02` integer port-range & portless/SCTP/IPv6-DNS conntrack eviction).

Patches: [`11321-qubes-core-agent-linux-conntrack-tightening-main.patch`](11321-qubes-core-agent-linux-conntrack-tightening-main.patch) for `main`, and [`11321-qubes-core-agent-linux-conntrack-tightening-r43.patch`](11321-qubes-core-agent-linux-conntrack-tightening-r43.patch) for `release4.3`.

Result: `5 FAIL` -> `27 PASS` + kernel `ip netns` `[OFFLOAD]`/ICMP/SCTP eviction ([SUMMARY](../../../verification/verified-patches/core-python/SUMMARY.md)).

Upstream fix: [qubes-core-agent-linux#704](https://github.com/QubesOS/qubes-core-agent-linux/pull/704), which is open.

### H12-03: IPv6 extension headers

Finding: `H12-03` (`02/24-MEDIUM-OPTIN` IPv6 `meta l4proto` extension-header guard).

Patches: [`h12-04-qubes-core-agent-linux-ipv6-l4proto-main.patch`](h12-04-qubes-core-agent-linux-ipv6-l4proto-main.patch) for `main`, and [`h12-04-qubes-core-agent-linux-ipv6-l4proto-r43.patch`](h12-04-qubes-core-agent-linux-ipv6-l4proto-r43.patch) for `release4.3`.

Result: `nft --debug=netlink` + `ip netns` IPv6 `PadN` TCP/UDP/ICMPv6 `2 FAIL -> 23 PASS` ([SUMMARY](../../../verification/verified-patches/core-python/SUMMARY.md)).

The same `meta l4proto` match was later sent as [qubes-core-agent-linux#714](https://github.com/QubesOS/qubes-core-agent-linux/pull/714), which is open.

### #11324: slashes in app menu items

Finding: [#11324](https://github.com/QubesOS/qubes-issues/issues/11324) (`Appmenus.appicons_create()` slash traversal guard).

Patches: [`11324-qubes-desktop-linux-common-appicons-main.patch`](11324-qubes-desktop-linux-common-appicons-main.patch) for `main`, and [`11324-qubes-desktop-linux-common-appicons-r43.patch`](11324-qubes-desktop-linux-common-appicons-r43.patch) for `release4.3`.

Result: `3 FAIL` -> `24 PASS` (`main`) / `16 PASS` (`r43`), `_private.desktop` allowed ([SUMMARY](../../../verification/verified-patches/core-python/SUMMARY.md)).

Issue #11324 is closed as not planned. A hardening fix is open as [qubes-desktop-linux-common#84](https://github.com/QubesOS/qubes-desktop-linux-common/pull/84).

### H08-01: `qvm-template` keys of disabled repositories

Finding: `H08-01` (`qvm-template` disabled-repository GPG key enforcement).

Patches: [`h08-01-qubes-core-admin-client-qvm-template-main.patch`](h08-01-qubes-core-admin-client-qvm-template-main.patch) for `main`, and [`h08-01-qubes-core-admin-client-qvm-template-r43.patch`](h08-01-qubes-core-admin-client-qvm-template-r43.patch) for `release4.3`.

Result: `2 FAIL` -> `124 PASS` (`main`) / `116 PASS` (`r43`) ([SUMMARY](../../../verification/verified-patches/core-python/SUMMARY.md)).

### H02-01..04: qrexec policy source matching

Finding: `H02-01..04` (`qrexec` policy RemoteVM, multi-GuiVM, `uuid:`, & `@dispvm` source matching).

Patches: [`h02-qubes-core-qrexec-policy-main.patch`](h02-qubes-core-qrexec-policy-main.patch) for `main`, and [`h02-qubes-core-qrexec-policy-r43.patch`](h02-qubes-core-qrexec-policy-r43.patch) for `release4.3`.

Result: `4 FAIL` -> `130+ PASS` on real `SystemInfoCache` schema & `uuid:` source ([SUMMARY](../../../verification/verified-patches/core-python/SUMMARY.md)).

### H07-CAND-01..03: U2F CTAP 2.1 checks

Finding: `H07-CAND-01..03` (`qubes-app-u2f` CTAP 2.1 `ClientPIN` permissions & deep CBOR sanitization).

Patch for `main`: [`h07-qubes-app-u2f-ctap-main.patch`](h07-qubes-app-u2f-ctap-main.patch). Upstream has no `release4.3` branch, and R4.3 ships `main`.

Result: `3 FAIL` -> `76 PASS` + deep nested CBOR strip & `python-fido2` `1.1.0`–`2.2.1` round-trip (`81/81 PASS`: [repair summary](../../../verification/verified-patches/frontiers/repair-h07-11317b-SUMMARY.md)).

## Apply order

Since 7 December 2026, `11319-qubes-core-admin-firewall-expire-reload-main.patch` stacks on `11317c` and `11318` on `qubes-core-admin` `main` at `da440b65e2`. It needs the context lines of `11317c` in `qubes/vm/mix/net.py`, and it calls `Firewall.cancel_expire_timer()`, which `11318` adds. Since 9 December 2026 the same holds on `release4.3` at `16d5a73334`: apply `11318-qubes-core-admin-dispvm-firewall-r43.patch` before `11319-qubes-core-admin-firewall-expire-reload-r43.patch`, which calls `Firewall.cancel_expire_timer()`.

Deploy `11317c` together with `11317d`.

## Rebases and lint clean-up, 6 to 9 December 2026

On 6 December 2026, `QubesOS/qubes-core-admin` `main` moved to `da440b65e2`. That commit merged pull request #992 (as `99478535f5`) and pull request #979, which removed `has_firewall()` and `import os` from `qubes/vm/mix/net.py`. The `main` files of `11317c`, `11318` and `11319` were rebased onto it, and only the lines that upstream moved changed:

- one context line in `11317c`
- in `11318`, `has_firewall()` written out as its former body, and `import os` added to `qubes/vm/dispvm.py`
- in `11319`, `import os` put back in `net.py`

With `11317a`, `s5b`, the rebased [`p6`](../post-saturation/p6-qubesd-net-whonix/README.md) file and [`pass2-unified/qubes-core-admin-main.patch`](../post-saturation/pass2-unified/README.md), the stack applies cleanly onto `da440b65e2` with `git am --whitespace=error`. None of the 17 commits introduces a new unit test failure.

On 7 December 2026 the three `main` files were replaced, together with `s5b` and the P6 and Pass-2 `main` files, by versions that pass the upstream `pylint` and `black -l80` jobs at every commit. `11318` now sets `self._expire_timer = None` in `Firewall.__init__` and adds a public `Firewall.cancel_expire_timer()`, which `11319` uses, so on `main` `11319` needs `11318`. One test was renamed, a few lines rewrapped and two clock-dependent tests given a 5-second margin. The seven-file stack applies cleanly onto `da440b65e2`, with the final tree `0ddb0d11bf59` and no new unit-test failure at any commit.

Upstream `main` then moved to `73933dd1f5`, with pull requests #929, #991 and #993 of 7 December 2026. There `11317a`, `11317c`, `11318`, `11319` and the Pass-2 file still apply, but the `s5b` file (`qubes/ext/pci.py`) and the P6 `main` file (`qubes/vm/qubesvm.py`) did not. Both were rebased onto `73933dd1f5` on 8 December 2026 and replace the older files, so the rebased files no longer apply on `da440b65e2`. The stack gives the tree `035f75e8fb0c`. It passed container builds, `pylint`, `black` and `mypy`, and the unit tests with no new failure.

On 9 December 2026 the `release4.3` stack on `16d5a73334` was lint-cleaned the same way: `11317a-r43`, `11317c-r43`, `11318-r43`, `11319-r43`, `s5b-r43`, `p6-r43` and `pass2-r43`. All 17 `release4.3` states had 0 new `pylint`, `black -l80` or `mypy` findings. `11317a-r43` registers 5 `ext_admin` tests, and `%files` entries were added to `rpm_spec/core-dom0.spec.in`, so that Fedora 41 `rpmbuild -bb` passes on both `main` `cbc49fc803` and `release4.3` `16d5a73334`. That day `pass2-unified/qubes-core-admin-{main,r43}.patch` also added the `%files` line for `qubes/tests/test_security_hardening.py`, checked on both branches with a real `rpmbuild -bb`.

Two model families reviewed each step. All reviews passed:

<details>
<summary>Review records of the rebases and the lint clean-up</summary>

- 6 December stack: [`claude-fable-5-2` P7 review](../../../verification/verified-patches/post-saturation/reviews/fable-5-2-p7-pass2-and-rebases-review.md), round 3.
- 7 December lint clean-up: `claude-fable-5-2` (the same review, round 4: PASS as a stack) and `gemini-4-carbon` ([cross-signoff](../../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-post-saturation-cross-signoff-review.md), round 6: PASS).
- 8 December rebases: `claude-fable-5-2` ([Dec-08 review](../../../verification/verified-patches/post-saturation/reviews/fable-5-2-dec08-rebases-review.md) R1, [P7 review](../../../verification/verified-patches/post-saturation/reviews/fable-5-2-p7-pass2-and-rebases-review.md) R7) and `gemini-4-carbon` ([cross-signoff](../../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-post-saturation-cross-signoff-review.md) R8), all PASS.
- 9 December `release4.3` lint and RPM fixes: [`claude-fable-5-2`](../../../verification/verified-patches/post-saturation/reviews/fable-5-2-dec09-v2-rebases-lint-and-rpm-review.md) and [`gemini-4-carbon`](../../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-dec09-v2-rebases-lint-and-rpm-review.md), `20/20` PASS.

</details>

The `main` test counts above and the SHA-256 values in [`SUMMARY.md`](../../../verification/verified-patches/core-python/SUMMARY.md) refer to the files for `afb194637fe5` replaced on 8 December 2026. The current hashes are in `SHA256SUMS.txt`, which was also updated on 5 December 2026 for the `pylint` `R0911` fold of `11317a`.

## Compatible patches in other folders

The `qubesd`, `qrexec`, U2F, NetVM and firewall, Whonix and unified Pass-2 patches of 4 and 5 December 2026 stack cleanly with this folder:

- [`../saturation/s5-admin-salt-ansible-aem/`](../saturation/s5-admin-salt-ansible-aem/) and [`../saturation/s6-ipc-unpacker-usb-auth/`](../saturation/s6-ipc-unpacker-usb-auth/): the truthiness of PCI `permissive="False"` in `qubes-core-admin`, `<device>` restore in `core-admin-client`, IPv6 `%iface` RDNSS in `qubes-firewall`, the `RemoteVM` fallback of `qrexec`, and `CTAPHID.CBOR` in `u2f`
- [`../post-saturation/p5-ipc-userspace/`](../post-saturation/p5-ipc-userspace/README.md): the policy guard for deleted DispVMs in `qubes-core-qrexec`, and `CTAPHID` and CBOR framing in `qubes-app-u2f`
- [`../post-saturation/p6-qubesd-net-whonix/`](../post-saturation/p6-qubesd-net-whonix/README.md): invalidation of firewall, tags and expiry for `preload-dispvm`, cleanup after a cancelled `QubesVM.start()`, `qubes-iptables` with IPv6 disabled, the port-53 `conntrack -D` flush, `onion-grater` and `whonix-firewall` ([`49-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md))
- [`../post-saturation/pass2-unified/`](../post-saturation/pass2-unified/README.md): Pass-2 series that don't overlap, for `main` and `release4.3` of `qubes-core-admin`, `qubes-core-agent-linux`, `qubes-core-admin-linux`, `qubes-core-admin-addon-whonix`, `qubes-core-libvirt` and `qubes-mgmt-salt-dom0-update`

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
