# Fixes and regression tests for qubes-notification-proxy and qubes-rpm-oxide

Date: 2026-12-03. Built and tested on the AWS lab host in containers, with `RUSTFLAGS="-D warnings"`, no network, and a scratch `CARGO_HOME`. Nothing was run in dom0 or in a live Qubes system, and `/srv/qubes-lab/repos/` was not changed.

Every fix below has tests that **fail on the code without the fix and pass with it**, on Fedora 41 (the dom0 base) and Fedora 44. The evidence is container testing of the real code (library calls and the real `notification-proxy-server` / `notification-proxy-client` programs against a mock notification daemon on a private D-Bus bus). It is **not** a live Qubes test, and none of it shows a security vulnerability in the sense of the Qubes security bar: these are robustness, correctness and hardening fixes.

## Hostile review and follow-up (2026-12-03)

`gemini-4-carbon` reviewed every commit (`/srv/qubes-lab/runs/frontiers-20261203/verify-gemini-rust/report.md`): all 7 qubes-rpm-oxide commits and QNP-04, QNP-05 and QNP-06 passed. It found two real problems in QNP-01 and QNP-02, which are now fixed inside those two commits (on `main` and `release4.3`), each with a new test:

1. **QNP-01 made a deadlock possible.** Once the server stops reading at 8 pending notifications, `notification-proxy-client` could stop reading replies too: one lock covered both writing to dom0 and the table of calls waiting for a reply, so a blocked write also blocked the reply handling. With enough replies and signals waiting, neither side could ever go on, even after the daemon answered everything. Fix: the table now has its own lock, and the client registers for a reply before writing. New test `tests/full_stack.rs` runs the real client and server connected to each other (two private buses, an application, a slow mock daemon, 12 notifications of 512 KiB, and a 256 KiB action signal):
   - reviewed QNP-01 commit: **no answer after 30 s** (`no answer: the client and the server are deadlocked`);
   - with the fix: all 12 answered in about 1.7 s;
   - unpatched upstream: passes too, which shows that the deadlock came from the 8-notification limit and is now gone.
2. **QNP-02 missed the case of a new notification.** If the daemon gave a *new* notification a host ID that was still mapped (for example after it restarted), `Maps::next_id()` still panicked (`notification daemon reused an ID without telling us`, `src/maps.rs:90`) and left a stale entry. Fix: new notifications use the same `bind()` as replacements. New tests: `maps::tests::host_id_reused_for_a_new_notification` and `host_id_reused_for_a_new_notification` in `tests/dbus_proxy.rs` (the mock daemon hands out ID 101 twice): panic before, pass after.

The reviewer's own test programs were not saved, so both scenarios were reproduced with the new tests above, on Fedora 41 and 44, for `main` and `release4.3`: `logs/qubes-notification-proxy/*/90-review-refinements-pre.log` and `92-r4.3-review-refinements-pre.log` (reviewed commits plus the new tests: all three new tests fail) and `91-full-stack-test-on-upstream.log`. The logs of the reviewed series are kept in `logs/reviewed-series/`, and the reviewed commits in branches `reviewed/*`. The reviewer's optional idea for an unknown `replaces_id` racing with a new notification (it now leaves the older notification unmapped instead of panicking) was not changed.

## Results, most important first

