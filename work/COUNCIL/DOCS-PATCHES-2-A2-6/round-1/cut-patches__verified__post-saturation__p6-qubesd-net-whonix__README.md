# `qubesd`, net qube firewall and Whonix: preloaded disposables, IPv6-off rules, DNS after a server change, and Whonix hardening (`p6-qubesd-net-whonix`)

 Preloaded disposables can keep an old firewall or old tags after the template changes. The "IPv6 is off" firewall rules are never loaded inside qubes. A net qube or VPN qube can keep sending one DNS flow to the old resolver after its DNS servers change. The files also fix `qubesd` when a qube start is cancelled, and harden `onion-grater` and `whonix-firewall`.

None meets the Qubes security bulletin criteria. See [`49-MEDIUM`](../../../../advisories/02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md). Both placement reviews after Trace 41 keep `P6-2` in folder `02`.

## The patches

| File | Fix and base |
|---|---|
| [qubes-core-admin-main.patch](qubes-core-admin-main.patch)<br>4 commits | `P6-2`: preloaded disposables of a template whose firewall, tags or expiring rules changed; `P6-3`: clean-up when a qube start is cancelled, a double removal, and a volume import during start. Base: `origin/main` **`73933dd1f5`** with the rebased, lint-cleaned `11317c` / `11318` / `11319` stack. |
| [qubes-core-admin-r43.patch](qubes-core-admin-r43.patch)<br>3 commits | `P6-2`, and from `P6-3` only the removal and import fixes: on `release4.3` nothing can cancel a start. Base: `origin/release4.3` (`16d5a733`) with the verified stack. |
| [qubes-core-agent-linux-main.patch](qubes-core-agent-linux-main.patch)<br>2 commits | `P6-4`: the IPv6-off rules are never loaded; `P6-5a`: DNS flows keep going to the previous resolver. Base: `origin/main` (`573c5c05`) with the verified stack. |
| [qubes-core-agent-linux-r43.patch](qubes-core-agent-linux-r43.patch)<br>2 commits | The same 2 commits. Base: `origin/release4.3` (`e1cf5585`) with the verified stack. |
| [onion-grater-main.patch](onion-grater-main.patch)<br>4 commits | `P6-6`: control bytes in replies, the Tor Browser mode filter, regex escaping, and onion-service events of other workstations on a shared `sys-whonix`. Base: `origin/master` (`347c8f0`) with [`onion-grater-main.patch`](../../frontiers/onion-grater-main.patch). |
| [whonix-firewall.patch](whonix-firewall.patch)<br>3 commits | `P6-7`: redirect and router-advertisement handling, IPv6 protocol matching, and a Tor bypass over loopback in the non-default `timesync-fail-closed` mode. Base: `origin/master` (`919cbd6`) with [`whonix-firewall.patch`](../../saturation/s8-whonix-kicksecure/whonix-firewall.patch). |

All 6 files apply cleanly with `git am --whitespace=error` on top of the [`patches/verified/`](../../README.md) stack ([`core-python/`](../../core-python/README.md), [`frontiers/`](../../frontiers/README.md) and [`saturation/`](../../saturation/README.md), which include the `pylint`, `onion-grater` and `whonix-firewall` refreshes of 5 December 2026). They apply in either order with [`../pass2-unified/`](../pass2-unified/README.md). Every commit keeps `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`.

## Where they were sent

