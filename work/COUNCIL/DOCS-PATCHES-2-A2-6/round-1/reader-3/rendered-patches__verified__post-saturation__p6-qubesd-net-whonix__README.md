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

[collapsed: Commit details]

[collapsed: Review records]

## Checksums

See `SHA256SUMS.txt` (`sha256sum -c SHA256SUMS.txt`).

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
