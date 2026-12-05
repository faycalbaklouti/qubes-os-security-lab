# Lane P6 Staged Patches — `qubesd`, NetVM/Firewall, & Whonix (`out/p6-qubesd-net-whonix/`)

All patches in this directory apply cleanly with `git am --whitespace=error` on top of the verified `/srv/qubes-lab/tracker/patches/verified/` stack (with either the original verified patches or the lint/CI-hardened replacements in `../fixups-existing/`, and commuting in either order with `../pass2-unified/`). Every commit preserves `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`.

## Critical Drops Enforced

1. **`P6-1` (`devices_denied` `mode != 'manual'`) — DROPPED:** Upstream confirmed `devices_denied` is intentional UI manual-attach protection (`QubesOS/qubes-issues#11323`), and rejecting `mode='required'` broke `qvm-device <cls> attach --persistent`.
2. **`P6-5b` (`qubes-nmhook` `down`/`reapply`/`dns-change`) — DROPPED:** Running `qubes-setup-dnat-to-ns` on NetworkManager `down`/`dns-change` repointed VPN qube DNS to the clearnet ISP resolver on WireGuard tunnel drop. Zero `qubes-nmhook` changes are included.
3. **`P6-8` (`anon-ws-disable-stacked-tor` `[...]` IPv6 brackets) — DROPPED:** Real `systemd-socket-proxyd` splits on the last colon without stripping `[` / `]`; upstream's unbracketed `fd19:c33d:88bc::10:9050` works whereas bracketed literals fail with `Name or service not known`.
4. **`cancel_start()` / `QubesVM.start()` cancellation hunks on `qubes-core-admin` `release4.3` — DROPPED:** `cancel_start()` does not exist on `release4.3`; `qubes-core-admin-r43.patch` contains zero `qubes/vm/qubesvm.py` changes.

## Patch Inventory & Cross-Signoff Target 4 Incorporations

| File | Base Branch & Upstream Commit | Commits | Summary |
|---|---|---:|---|
| `qubes-core-admin-main.patch` | `origin/main` (`afb19463`) + verified stack | 4 | **P6-2:** `DispVM` preload invalidation on firewall/tag/rule-expiry (`_had_expired_rule`, `_template_tags` + `_preload_self_tags` snapshots catching both template & direct `disp.tags` edits, `GUI`/`AUDIO` `clone-properties` handlers, `pylint` `R0911` clean) + **P6-3:** `QubesVM.start()` `(Exception, CancelledError)` cleanup (`try/finally: self.startup_task = None`, `try/finally` around `notify_failed_startup` including `libvirtError`, domain destroy before `storage.stop()`, `_lifecycle_waiter` `try/finally` around `yield`), `vm_remove` re-check under `startup_lock`, and `vm_volume_import_end` serialized under `startup_lock`. |
| `qubes-core-admin-r43.patch` | `origin/release4.3` (`16d5a733`) + verified stack | 3 | **P6-2** (`Optional[frozenset]` matching `release4.3` typing style, `GUI`/`AUDIO` `clone-properties`, `_had_expired_rule`, `pylint` clean) + **P6-3b** (`vm_remove`) + **P6-3c** (`vm_volume_import_end` under `startup_lock`). **No `qubesvm.py` / `cancel_start()` changes.** |
| `qubes-core-agent-linux-main.patch` | `origin/main` (`573c5c05`) + verified stack | 2 | **P6-4:** 3-hunk `qubes-iptables` IPv6-disabled fix (`$ipt = "ipv6"`, `ct state established,related accept` for in-qube tunnel replies, `table ip6 qubes` `custom-input`/`custom-forward` preservation, `delete table ip6 qbs-filter` in `qubes-ipv6.nft`, `TestQubesIptables`) + **P6-5a:** `qubes-setup-dnat-to-ns` port-53 `conntrack -D` flush with quiet `sys.exit(nft.returncode)` error handling (**zero `qubes-nmhook` changes**). |
| `qubes-core-agent-linux-r43.patch` | `origin/release4.3` (`e1cf5585`) + verified stack | 2 | Same 2 commits (**P6-4** + **P6-5a**) cleanly based on `release4.3`. |
| `onion-grater-main.patch` | `origin/master` (`347c8f0`) + `onion-grater-main.patch` (frontiers) | 4 | **P6-6** split into 4 single-concern commits: (1) non-ASCII `510` handling + ASCII control-byte filter rejecting embedded `\x00` and bare `\r` (`body = line[:-2] if line.endswith("\r\n") else line[:-1]`); (2) case-insensitive tokenized `tor-browser-mode` `GETINFO circuit-status` hardening; (3) `add_allowed_confs_commands()` regex escaping/grouping + multi-filter `RuntimeError` fix; (4) `own-onions-only: true` on `HS_DESC` in `40_cwtch.yml`, `40_haveno.yml`, `40_onionshare.yml`. Zero new `pylint` warnings. |
| `whonix-firewall.patch` | `origin/master` (`919cbd6`) + `whonix-firewall.patch` (`s8`) | 3 | **P6-7** split into 3 single-concern commits: (1) drop `nd-redirect` across Gateway, Workstation, and `whonix-host-firewall`, and restrict Gateway `nd-router-advert` to `EXT_IF`; (2) `meta l4proto` in `firewall-common`; (3) `timesync-fail-closed` `oifname "lo"` port rejections across all local/loopback interface IPs (`127.0.0.2`, `10.152.152.10`, `fd19:c33d:88bc::10`) with `oifname "lo" tcp dport 9108 skuid != "${SDWDATE_USER}" counter reject`, fail-closed `else` `9108` reject when `SDWDATE_USER` is empty, and `tests/test_firewall_dry_run.sh` assertions (97/97 passing). |

## SHA-256 Checksums

See `SHA256SUMS.txt` (`sha256sum -c SHA256SUMS.txt`).