State on 17 December 2026, from [advisory 49](../../../../advisories/02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md#fix-and-upstream):

| Item | Upstream |
|---|---|
| Preloaded disposables (`P6-2`) | Issue [#11372](https://github.com/QubesOS/qubes-issues/issues/11372) (labelled `P: default`) and pull request [qubes-core-admin#1015](https://github.com/QubesOS/qubes-core-admin/pull/1015). ben-grande reviewed the pull request on 16 December ("Looks alright."). Not merged. |
| IPv6-off rules (`P6-4`) | Issue [#11375](https://github.com/QubesOS/qubes-issues/issues/11375) and pull request [qubes-core-agent-linux#710](https://github.com/QubesOS/qubes-core-agent-linux/pull/710), both open, no maintainer comment |
| DNS after a server change (`P6-5a`) | Issue [#11376](https://github.com/QubesOS/qubes-issues/issues/11376) and pull request [qubes-core-agent-linux#711](https://github.com/QubesOS/qubes-core-agent-linux/pull/711), both open, no maintainer comment |
| `onion-grater` profiles (`P6-6`) | The cross-workstation leak of the opt-in profiles is issue [Whonix/onion-grater#15](https://github.com/Whonix/onion-grater/issues/15), tagged `[sec:mid]` by this audit, with pull request [#16](https://github.com/Whonix/onion-grater/pull/16). Both open, no maintainer comment. |
| `qubesd` start (`P6-3`), `whonix-firewall` (`P6-7`) | Advisory 49 records no submission |

## Dropped changes

1. `P6-1` (`devices_denied` `mode != 'manual'`) was dropped. Upstream confirmed that `devices_denied` deliberately protects manual attachment in the UI (`QubesOS/qubes-issues#11323`), and rejecting `mode='required'` broke `qvm-device <cls> attach --persistent`.
2. `P6-5b` (`qubes-nmhook` on `down`, `reapply` and `dns-change`) was dropped. Running `qubes-setup-dnat-to-ns` on a NetworkManager `down` or `dns-change` sent the VPN qube's DNS back to the clearnet ISP resolver when a WireGuard tunnel dropped. The files contain zero `qubes-nmhook` changes.
3. `P6-8` (`[...]` brackets around IPv6 in `anon-ws-disable-stacked-tor`) was dropped. `systemd-socket-proxyd` splits on the last colon without stripping brackets. Upstream's unbracketed `fd19:c33d:88bc::10:9050` works, while bracketed literals fail with `Name or service not known`.
4. The cancellation hunks for `cancel_start()` / `QubesVM.start()` on `qubes-core-admin` `release4.3` were dropped. `cancel_start()` does not exist on `release4.3`, and `qubes-core-admin-r43.patch` contains zero `qubes/vm/qubesvm.py` changes.

## Live test of `P6-2` (Trace 41, 5 and 6 December 2026)

Commit 1 of `qubes-core-admin-r43.patch` was run live before and after on stock `qubes-core-dom0-4.3.53` in [Trace 41](../../../../traces/41-live-preload-dispvm-p602-firewall-expire-and-tags-pre-and-post.txt): `2/2 -> 0` echo requests left `sys-net`, for both the tightening case and the expiry case.

The stock 4.3.53 test omitted one `firewall.py` hunk for `_on_expire_timer()`, which only `11319` adds. Other hunks applied with fuzz, and the two-line "qube directory still exists" guard from the **`11318`** patch was added at the top of `_expire_rules()`. The published stack (`11318` + `11319` + commit 1) is unit-tested only. All three requests after the fix were cold starts (about 41–43 s). Only unit tests showed that an unchanged template still supplies a waiting disposable.

**Do not use commit 1 without the `11319` fix.** The placement review's unit test (not live) showed that on stock 4.3.53 with commit 1 alone, once a temporary template rule expires, every newly preloaded disposable is immediately judged outdated, so preloading stops working for that template until its rules are saved again or `qubesd` restarts. With `11318` + `11319` + commit 1 this doesn't happen. One case remains: saving an already expired rule. The review's proposed three-line change to `Firewall.clone()`, which skips already expired rules, is **not** part of this patch and has had no second review or live test.

## Rebases (6 to 8 December 2026)

Upstream `qubes-core-admin` `main` moved to `da440b65e2`, which contains pull request `#992` (merged as `99478535f5`; it moved the call that writes a qube's xenstore entries) and pull request `#979` (it removed `has_firewall()` and `import os` from `qubes/vm/mix/net.py`). `qubes-core-admin-main.patch` here was rebased: only commit 2/4 changed, and it keeps the xenstore call where upstream now has it. With the rebased [`11317c`](../../core-python/11317c-qubes-core-admin-duplicate-ip-firewall-main.patch), [`11318`](../../core-python/11318-qubes-core-admin-dispvm-firewall-main.patch) and [`11319`](../../core-python/11319-qubes-core-admin-firewall-expire-reload-main.patch) files, the unchanged `11317a` and `s5b`, and [`pass2-unified/qubes-core-admin-main.patch`](../pass2-unified/README.md), the stack applies cleanly onto `da440b65e2`. Round 3 of the P7 review passed this file, with no new unit-test failure at any of the 17 commits.

On 7 December 2026 the file was refreshed for the lint-cleaned `11319`. Only two context blocks in `qubes/firewall.py` changed, with no code change, and it passed again (round 4 of that review, and Round 6 of the cross-signoff). Stack tree: `0ddb0d11bf59`. `release4.3` did not move, so `qubes-core-admin-r43.patch` is unchanged.

Upstream `main` has since moved to `73933dd1f5` (pull requests `#929`, `#991` and `#993`, 7 December 2026). There `11317a`, `11317c`, `11318`, `11319` and the Pass-2 file still apply, but the `s5b` file (`qubes/ext/pci.py`) and the P6 `main` file (`qubes/vm/qubesvm.py`) did not. Both were rebased onto `73933dd1f5` on 8 December 2026 and replace the older files; the stack gives tree `035f75e8fb0c`. They passed container builds, `pylint`, `black` and `mypy`, and the unit tests with no new failure. The rebased files no longer apply on `da440b65e2`.

In the rebase of 8 December, commit 2/4 (`notify_failed_startup()`) keeps upstream's new ASCII escaping of the failure reason. The earlier bases were `da440b65e2` and `afb19463`. A non-blocking note from the review: the unchanged `pass2-unified/qubes-core-admin-main.patch` adds `qubes/tests/test_security_hardening.py` without a `%files` line in `rpm_spec/core-dom0.spec.in`, which matters if you build an RPM.

<details>
<summary>Commit details</summary>

### `qubes-core-admin-main.patch` (4 commits)

`P6-2`: invalidation of the default-on `DispVM` preload (`preload-dispvm-max=1` at `>= ~15 GiB` RAM) on firewall, tag and rule-expiry changes (`_had_expired_rule`, and `_template_tags` + `_preload_self_tags` snapshots that catch both template edits and direct `disp.tags` edits), plus `GUI` / `AUDIO` `clone-properties` handlers that fix upstream's wrong protected policy tags `audiovm-dom0` / `guivm-dom0` on DispVMs with a non-default `audiovm` / `guivm` (`pylint` `R0911` clean).

`P6-3`: clean-up in `QubesVM.start()` for `(Exception, CancelledError)` (`try/finally: self.startup_task = None`, `try/finally` around `notify_failed_startup` including `libvirtError`, domain destroy before `storage.stop()`, `try/finally` around `yield` in `_lifecycle_waiter`), a re-check of `vm_remove` under `startup_lock`, and `vm_volume_import_end` serialized under `startup_lock`.

### `qubes-core-admin-r43.patch` (3 commits)

`P6-2` (`Optional[frozenset]`, matching the typing style of `release4.3`, the `GUI` / `AUDIO` `clone-properties` handlers, `_had_expired_rule`, `pylint` clean), `P6-3b` (`vm_remove`) and `P6-3c` (`vm_volume_import_end` under `startup_lock`). 

### `qubes-core-agent-linux-main.patch` and `-r43.patch` (2 commits each)

`P6-4`: a 3-hunk fix of `qubes-iptables` for IPv6 disabled (`$ipt = "ipv6"`, `ct state established,related accept` for tunnel replies inside the qube, keeping `custom-input` / `custom-forward` of `table ip6 qubes`, `delete table ip6 qbs-filter` in `qubes-ipv6.nft`, and `TestQubesIptables`).

`P6-5a`: a port-53 `conntrack -D` flush in `qubes-setup-dnat-to-ns`, which evicts persistent UDP and TCP DNS flows that otherwise keep reaching the previous resolver or bypass the `dnat-dns` `drop`, with quiet error handling through `sys.exit(nft.returncode)`. 

### `onion-grater-main.patch` (4 commits)

`P6-6`:

1. handling of non-ASCII `510` replies, and an ASCII control-byte filter that rejects an embedded `\x00` (which stops the `Flags=DiscardPK` truncation in `40_wahay.yml` on real Tor `0.4.9.15`) and a bare `\r` (`body = line[:-2] if line.endswith("\r\n") else line[:-1]`);
2. tokenized hardening of `GETINFO circuit-status` in `tor-browser-mode` against trailing-space and multi-key bypasses;
3. regex escaping and grouping in `add_allowed_confs_commands()`, and a fix for the multi-filter `RuntimeError`;
4. `own-onions-only: true` on `HS_DESC` in `40_cwtch.yml`, `40_haveno.yml` and `40_onionshare.yml`, which stops the exposure of `.onion` metadata across workstations on a shared `sys-whonix`.

Zero new `pylint` warnings.

### `whonix-firewall.patch` (3 commits)

`P6-7`:

1. drop `nd-redirect` across Gateway, Workstation and `whonix-host-firewall`, and restrict the Gateway's `nd-router-advert` to `EXT_IF`;
2. `meta l4proto` in `firewall-common`;
3. close the local-IP Tor bypass of `timesync-fail-closed` over `oifname "lo"` across all local and gateway interface IPs (`127.0.0.1:9108`, `9152-9229`, `127.0.0.2`, `10.152.152.10`, `fd19:c33d:88bc::10`) with `oifname "lo" tcp dport 9108 skuid != "${SDWDATE_USER}" counter reject`, a fail-closed `else` reject of `9108` when `SDWDATE_USER` is empty, and assertions in `tests/test_firewall_dry_run.sh` (97/97 passing).

</details>

<details>
<summary>Review records</summary>

Reviewed by both `claude-fable-5-2` ([`verify-fable-p6.md`](../../../../verification/verified-patches/post-saturation/reviews/verify-fable-p6.md)) and `gemini-4-carbon` ([`verify-carbon-p6.md`](../../../../verification/verified-patches/post-saturation/reviews/verify-carbon-p6.md), and Targets `4A`–`4G` of [`cross-signoff-rounds-1-2-3.md`](../../../../verification/verified-patches/post-saturation/reviews/cross-signoff-rounds-1-2-3.md)).

The rebase onto `da440b65e2` was checked in round 3 of the [`claude-fable-5-2` P7 review](../../../../verification/verified-patches/post-saturation/reviews/fable-5-2-p7-pass2-and-rebases-review.md) (PASS for this file), and the refresh of 7 December in its round 4 and in Round 6 of the `gemini-4-carbon` [cross-signoff](../../../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-post-saturation-cross-signoff-review.md). The rebase onto `73933dd1f5` of 8 December passed the dual `claude-fable-5-2` [Dec-08 review](../../../../verification/verified-patches/post-saturation/reviews/fable-5-2-dec08-rebases-review.md) R1 / [P7 review](../../../../verification/verified-patches/post-saturation/reviews/fable-5-2-p7-pass2-and-rebases-review.md) R7 and `gemini-4-carbon` [cross-signoff](../../../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-post-saturation-cross-signoff-review.md) R8 (PASS). The non-blocking `%files` note above is from that `claude-fable-5-2` review.

The warning not to use commit 1 without `11319` comes from the `claude-fable-5-2` placement review. The two placement reviews after Trace 41 are [`claude-fable-5-2`](../../../../verification/verified-patches/post-saturation/reviews/fable-5-2-p6-2-preload-placement-review.md) and [`gemini-4-carbon`](../../../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p6-2-preload-placement-review.md).

</details>

## Checksums

See `SHA256SUMS.txt` (`sha256sum -c SHA256SUMS.txt`).

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