| # | ID | What was wrong, in one sentence | Before the fix (observed) | After the fix (observed) |
|---|----|------|------|------|
| 1 | QNP-01 | A qube could make the dom0 notification proxy hold an unlimited number of pending notifications (up to 16 MiB each) while the notification daemon is slow, and send thousands of buttons in one notification. | With a daemon that does not answer, all **64** notifications sent by the test were pending at once; 1000 action buttons were passed to the daemon; `sanitize_str()` reserved 8,389,108 bytes for 500 bytes of output. | At most **8** pending (the server stops reading from the qube, nothing is lost: all 64 are answered once the daemon catches up); the client keeps reading replies meanwhile, so the two programs cannot deadlock (see the review section); more than 16 actions are refused; at most 500,500 bytes reserved. |
| 2 | QNP-02 | When the daemon gave a notification an ID that was still mapped (a replacement that got a new ID, or a new notification after a daemon restart), the ID maps kept a stale entry and the proxy panicked. | `assert_eq!` panic in `Maps::remove_host_id` (`src/maps.rs:101`, `left: Some(102) right: Some(101)`) and `assert!` panic in `Maps::next_id` (`src/maps.rs:90`), both reached through the public `NotificationEmitter` API; `translate_host_id(0)` returned `Some(0)`. | No panic, maps stay consistent, the replacement can still be closed; host ID 0 is not forwarded. |
| 3 | QNP-04 | The qube's notification agent crashed whenever dom0 rejected a notification, and dom0 rejected every vendor category such as `x-gnome.music`. | Real `notification-proxy-client` died with `panicked at src/bin/notification-proxy-client.rs:334:63: not yet implemented`; the application got `org.freedesktop.DBus.Error.NoReply`; `x-gnome.music` was refused. | The application gets `org.freedesktop.DBus.Error.Failed`, the agent keeps running and serves the next notification; `x-gnome.music` is accepted. |
| 4 | QRO-01 | Every RPM signature check leaked the parsed signature and the hash context in C memory. | 2,322,560 bytes (Fedora 41) / 2,303,984 bytes (Fedora 44) more heap in use after 1000 checks; valgrind: memory "definitely lost". | Under 64 KiB after 1000 checks; valgrind: 0 bytes lost, 0 errors. |
| 5 | QRO-02 | Signatures with an expiration time were treated as expired (the relative time was read as a date), and version 3 signatures from the future were accepted. | A genuine GnuPG 2.4 signature valid for 1 day was rejected as `SignatureExpired` one hour after it was made (also through `rpm_crypto::Signature::parse`); "never expires" (0) was rejected; a v3 signature dated 2033 was accepted in 2023. | Accepted until 1 day after creation, rejected from then on; 0 means never; future v3 signature rejected with `SignatureNotValidYet`. |
| 6 | QNP-06 | A qube could put line breaks in the notification title right after its own name, so a new line could start with text such as `dom0: ...`. | Daemon received the summary `"testvm: \n\ndom0: Fake summary\nmore"` and the button label `"Open\nnow"`. | Daemon receives `"testvm:   dom0: Fake summary more"` and `"Open now"`; at most 1000 characters. |
| 7 | QRO-03 | openpgp-parser let through three kinds of signatures that RPM's internal OpenPGP parser rejects. | RSA sign-only (algorithm 3), a critical signer's user ID subpacket and a 65,629-byte signature were accepted, both by openpgp-parser and by RPM on Fedora 41/44 (no panic there). | All three rejected by openpgp-parser before RPM sees them. |
| 8 | QRO-04 | Package name, version, release, OS and architecture could be string arrays, giving names with NUL bytes inside. | `load_immutable()` returned the name `"pkg\0extra"`. | Rejected with `InvalidData`; one-element arrays still work. |
| 9 | QNP-05 | The category hint was sent to the daemon with the wrong D-Bus type, and "false" boolean hints were read as true in the qube. | Category had type `ay` (byte array); `suppress-sound`/`transient`/`resident` set to false arrived as `(true, true, true)`. | Category is a string (`s`); false stays false. |
| 10 | QRO-05 | `Reader::read_bytes()` always failed when asked to read any bytes. | `Err("trailing junk")` for a correct read. | `Ok(b"abc")`, and the reader moves on. Nothing in the repository calls it. |

Detailed per-test results with the failure messages: `logs/RESULTS.md`. Full logs: `logs/<repository>/<fc41|fc44>/*.log`. (`logs/dry-run-1/`, `logs/scratch-*.log` and `logs/baseline/` are earlier development runs, kept for reference; they were superseded by the logs above.)

## Corrections to the lane1 report (`lane1-rust-dom0/report.md`)

1. **QRO-03: no panic on Fedora 41.** The report says these signatures make `rpm-crypto` panic (`assert!(r == 0)`). On Fedora 41 (rpm 4.20.1, rpm-sequoia 1.7.0) and Fedora 44 (rpm 6.0.2, rpm-sequoia 1.10.3), `pgpPrtParams()` returned 0 (accepted) for all of them (`logs/experiments/pgpPrtParams-fc41.log`, `-fc44.log`), and the pre-fix test shows `Signature::parse` returning `Ok`, not panicking. The rejection by RPM only applies to RPM's internal parser (`rpmpgp_legacy`, used when RPM is built without Sequoia); this was checked in its source (`RPM_MAX_OPENPGP_BYTES 65535`, unknown critical subpackets rejected, signature algorithms RSA/DSA/ECDSA/EdDSA only), not executed. The `assert!` was left as it is.
2. **Critical expiration subpackets must stay allowed.** The report suggested also rejecting the critical bit on the signature expiration time and issuer fingerprint subpackets. GnuPG 2.4 marks the expiration time as critical (`critical hashed subpkt 3`, seen with `gpg --list-packets`), and both are understood by openpgp-parser and by `rpmpgp_legacy`, so this would reject valid signatures. Only the ignored signer's user ID is rejected when critical.
3. **QRO-01** is confirmed on both RPM versions; a separate C program run under valgrind shows that `rpmKeyringVerifySig()` only borrows its arguments (freeing them afterwards: 0 errors; not freeing them: definitely lost), see `logs/experiments/rpmKeyringVerifySig-ownership-valgrind-fc41.log`.
4. **QNP-02** was shown with a mock daemon that gives replacements a new ID, or gives a new notification an ID that is still mapped. It was not shown with xfce4-notifyd.
5. **QNP-03** (clearing the ID maps when the daemon is started on demand): the race was not reproduced and no test can show a difference, so the change is only offered as a separate, clearly labelled optional patch (`patches/OPTIONAL-UNPROVEN-qubes-notification-proxy-QNP-03-owner-change.patch`). It builds and all tests pass with it (`logs/qubes-notification-proxy/*/70-optional-QNP-03.log`), nothing more.

