# Lane EXP-U8-ver — Independent Skeptical Verification Summary (12 Dec 2026)

Independent senior-maintainer verification of all 7 bug reports from lane `EXP-U8` against current upstream `main` commits, live Qubes OS 4.3.2 (`aws4-lab-dom0`, `boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a`, `qubes-core-admin-client-4.3.36-1.fc41.noarch`, live `sys-whonix` `whonix-gateway-18` `sdwdate 3:28.5-1`), and clean Dune/Python/shellcheck harnesses on `aws2`.

## Verdict Matrix

| ID | Component | Verdict | `[kind:priority]` | Key Skeptical Finding / Patch Improvement | Submission Recommendation |
|---|---|---|---|---|---|
| `EXP-U8-03` | `QubesOS/qubes-core-admin-client` (`4.3.36` / `main` `9bd168a0`) | **`CONFIRMED_E2E`** | `[sec:mid]` | Reproduced live on `aws4-lab-dom0` (`--verify-only` overwrote sentinel; pre-auth FIFO hung >5s without passphrase). Upgraded patch from `os.unlink` (TOCTOU race vs concurrent `tar`) to `tar -ixvk --no-same-owner --no-same-permissions` + `_ensure_regular_in_tmpdir` + atomic `O_CREAT\|O_EXCL\|O_NOFOLLOW` `_prepare_decrypt_output`; removed stray `qvm-start-gui.rst` symlink diff. | File `QubesOS/qubes-issues` + ready-to-merge PR on `QubesOS/qubes-core-admin-client` |
| `EXP-U8-04` | `QubesOS/qubes-core-admin-client` (`main` `9bd168a0` + PR `#545`) | **`CONFIRMED_E2E`** | `[bug:low]` | Confirmed live on `aws4-lab-dom0` that open PR `#545` alone STILL exits `0` on truncated 2-chunk uncompressed `dom0-home` (and harness confirms `_handle_volume_data` still swallows storage exceptions). 48-line incremental delta on `#545` fixes both and passes honest 2-chunk restore + `46/46` upstream tests. | Fold 48-line incremental fix into existing open PR `QubesOS/qubes-core-admin-client#545` (no separate PR) |
| `EXP-U8-01` | `mirage-net-xen 2.1.9` + `shared-memory-ring 3.2.1` (+ PR `#46`) | **`CONFIRMED_HARNESS`** | `[sec:mid]` | Verified pinned versions in `qubes-mirage-firewall` (`1c582c8`) & `qubes-mirage-dnshole` (`2ea93b7`). Confirmed `6/6` fail even WITH `shared-memory-ring#46` applied; `6/6` pass post-fix + `dune runtest shared-memory-ring io-page` `rc=0`. | **Rule 7e:** Upstream issues FIRST (no new PRs until maintainers react) on `mirage/mirage-net-xen`; comment `(req_prod - rsp_prod_pvt)` gap on `mirage/shared-memory-ring#46` |
| `EXP-U8-02` | `mirage-tcpip 9.0.1` (`ndpv6.ml`) + `qubes-miragevpn` (`10287804`) | **`CONFIRMED_HARNESS`** (`ndpv6.ml`) / **`REFUTED`** (`arp 4.0.0` client-VIF OOM) | `[sec:mid]` | `ndpv6.ml` `6/6` `Invalid_argument` crashes confirmed & reachable via `qubes-miragevpn/config.ml` (`create_ipv6` + `direct_stackv4v6` + pinned `mirage-net-xen 2.1.5`). **Refuted** `EXP-U8`'s client-VIF `arp 4.0.0` `OSEC-2026-02` OOM claim: `arp_handler.ml` drops unsolicited replies (`entries 1` after 2500 replies) and `vif.ml:Client_arp.query` never inserts `Pending` entries. | **Rule 7e:** Upstream issues FIRST (no PRs) on `mirage/mirage-tcpip` (`ndpv6.ml`) and `robur-coop/qubes-miragevpn` (stale `Dockerfile` pin), omitting the refuted client-VIF ARP claim |
| `EXP-U8-07` | `Kicksecure/sdwdate` (`main` `8bc75a5` `3:29.6-1` / shipped `3:28.5-1`) | **`CONFIRMED_HARNESS`** | `[bug:low]` | Live `sys-whonix` (`whonix-gateway-18`) runs `3:28.5-1` (no `+8h` grace yet, overshoot bounded to `valid-until` ~2–3h), while upstream `main` (`8bc75a5`, `3:29.6-1`) adds `+8h` grace (~10–11h) and still writes unclamped `time.time()` to persistent `/var/lib/sdwdate/time-replay-protection-utc-unixtime`. Requires 2-of-3 pool collusion in first-boot round. | Upstream issue (optional minimal PR) on `Kicksecure/sdwdate` (not `QubesOS/qubes-issues`) |
| `EXP-U8-05` | `rustybird/qubes-app-split-browser` (`0.17.5`, `3bf9c085`) | **`CONFIRMED_HARNESS`** | `[sec:mid]` | Confirmed `sb.js:215` uses `getSystemPrincipal()`, unrestricted bookmark schemes, and `sanitize_utf-8` passes controls/BiDi. Added `sys.stdin.reconfigure(newline='\n')` + `U+061C` and removed stray `debian/copyright` diff; `4/4` pass + `shellcheck -x` `rc=0`. Live Firefox `createNullPrincipal({})` check still needed before PR. | Quick live Firefox check of `sb.js`, then upstream issue + PR on `rustybird/qubes-app-split-browser` |
| `EXP-U8-06` | `QubesOS/qubes-dist-upgrade` (`4.2.5`, `2e50777`) | **`DOWNGRADED`** | `[bug:low]` | Code bugs are real, but downgraded because default Qubes AppVMs/Templates ship passwordless sudo (only a boundary with `user-sysmaint-split`/passworded sudo). Fixed regression bug in `EXP-U8`'s `bash -s` patch (where `dnf`/`apt-get` inherit stdin and could consume the script) by using root-owned `mktemp /run/qubes-dist-upgrade.XXXXXX` + `</dev/null`. | Tracker-only (or single minor `[bug:low]` issue; do not open PR per rule 7d) |