Not changed (not requested, or out of scope): the `lead()` OS/arch fallback (0 vs 255) from QRO-04, QRO-06, QRO-07, the client-side `MAX_MESSAGE_SIZE` check from QNP-04, and guest-chosen IDs for unknown `replaces_id` (QNP-02 "trigger 2").

## Branches and patches

Scratch clones: `src/qubes-notification-proxy`, `src/qubes-rpm-oxide` (remote `upstream` = GitHub). Upstream heads checked with `git ls-remote` at 2026-12-03T18:32Z: notification-proxy `main` b8c3dd9, `release4.3` 3000dbc (= `v1.1.2-r4.3`); rpm-oxide `main` = `release4.3` = `release4.2` = 7d453a2 (`v0.2.9`).

| Repository | Branch | Base | Commits | Patch |
|---|---|---|---|---|
| qubes-notification-proxy | `fix/security-hardening` | `main` b8c3dd9 | 5c2b3c9 QNP-02, 636b7c1 QNP-01, 8092562 QNP-06, b36bdca QNP-04, 64cf418 QNP-05 | `patches/qubes-notification-proxy-main.patch` (+ one file per commit in `patches/qubes-notification-proxy-main/`) |
| qubes-notification-proxy | `fix/security-hardening-r4.3` | `release4.3` 3000dbc (1.1.2, the version in R4.3 dom0) | 1fb63ba build fix, then 89c89e5, 64f19b4, 74980e0, 63d5423, 9800066 (same five fixes) | `patches/qubes-notification-proxy-release4.3.patch` |
| qubes-rpm-oxide | `fix/security-hardening` | `main` 7d453a2 (also `release4.3`) | 5775d2e and 90187a0 build fixes, then fe26b7d QRO-01, 943172c QRO-02, 12ebc13 QRO-03, f01f462 QRO-04, fcbe04d QRO-05 | `patches/qubes-rpm-oxide-main.patch` |

All commits carry `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>` and were made with `GIT_MASTER=1`. `export-patches.sh` applied each patch file with `git am` to a fresh clone from GitHub and got exactly the tree of the branch; a secret scan of `patches/` found nothing. Checksums: `patches.sha256`. The patches were **not** copied to `/srv/qubes-lab/patches/`.

Build fixes (no functional change), needed because upstream does not build with `-D warnings`:

- rpm-oxide: `mem::forget()` of a reference (`forgetting_references`, Rust 1.91) and `max_value()`/`min_value()` (deprecated in Rust 1.100, and openpgp-parser has `forbid(deprecated)`).
- notification-proxy 1.1.2: unused `Hints` struct (`dead_code`).

Warnings that remain and are not ours (nothing was silenced, no `#[allow]` or `-A` was added): the C compiler warning about `rpmTagTypeGetClass` in `rpm-crypto/ffi.c` (`-Wenum-int-mismatch`, with rpm 4.19+ headers), and Cargo 1.100's `unused dependency nix` note for notification-proxy `main`. All new code is rustfmt-clean.

## How the tests prove the fixes

For each fix, the same test code ran on two trees that differ only by the fix:

- `NN-<ID>-pre`: the earlier fixes plus the new tests, without this fix: **fails**;
- `NN-<ID>-post`: the fix commit: **passes**.

Also: `01-all-new-tests-on-upstream` runs every new test on unpatched upstream (plus the build fixes for rpm-oxide): every new test fails, for the reason it was written for, except `tests/full_stack.rs`, which guards against the deadlock that the first version of QNP-01 added and which upstream does not have; `99-all-fixes` passes everything; rpm-oxide also ran in debug mode (overflow checks) on Fedora 41; release4.3: `61-r4.3-all-new-tests-on-upstream` fails, each fix commit and `69-r4.3-all-fixes` pass. `90`/`92` run the reviewed commits with the tests added after the review (they fail), and `91` runs the full-stack test on upstream (it passes).