## Live E2E Verbatim Excerpts (`aws4-lab-dom0`, `boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a`)

### `EXP-U8-03` & `EXP-U8-04`
```text
[EXP-U8-03 STOCK_4.3.36] T1_symlink: rc=1 sentinel='MODIFIED_BY_VERIFY_ONLY\n'
[EXP-U8-03 STOCK_4.3.36] T2_fifo: rc=-999 dt=5.01s err_tail=TIMEOUT
[EXP-U8-03 MAIN_9bd168a0] T1_symlink: rc=1 sentinel='MODIFIED_BY_VERIFY_ONLY\n'
[EXP-U8-03 MAIN_9bd168a0] T2_fifo: rc=-999 dt=5.01s err_tail=TIMEOUT
[EXP-U8-03 PATCHED_F03] T1_symlink: rc=1 sentinel='ORIGINAL_UNTOUCHED\n' err_tail=qvm-backup-restore: error: Refusing pre-existing or unsafe output path in backup archive vm1/private.img.000: [Errno 17] File exists
[EXP-U8-03 PATCHED_F03] T2_fifo: rc=1 dt=0.15s err_tail=qvm-backup-restore: error: Corrupted backup header (hmac verification failed). Is the password correct?
[EXP-U8-04 MAIN_9bd168a0] T1_trunc_dom0: rc=0 err_tail=qubesadmin.backup: -> Please install updates for all the restored templates.
[EXP-U8-04 PR545_ONLY] T1_trunc_dom0: rc=0 err_tail=qubesadmin.backup: -> Please install updates for all the restored templates.
[EXP-U8-04 PR545_PLUS_F04] T1_trunc_dom0: rc=1 err_tail=qvm-backup-restore: error: Error extracting data, restored qubes may be incomplete: unable to extract the qubes backup. Check extracting process errors.
T2 FULL_2CHUNK RC: 0 / T2 RESTORED_OK: True
[PATCHED_F03] HONEST VERIFY_ONLY RC=0 / [PR545_PLUS_F04] HONEST VERIFY_ONLY RC=0 / [PATCHED_F03] HONEST FULL RESTORE RC=0
```

### `EXP-U8-07` Live `sys-whonix` (`whonix-gateway-18`) Check
```text
sdwdate_pkg: 3:28.5-1
minimum_unixtime_show: 1797088313
persisted_floor_file: 1797088313
bind_dirs_conf: binds+=( '/var/lib/sdwdate' )
CONSENSUS_FAST_GRACE_ABSENT_IN_3:28.5-1
```