| Log label | notification-proxy (fc41 / fc44) | rpm-oxide (fc41 / fc44) |
|---|---|---|
| upstream as is, `-D warnings` | passes / passes (`00`) | does not build / does not build (`00`) |
| build fixes only | – | passes / passes (`02`) |
| all new tests, no fixes | 14 of 15 new tests fail, the full-stack test passes / same (`01`) | 11 of 11 new tests fail / same (`01`) |
| each fix: pre / post | fail / pass for all five, both (`10`–`51`) | fail / pass for all five, both (`10`–`51`) |
| all fixes | pass / pass (`99`) | pass / pass (`99`, and `99-all-fixes-debug`) |
| release4.3 | upstream does not build, build fix passes, new tests fail, every fix commit passes (`60`–`69`) | – |
| reviewed commits + tests added after the review | the 2 QNP-02 tests panic, the full-stack test deadlocks / same, on `main` (`90`) and `release4.3` (`92`) | – |

Tests added:

- notification-proxy: `src/maps.rs` unit tests (3), `tests::test_sanitize_str_does_not_overallocate`, `tests/dbus_proxy.rs` (10 tests) and `tests/full_stack.rs` (1 test). The D-Bus tests start private `dbus-daemon`s, a mock `org.freedesktop.Notifications` daemon, and the real server/client programs. They need `dbus-daemon`, so they are `#[ignore]` by default upstream; run them with `cargo test -- --ignored` (all runs here used `--include-ignored`).
- rpm-oxide: `openpgp-parser` unit tests (7), `rpm-crypto/tests/validate_sig_leak.rs`, `expiring_signature.rs`, `parser_differentials.rs`, `rpm-writer/tests/scalar_string_tags.rs`, and the GnuPG 2.4 test signature `data/eddsa-expiring.asc` (made with a throwaway key and a frozen clock: `experiments/rpm-ffi/gpgvectors.sh`).

## Extra checks

- **No regression on real packages:** `rpmcanon` built with and without the rpm-oxide fixes canonicalized 51 real signed packages (30 Fedora 41, 21 Qubes R4.3 dom0, keys imported into a scratch RPM database) with identical exit codes (all 0) and byte-identical output, on Fedora 41 and 44 (`logs/qubes-rpm-oxide/*/80-rpmcanon-real-rpms.log`).
- **valgrind** on the QRO-01 test (`logs/qubes-rpm-oxide/*/81-QRO-01-valgrind.log`): before the fix 917,216 bytes definitely and 1,449,084 bytes indirectly lost (Fedora 44); after, 0 and 0 with 0 errors, on both. (On Fedora 41, valgrind 3.25 does not report allocations through `mallinfo2()`, so the test's own self-check stops it early there; the valgrind leak report is the evidence.)
- QNP-01 still means that a qube which deliberately stops reading the server's replies only stalls its own notifications: the server then holds at most 8 of them, and other qubes are not affected. The unmodified client no longer gets into this state (see the review section).

## Environment

- Images: `localhost/build-rust-tcb-fc41` (83686b8ea6d9) = `frontiers-fc41-rust` (556d644a700b) + dbus-daemon 1.14.10, valgrind 3.25.1; `localhost/build-rust-tcb-fc44` (ce93825a7ab6) = `frontiers-fc44-rust` (540fff6f7a5b) + rpm-devel 6.0.2, dbus-daemon 1.16.4, valgrind 3.27.1 (`images/Containerfile.*`). rustfmt check only: `localhost/build-rust-tcb-fmt`.
- Fedora 41: rustc/cargo 1.91.1, rpm 4.20.1, rpm-sequoia 1.7.0, glibc 2.40. Fedora 44: rustc/cargo 1.100.0, rpm 6.0.2, rpm-sequoia 1.10.3, glibc 2.43.
- Crates: the `archlinux/Cargo.lock` of each tree, fetched once into `cargo-home/`; tests run with `--locked --offline`, network disabled, 8 GiB / 6 CPU per container.

## Reproduce

```
cd /srv/qubes-lab/runs/frontiers-20261203/build-rust-tcb
./verify.sh qubes-notification-proxy fc41 check fix/security-hardening --locked --offline --no-fail-fast -- --include-ignored
./verify.sh qubes-rpm-oxide fc41 check fix/security-hardening --all-features --release --locked --offline --no-fail-fast
./verify-qnp.sh; ./verify-qro.sh   # everything (notification-proxy after the review, and rpm-oxide)
./rpmcanon-regression.sh fc41; ./valgrind-qro01.sh fc41; ./export-patches.sh
```

## Still to do

- The Gemini review is done (above); the two follow-up changes have not been reviewed again. No Fable review has been done.
- No live Qubes / dom0 test; nothing here was checked against xfce4-notifyd.
- `target/` (about 4.7 GB of build output) can be deleted when no longer needed.
