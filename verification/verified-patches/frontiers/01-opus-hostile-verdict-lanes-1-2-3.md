# Skeptical verification of lanes 1–3 (opus-5-5 verifier, opposite family to gemini-4-carbon)

**Date:** 2026-12-03 · **Host:** `aws` · **Ledger file:** `/srv/qubes-lab/runs/frontiers-20261203/verify-opus-123/report.md`
**Scope:** 39 findings from `lane1-rust-dom0`, `lane2-fwupd-input`, `lane3-converters-split`.
**Rules followed:** I did not touch `/srv/qubes-lab/vm`, dom0, local `/tmp` work trees, or anything `virtgpu*`. All tests ran in throwaway `podman --rm` containers on AWS. Scratch files are in `verify-opus-123/work/`.

## Bottom line (plain English)

- **No finding meets the QSB bar.** Not one of the 39 items shows a demonstrated way for an untrusted qube to break isolation (code execution, data theft, or a policy bypass) in a common Qubes OS 4.3 installation.
- **5 findings are refuted** outright. 3 of them were key "HIGH" or panic claims that my live-data or library tests directly contradicted:
  - **FWUPD-02:** the claimed "100% Whonix/Debian refresh crash" does not happen. Debian 12 and 13 ship `jcat` 0.2.3, which writes the `.p7b` file only once. I ran the real unpatched script on today's LVFS data, and it exits 0.
  - **QRO-03:** the claimed panic does not happen with the dom0 `librpm`. Fedora 41 uses rpm 4.20.1 with rpm-sequoia 1.7.0, and it accepts all three crafted signature classes, so nothing panics. Lane 1 had disassembled Ubuntu's `librpmio.so.9`, which uses a different OpenPGP parser.
  - **SSH-01:** the "load any library from `/usr/lib*`" part is wrong for current OpenSSH. Both test libraries were refused without being loaded. The rest of SSH-01 holds (see the next list).
- **34 findings are real but non-QSB.** They are bugs, hardening gaps, or denial-of-service issues. Qubes' own policy says: "we do not classify mere denial-of-service (DoS) attacks as affecting the security of Qubes OS" (XSA tracker page). Several items were downgraded hard:
  - **FWUPD-01 (HIGH → non-QSB):** the Tor leak in `update-heads` is a real one-line bug. However, today's public LVFS metadata has no Heads firmware at all, so the leaking download never starts.
  - **INPUT-01 (MEDIUM-HIGH → low):** a USB device can already choose its own IDs and serial number, so the extra characters it can inject give it nothing new. In the non-default `sys-gui-gpu` setup, a space only changes a device-name label.
  - **SSH-01 (Medium-High → non-QSB):** split-ssh is an opt-in package, and its default policy is deny. If allowed, a client can add its own key to the shared agent or lock or empty the agent. It still cannot read or copy the vault's keys.
  - **QVC-01, PDF-01, PDF-02 ("in threat model" → non-QSB):** QVC is opt-in, and its failures only break device listing. A compromised disposable already has the PDF password and plaintext. Memory or `/tmp` exhaustion is a denial of service.
- **3 proposed fixes would cause regressions** if applied as written (details in Part 3):
  - The FWUPD-02 fix selects blob `Kind == 4`, which is SHA-1 in libjcat (PKCS#7 is `Kind == 3`). It would export no `.p7b` and break every refresh.
  - The FWUPD-05 change from `and` to `or` would reject valid UpdateVMs whose names do not start with `sys-`.
  - The IMG-03 fix would break upstream's own test `test_21`, which expects `IncompleteReadError`.

## Freshness and environment facts

- **Source freshness:** all 10 audited repositories have `HEAD == upstream default branch`, checked with `git ls-remote` on 2026-12-03. Commits:
  - `qubes-notification-proxy` `b8c3dd9`
  - `qubes-rpm-oxide` `7d453a2`
  - `qubes-fwupd` `78180e9`
  - `qubes-app-linux-input-proxy` `6a517c4`
  - `qubes-app-linux-split-ssh` `b7082e9`
  - `qubes-video-companion` `b9a06e9`
  - `qubes-app-linux-pdf-converter` `655ef2e`
  - `qubes-app-linux-img-converter` `a2a9324`
  - `qubes-linux-utils` `a760ba7`
  - `qubes-app-linux-snapd-helper` `9893284`
- **Live lab package freshness:** not re-verified by me. I made no dom0 contact, by rule. I only read the lab snapshots `dom0-srpms.txt` and `vm-pkgs*.txt` from 15:54–15:56 today. They show:
  - dom0 runs `qubes-notification-1.1.2` (not 1.2.0), `qubes-rpm-oxide-0.2.9`, `fwupd-qubes-2.0.16-3`, and `qubes-input-proxy-1.0.47`.
  - No `qubes-video-companion`, split-ssh, or snapd-helper packages appear in dom0, the fedora-44 template, or the Whonix template.
  - Whonix has `fwupd-qubes-vm 2.0.16-2+deb13u1`.
- **Evidence tiers in this ledger:**
  - **LAB-MODEL:** a container reproduction of the exact upstream code or library. It is not a live Qubes test.
  - **UNIT:** a source-bound unit test against an upstream copy.
  - **READ:** source reading only.
  - **LIVE-DATA:** real LVFS data downloaded today.
  - None of my observations is a live dom0 or Qubes test.

## Ranked verdict ledger (most important first)

| # | ID | Verdict | Evidence tier | One-line reason |
|---|---|---|---|---|
| 1 | FWUPD-01 | CONFIRMED_NON_QSB | READ + LIVE-DATA | The `whonix` flag really is dropped at `qubes_fwupdmgr.py:576`. But there are 0 Heads components in LVFS `firmware.xml.xz` (4526 components), stable (756), and testing (747) today, so `update-heads` stops before any download. The command is experimental, and there is no leak if the UpdateVM is already `sys-whonix`. |
| 2 | SSH-01 | CONFIRMED_NON_QSB | LAB-MODEL (OpenSSH 9.9p1) | Through a raw socat pipe, a client can add a key (shown in the listing) and LOCK the agent (vault list then shows 0 keys). The PKCS#11 `dlopen` claim is **refuted**: the helper refuses libraries that are not PKCS#11 modules, before any `dlopen`. The package is opt-in, the policy defaults to deny, and the vault keys stay unreadable. |
| 3 | INPUT-01 | CONFIRMED_NON_QSB (low) | READ (`exec.c` parser) | A physical USB device already picks its own IDs and serial, so `+` gives no new power. In the non-default dom0→`sys-gui-gpu` path, a space only changes the `QREXEC_REMOTE_DOMAIN` label in the device name. `EVENT_FILE` is named by the kernel (`/dev/input/eventN`), so there is no shell injection. |
| 4 | QNP-01 | CONFIRMED_NON_QSB | UNIT + READ | There is no backpressure (`spawn_local` per frame). A 500-byte output keeps an 8,389,108-byte capacity. This is a dom0/GUI DoS only. |
| 5 | QVC-01 | CONFIRMED_NON_QSB | READ | `ValueError`, recursion, a strict decode, and `on_device_attach_webcam` (which does not exist) are all real. The effects are Admin API listing errors and UI problems. The package is opt-in. |
| 6 | PDF-01 | CONFIRMED_NON_QSB | READ | The client accepts a `VIDEO` header for any job. A compromised disposable already has the password and plaintext and can return garbage anyway, so it gains nothing. |
| 7 | QRO-01 | CONFIRMED_NON_QSB | LAB-MODEL (rpm-sequoia) | 20,000 `validate_sig` calls leak 46,404,960 bytes (about 2,320 bytes per call). The control loop leaks 0. `rpmcanon` makes at most 2 calls per process. |
| 8 | QRO-02 | CONFIRMED_NON_QSB | LAB-MODEL | A signature created yesterday with 1-year validity, and one with expiration 0 ("never expires"), are both rejected as `SignatureExpired`. It fails closed; no bypass. |
| 9 | QNP-02 | CONFIRMED_NON_QSB | UNIT | It panics at `maps.rs:101`, but only inside the attacking qube's own server process. Trigger 3 (`translate_host_id(0)`) is **refuted**. |
| 10 | PDF-02 | CONFIRMED_NON_QSB | READ | `/tmp` and RAM exhaustion of the client qube: DoS. |
| 11 | FWUPD-03 | CONFIRMED_NON_QSB | READ | `umask(0o002)` plus `root:qubes 0775` is a dom0-local issue. The `qubes` group is the dom0 user, who has passwordless sudo. |
| 12 | QVC-04 | CONFIRMED_NON_QSB | READ | A `dev-other` port still streams `/dev/video0`, but `WebcamDetach` only accepts `dev-video0`. Causing this state mix-up first needs the user to approve an "ask" prompt. |
| 13 | SSH-02 | CONFIRMED_NON_QSB | LAB-MODEL | root's `install -d` follows a planted symlink: `/victim` changed from `root:root 755` to `user:user 700`. This only matters in non-default vm-sudo or privleap qubes. |
| 14 | QVC-02 | CONFIRMED_NON_QSB | READ | The receiver runs as root, but root is not a boundary in default qubes. `qvc.WebcamAttach` input comes from dom0 only. |
| 15 | QNP-06 | CONFIRMED_NON_QSB | UNIT | Newlines stay in the summary, but the qube icon and prefix are still shown, and the body is already free-form text. |
| 16 | FWUPD-04 | CONFIRMED_NON_QSB (narrowed) | READ | Only two parts are real: (a) `update-heads` has no metadata anti-rollback check, and (b) the `--url` check is a substring match on admin input. A symlink inside a CAB is impossible. Path traversal through `version` would need LVFS-signed metadata. The PKCS#7 framing difference needs a second valid LVFS signature. |
| 17 | FWUPD-05 | CONFIRMED_NON_QSB | READ | Real logic bugs. The proposed `or` fix causes a regression (see Part 3). |
| 18 | QNP-04 | CONFIRMED_NON_QSB | READ | `todo!()` at `client.rs:334` can be reached through server-side validation errors. It crashes the guest agent only. |
| 19 | QRO-04 | CONFIRMED_NON_QSB (narrowed) | READ | The lead `0` vs `255` round-trip mismatch is real. Accepting string-class tags mirrors `librpm`'s `hdrchkTagType`, and it only runs after signature verification (`verify/mod.rs:113` before `:135`). |
| 20 | QVC-03 | CONFIRMED_NON_QSB | READ | No lower bounds are checked. A compromised sender can only break its own stream. |
| 21 | INPUT-02 | CONFIRMED_NON_QSB | LAB-MODEL (ASan) | `--name` leads to an ASan SEGV inside `free()` at `input-proxy-receiver.c:618`. The packaged services never pass `-n`. |
| 22 | INPUT-03 | CONFIRMED_NON_QSB | READ | `optind` is never reset (fuzz coverage), `log_level` is wiped by `memset`, and `v` appears twice in the option string. |
| 23 | IMG-01 | CONFIRMED_NON_QSB | READ | Splitting on `:` is the documented `format:path` feature (`qimg-convert-client` epilog). It breaks literal colon paths. A newline can only reach the untrusted disposable. |
| 24 | PDF-03 | CONFIRMED_NON_QSB | READ | `qpdf` is missing from `Requires`/`Depends` (the fedora-44 template has `qpdf-12.3.2` anyway). The password in `argv` stays inside the same qube. |
| 25 | IMG-02 | CONFIRMED_NON_QSB | READ | Renames the file before converting, and failures are hidden by `zenity`. Data-loss risk only through `mv -f` over an existing `-untrusted` file. |
| 26 | SSH-03 | CONFIRMED_NON_QSB | LAB-MODEL + READ | Nits confirmed. The sub-claim "answering `n` aborts under `set -e`" is **refuted**: dash and bash both print `reached-end`, exit 0. |
| 27 | SNAP-01 | CONFIRMED_NON_QSB | READ | The parallel-instance name misparse is real (an experimental snapd feature). The ordering sub-claim is **refuted** (ordering is already implied through `sysinit`/`basic.target`), and the file names come from a root-owned directory. |
| 28 | PDF-04 | CONFIRMED_NON_QSB | READ | The `"Pages:"` substring crash is real (on the disposable side). The Latin-1 sub-claim is doubtful: `pdfinfo` re-encodes metadata to UTF-8. |
| 29 | QNP-05 | CONFIRMED_NON_QSB | UNIT | The category hint is sent with D-Bus type `"ay"` instead of `"s"`, and boolean hints are set by key presence regardless of value. |
| 30 | PDF-05 | CONFIRMED_NON_QSB | READ | GUI and packaging nits. Missing `--` is moot for absolute paths. |
| 31 | PDF-06 | CONFIRMED_NON_QSB | READ | Same-stem overwrite, `EXDEV`, global mutation: reliability only. |
| 32 | INPUT-04 | CONFIRMED_NON_QSB (low) | READ | Double close, and `event[0-9]` in sudoers. The extra `"service"` argument is harmless, because `is-active` succeeds if any listed unit is active. |
| 33 | QRO-05 | CONFIRMED_NON_QSB | UNIT | `read_bytes(3)` returns `Err("trailing-junk")` even when the callback consumed every byte. The function has no callers in-tree. |
| 34 | QRO-06 | CONFIRMED_NON_QSB | READ | The `/dev/null` branch is dead code. No Qubes caller writes to `/dev/null`. |
| 35 | FWUPD-02 | **REFUTED** | LIVE-DATA + LAB-MODEL | Debian 12 and 13 `jcat` 0.2.3 writes the `.p7b` once, and the real unpatched script exits 0. Only Fedora's libjcat 0.2.5 writes it twice, and the Fedora RPM already carries patch `0007`. |
| 36 | QRO-03 | **REFUTED** | LAB-MODEL (rpm-sequoia) | All crafted classes give `Ok` from both parsers, with no panic. Even a panic in one-shot `rpmcanon` just means the package is rejected. |
| 37 | QNP-03 | **REFUTED** | READ | The activation `NameOwnerChanged` signal is delivered before the method reply. Tasks are woken in FIFO order, and clearing on activation removes no live mapping. |
| 38 | QRO-07 | **REFUTED** | READ | `sigparse` has had no untrusted caller since `qubes-fwupd` patch `0011`. Reading a local file into memory is normal CLI behaviour. |
| 39 | IMG-03 | **REFUTED** | READ | The exception type is intentional and tested (upstream `test_21`). `load_from_file` is documented as trusted-only; its only caller loads an icon written by dom0. `hex_to_int` only sees dom0 label colours. |

**Totals:** CONFIRMED_QSB_CANDIDATE **0** · CONFIRMED_NON_QSB **34** · REFUTED **5**.

## Part 2: Evidence and reasoning per item

### Lane 1: `qubes-notification-proxy`

**Shared context**
- Default policy (`qubes-core-admin` `90-default.policy:68`): `qubes.Notifications * @anyvm @default allow target=dom0`.
- dom0 starts one `notification-proxy-server` process per calling qube.
- The installed version is 1.1.2. The code paths below are identical in 1.1.2 and HEAD: server loop, `Maps`, `sanitize_str`, category handling, and `todo!()`.
- Unit tests ran on an archive copy of HEAD plus an appended test module (`work/rust/qnp_tests.log`), built with `--no-default-features` because `libqubes-pure` is absent in the container.

**QNP-01: CONFIRMED_NON_QSB**
- `notification-proxy-server.rs:130-176` spawns one task per frame (up to 16 MiB each) and has no semaphore.
- `send_notification` never limits how many actions there are.
- UNIT test: an input of 500 newlines plus 8 MiB produced `output len 500 capacity 8389108`.
- Impact: dom0 memory pressure or a frozen `xfce4-notifyd`. That is a DoS, which is outside the QSB scope.
- Fix notes:
  - The semaphore and the action cap are safe.
  - Shrinking `MAX_MESSAGE_SIZE` needs client and server changed in lockstep. Otherwise an older client crashes the server path with `panic!("Message too large")`.

**QNP-02: CONFIRMED_NON_QSB**
- UNIT test: `next_id(h1, Some(7)); next_id(h2, Some(7)); remove_host_id(h1)` panicked at `src/maps.rs:101:13`.
- A malicious qube can trigger this on purpose, by sending two concurrent `Notify` calls with an unknown `replaces_id`.
- The damage stays inside that qube's own server process: its closed-signal task dies and its maps leak. Other qubes are not affected.
- Trigger 3 is refuted:
  - The zbus signal match is scoped to the bus owner of `org.freedesktop.Notifications`, which is dom0's own trusted daemon.
  - That daemon never assigns ID 0.

**QNP-03: REFUTED**
- When the daemon is activated, the bus sends `NameOwnerChanged("", ":1.Y")` before it delivers the queued `Notify` to the new owner. The reply is therefore read after the signal.
- `LocalSet` wakes tasks in FIFO order, so `clear()` runs before `next_id()`.
- At activation time there are no live mappings from the old daemon, because they were already cleared when it exited.
- The claim that "xfce4-notifyd exits after about 10 minutes idle" was not verified.
- The guard proposed in the fix is harmless but unnecessary.

**QNP-04: CONFIRMED_NON_QSB**
- `client.rs:334` contains `ReplyMessage::UnknownError { .. } => todo!()`.
- The server maps every non-`MethodError` failure to `UnknownError` (`server.rs:168-171`). Its category check allows only `[a-z.]` (`lib.rs:688-697`), so a category such as `x-gnome.music` gets that reply.
- The result is a crash of the guest's own notification agent, which restarts (`Restart=always`).

**QNP-05: CONFIRMED_NON_QSB**
- UNIT test: `Value::from(&[u8])` has signature `"ay"`.
- The client sets `suppress-sound`, `transient`, and `resident` to true whenever the key is present (`client.rs:147-149`), even if the value is false.
- These are protocol correctness bugs only.

**QNP-06: CONFIRMED_NON_QSB**
- UNIT test: the summary `"\nvault: …"` survives sanitizing.
- The `"{qube}: "` prefix and the qube icon are still shown. The body can already contain any text.
- This is UI hardening, not a demonstrated spoof.

### Lane 1: `qubes-rpm-oxide`

**Shared context**
- Fedora 41, the base of dom0, ships `librpmio.so.10`, which links `librpm_sequoia.so.1` (rpm-sequoia 1.7.0).
- Lane 1 based its `librpm` claims on disassembly of `librpmio.so.9`, Ubuntu's rpm 4.18 with the built-in parser. That is the wrong library.
- My harness (`work/rust/harness`, log `qro_harness.log`) links the real Fedora 41 rpm 4.20.1 and rpm-sequoia.

**QRO-01: CONFIRMED_NON_QSB**
- `transaction.rs:92` passes `sig.sig` and `sig.ctx` by value, so their `Drop` code never runs. `rpmKeyringVerifySig` only borrows them.
- Measurement: 20,000 calls leak 46,404,960 bytes on the heap. The control loop (parse, update, drop) leaks 0 bytes.
- `rpmcanon` runs once per package and validates at most 2 signatures, so the leak is about 5 KB per package.
- The fix (pass raw pointers, then drop normally) is correct.

**QRO-02: CONFIRMED_NON_QSB**
- `signature.rs:261-270` compares the relative expiration value with the current time.
- Test results:
  - Created yesterday, expiring in 1 year: `Err(SignatureExpired)`.
  - Expiration `0`: `Err(SignatureExpired)`.
  - No expiration subpacket: `Ok`.
- This always fails closed, because the hashed subpackets are signed and cannot be added by an attacker.
- Qubes and Fedora package signatures carry no expiration subpacket, which is why updates work today.

**QRO-03: REFUTED**
- With the dom0 `librpm`, every one of these returned `Ok` from both parsers, with no panic:
  - `pkalg=3`
  - a critical `SIGNER_UID` (`0x9C`), a critical fingerprint (`0xA1`), a critical expiration (`0x83`)
  - a 65,776-byte packet
- Even if a panic did happen, it would only abort the one-shot `rpmcanon`, which means the package is rejected.
- Remaining nit: `openpgp-parser` ignores the critical bit (`signature.rs:400`). This is RFC hygiene only.

**QRO-04: CONFIRMED_NON_QSB (narrowed)**
- Part 4b is real: `lead()` uses `unwrap_or(0)` while `RPMPackage::read` uses `unwrap_or(255)`, so unknown architectures fail the round trip.
- Part 4a mirrors librpm, which accepts any string-class type for string tags ("Some string tags harmlessly disagree on the exact type"). It also only runs on signed headers.
- Part 4a only matters to library users, such as the dev tool `rpmcheck`.
- Regression warning: narrowing 4a may reject packages that librpm accepts.

**QRO-05: CONFIRMED_NON_QSB**
- UNIT test: `Err("trailing-junk")` even though the callback consumed every byte.
- `read_bytes` has no callers.

**QRO-06: CONFIRMED_NON_QSB**
- `fname` comes from `Path::file_name()`, so it can never equal `b"/dev/null"` (`rpmcanon.rs:156`).
- No Qubes caller writes to `/dev/null`: `qubes-receive-updates:104` and `qvm_template.py:733` write real files.

**QRO-07: REFUTED**
- `sigparse` has no caller since `qubes-fwupd` patch `0011` replaced PGP verification.
- An unbounded read of a file that root names itself is not a defect.

### Lane 2: `fwupd-qubes` 2.0.16-3

**FWUPD-01: CONFIRMED_NON_QSB**
- The bug is real. Line 570 downloads metadata with `whonix=whonix`, but line 576 calls `_download_firmware_updates(url, sha)`, which defaults to `whonix=False` and then uses `qubes-prefs updatevm`.
- It cannot be reached today:
  - LIVE-DATA (2026-12-03): `firmware.xml.xz` (4,526 components), `firmware-09242-stable.xml.gz` (756) and `firmware-testing.xml.gz` (747) contain no component id containing `heads`.
  - So `_parse_heads_updates` returns NOTHING_TO_DO, and no firmware is downloaded.
- Further limits:
  - `update-heads` is labelled EXPERIMENTAL and only applies to Heads laptops.
  - If the user chose "updates over Tor" at install time, `updatevm` is already `sys-whonix`, so nothing leaks.
- The one-line fix (`whonix=whonix`) is correct and safe.

**FWUPD-02: REFUTED (headline)**
- The live LVFS `.jcat` contains four blobs, in this order:
  1. Kind 4 (SHA-1)
  2. Kind 1 (SHA-256)
  3. Kind 3 (PKCS#7, ML-DSA, "LVFS CA 2025PQ")
  4. Kind 3 (PKCS#7, RSA, "LVFS CA")
- I ran the real VM script `fwupd_download_updates.py --metadata`. Only `curl` was replaced by a stub serving the live `.jcat`. Log: `work/fwupd02/real_script_results.txt`.

  | Environment | Script version | Result |
  |---|---|---|
  | Fedora 41, libjcat 0.2.5 | upstream (unpatched) | `FileNotFoundError`, exit 1 |
  | Fedora 41, libjcat 0.2.5 | patched (`0007`, as in the RPM) | exit 0 |
  | Debian trixie, jcat 0.2.3 | upstream (what the deb ships) | exit 0 |
  | Debian bookworm, jcat 0.2.3~deb12u1 | upstream (what the deb ships) | exit 0 |

- The exported `.p7b` was always the RSA blob.
- Verified with dom0-equivalent OpenSSL 3.2.6:
  - RSA blob: "CMS Verification successful".
  - PQ blob: `X509_PUBKEY_get0: decode error`.
- Remaining note (hardening only):
  - Fedora's libjcat keeps the last blob it writes, and dom0 trusts only `LVFS-CA.pem`.
  - If LVFS ever reversed the blob order, refresh would stop working. It would fail safely (closed), not open.
- Regression warning: the proposed Python fix filters `Kind == 4`, which is SHA-1. It would write no `.p7b`, and every refresh would fail.

**FWUPD-03: CONFIRMED_NON_QSB**
- Confirmed in `qubes_fwupd_common.py:22-36`: directories are created with `umask(0o002)` and chowned to group `qubes` (0775).
- Only processes running as the dom0 user can write there, and that user already has passwordless sudo.
- The "corrupted cache from an interrupted run" sub-claim is weak. Files are moved into the cache only after the SHA check passes.

**FWUPD-04: CONFIRMED_NON_QSB (narrowed)**
- Refuted sub-claims:
  - **Symlinked `firmware.rom`:** the CAB format has no symlinks.
  - **`version` path traversal:** this needs LVFS-signed metadata.
  - **Firmware URLs:** these come from signed metadata and are SHA-checked.
  - **PKCS#7 junk framing:** forwarding junk gives no bypass without a second valid LVFS signature.
  - **Missing `--`:** the arguments involved (`file_id`, `remote_name`) are controlled by dom0.
  - **`--url` substring match:** this is admin input, and its result is still PKCS#7-checked.
- Remaining issue: `update-heads` never uses fwupd's metadata anti-rollback check. This is moot today, because there are no Heads releases on LVFS.

**FWUPD-05: CONFIRMED_NON_QSB**
- Each claimed bug is present in the code:
  - The `and` in the UpdateVM check (`update.py:54`).
  - `--color-output=31` without `--filter-escape-chars` (`qvm_run.py:345-346` raises a parser error when stdout is not a TTY).
  - `Checksum[-1]`.
  - `pversion.parse`, and the Python 3 `TypeError` in `LooseVersion`.
  - The inverted `not output !=` test at `:168`.
  - The PTY file-descriptor leak.
  - `main()` wiping metadata even on `--help`.
- Regression warning: changing `and` to `or` would reject valid UpdateVMs whose names do not start with `sys-`.

### Lane 2: `qubes-app-linux-input-proxy` 1.0.47

**INPUT-01: CONFIRMED_NON_QSB (low; security claims refuted)**
- In `sys-usb` → dom0, `qrexec-daemon` sanitizes the argument.
- Per-device policy arguments match exactly, and the port part is set by the kernel. So `+` in a serial cannot make one port's argument look like another's.
- A device plugged into the same port can simply copy the real device's serial. That is a property of USB, not of this code.
- In dom0 → `sys-gui-gpu` (not a default setup), `parse_qubes_rpc_command` (`libqrexec/exec.c`) splits on spaces. A space can therefore:
  - set `QREXEC_REMOTE_DOMAIN`, which is only used in the uinput device name, or
  - cause "Source domain is empty", so the device is not forwarded.
- `EVENT_FILE` is `/dev/input/%i`, named by the kernel.
- If a serial is not valid UTF-8 for systemd, `QREXEC_ARG` is dropped. The device then falls back to the generic policy rule, which is what any device with a new serial gets anyway.

**INPUT-02: CONFIRMED_NON_QSB**
- LAB-MODEL: ASan reports a SEGV inside `free()` called from `input_proxy_receiver_main` at `src/input-proxy-receiver.c:618` (log `work/input02/input02_asan.log`).
- This only happens with the non-default `--name` / `-n` flag.

**INPUT-03: CONFIRMED_NON_QSB**
- The fuzzer reuses `argv` and never resets `optind`.
- `memset` zeroes `log_level` at line 486, after `main` set it to 1 at line 578.
- In the option string `"mktn:v:p:qv"`, the first `v:` wins, so `-v` takes an argument; `-p` is not handled.

**INPUT-04: CONFIRMED_NON_QSB (low)**
- `fd` is closed twice (lines 250 and 616).
- The sudoers rule `event[0-9]` matches only single-digit event numbers.
- The missing `sys.exit` is real.
- The extra `"service"` argument to `systemctl is-active` has no effect.

### Lane 3

**SSH-01: CONFIRMED_NON_QSB (narrowed)**
- LAB-MODEL (Fedora 41, OpenSSH 9.9p1). The agent was started like `start-agent:28`; the client used a transparent socat relay. Log: `work/ssh01/agent_test_fc41.log`.
- A client could:
  - list keys;
  - add an attacker key (shown as `attacker-planted (ED25519)`);
  - lock the agent (`SUCCESS`; the vault-side list then shows `nkeys=0`).
- `ADD_SMARTCARD_KEY` was refused in both cases (`pkcs11_test_fc41.log`, strace):
  - `/usr/lib64/libz.so.1` was only opened read-only, then refused with "provider … is not a PKCS11 library". No `dlopen` happened.
  - `/home/user/libevil.so`, outside the allowlist, was refused.
- So the claim of re-exposing CVE-2023-38408 is refuted for current OpenSSH.
- What remains is outside the package's stated promise (keys cannot be read or copied):
  - planting keys into an agent shared by several qubes;
  - locking or wiping the agent (DoS).
- Other limits: the package is opt-in, and the policy defaults to `deny`.
- Fix notes:
  - `ssh-agent -P ""` stops smartcard use inside the vault.
  - An opcode filter would stop clients from adding keys on purpose. That is a design decision, not a bug fix.

**SSH-02: CONFIRMED_NON_QSB**
- LAB-MODEL (`work/ssh01/ssh02_ssh03_test.log`): with a symlink planted at `~/.ssh/identities.d/work`, root's `install -d` changed `/victim` from `root:root 755` to `user:user 700`.
- This only crosses a boundary in non-default vm-sudo or privleap qubes. In default qubes, the user already has passwordless root.

**SSH-03: CONFIRMED_NON_QSB**
- Confirmed: the `set -u` failure on `enroll` with too few arguments, unquoted `$opts` globbing, and no GUI environment for `ssh-add -c`.
- Refuted: "answering `n` aborts the script". POSIX ignores `set -e` for a failing command inside an AND-OR list that is not the last one, and the test prints `reached-end` with exit 0.

**QVC-01: CONFIRMED_NON_QSB**
- Confirmed by reading:
  - parent value without `:` → `ValueError` (`__init__.py:106-108`);
  - a self-referencing parent → recursion;
  - strict ASCII decode of formats (`:169`) → error on non-ASCII bytes;
  - `on_device_attach_webcam` does not exist (`:239`; only `on_device_pre_attach_webcam` at `:330`) → `AttributeError`.
- The impact is failing device-listing calls and confusing UI, not a qubesd crash or an isolation break.
- The package is opt-in and is not installed in the lab dom0.

**QVC-02: CONFIRMED_NON_QSB**
- The receiver unit has no `User=` setting.
- In a default qube, user versus root is not a security boundary.
- `qvc.WebcamAttach` is called only by dom0 (`run_service_for_stdio(..., user="root")`, with input built by dom0).
- Installing it in dom0 is useless but harmless.
- The relative `modprobe` path is a nit.

**QVC-03: CONFIRMED_NON_QSB**
- Zero sizes or frame rates and odd dimensions are accepted. A compromised sender can only break the stream it sends.

**QVC-04: CONFIRMED_NON_QSB**
- `webcam.py:39-42` prints a warning for an unsupported port but does not exit.
- `qvc.WebcamDetach` only handles `dev-video0`, so `qvm-device webcam detach` cannot stop the stream.
- `webcam_formats.py:124` raises `KeyError: 0` on cameras without MJPG.

**PDF-01: CONFIRMED_NON_QSB**
- The protocol mix-up is real, but the attacker gains nothing:
  - The disposable decrypts the PDF to render it, so it already has the password and the plaintext.
  - The default disposable template has network access.
  - The disposable can always return garbage pages, even with `--in-place`.
- Rejecting `VIDEO` replies to PDF jobs is still good protocol hygiene.

**PDF-02: CONFIRMED_NON_QSB**
- There is no total output limit, files are staged in a `/tmp` tmpfs, and 50 conversions can run at once. The result is DoS.

**PDF-03: CONFIRMED_NON_QSB**
- `qpdf` is not in `Requires` (`spec.in:49-64`) or Debian `Depends`.
- The `argv` and newline issues stay inside the user's own qube.

**PDF-04: CONFIRMED_NON_QSB**
- `server.py:145-147` matches the substring `"Pages:"` anywhere in a line and then calls `int()` on the wrong field.

**PDF-05: CONFIRMED_NON_QSB**
- The `%U` desktop entries and the missing check for OCR dependencies are real.
- The `mktemp -u` FIFO fails safely, and the qube has a single user.

**PDF-06: CONFIRMED_NON_QSB**
- Confirmed at lines 685-689, 805, and 970.

**IMG-01: CONFIRMED_NON_QSB**
- Colon file names break because of the documented gm-style `format:path` syntax.
- An injected newline only reaches the untrusted disposable.
- The GraphicsMagick pseudo-format and `--` issues need relative output names chosen by the user.

**IMG-02: CONFIRMED_NON_QSB**
- `mv -f` runs before the conversion.
- In `exec … | zenity`, the exit status is zenity's.
- The Nautilus extension also matches files that have no extension.

**IMG-03: REFUTED**
- See the ledger.

**SNAP-01: CONFIRMED_NON_QSB**
- `<name>_<instance>_<rev>.snap` is split at the first `_`, which breaks parallel instances (an experimental snapd feature).
- Refuted sub-claims:
  - **Unit file content:** the snap file names come from a root-owned directory.
  - **Ordering:** `qubes-bind-dirs.service` is `Before=systemd-tmpfiles-setup.service` (part of `sysinit`), and the snapd unit has default dependencies (`After=basic.target`), so the order is already guaranteed.

## Part 3: Fixes that would cause regressions if applied as proposed

1. **FWUPD-02, Python `.p7b` selection.** It uses `Kind == 4`, which is SHA-1. PKCS#7 in libjcat is `Kind == 3`. The fix would always fall through to "no `.p7b` written", and dom0 refresh would fail every time.
2. **FWUPD-05, `and` → `or`.** It would raise "Specifying updatevm failed" for any valid UpdateVM name that does not start with `sys-`.
3. **IMG-03, raising `ValueError` instead of `IncompleteReadError`.** It breaks upstream `qubesimgconverter/test.py::test_21_get_from_stream_malformed_async`.
4. **QRO-04, narrowing string-class matching.** It diverges from librpm's `hdrchkTagType` tolerance and could reject signed packages that librpm accepts.
5. **QNP-01, lowering `MAX_MESSAGE_SIZE`.** The client and server packages must be updated together.
6. **SSH-01, opcode filter or `-P ""`.** This removes smartcard support in the vault and blocks intentional `ssh-add` from client qubes. It needs a design decision, not a silent patch.

## Evidence index (all on `aws`, under `verify-opus-123/work/`)

- `fwupd02/`
  - `firmware.xml.gz.jcat`, `jcat.json`, `blob2.p7b`, `blob3.p7b`, `LVFS-CA.pem`, `firmware-09242-stable.xml.gz`, `m-firmware*.xml.*` (live LVFS data, 2026-12-03)
  - `jcat_export_test.sh`, `run_real_script.sh`, `real_script_results.txt`
- `rust/`
  - `harness/`, `gen_sigs.py`, `sigs/`, `sigs2/`
  - `qro_harness.log`, `qro02_harness.log`
  - `qnp/` (archive copy plus appended tests), `qnp_verify_tests.rs`, `qnp_tests.log`
- `ssh01/`: `agent_test.sh`, `agent_raw.py`, `agent_test_fc41.log`, `pkcs11_test.sh`, `pkcs11_test_fc41.log`, `ssh02_test.sh`, `ssh02_ssh03_test.log`
- `input02/`: `input02_test.c`, `input02_asan.log`
- `../notes-partial.md`: running notes.

All of the above are LAB-MODEL, UNIT, or LIVE-DATA observations. None is a live Qubes or dom0 reproduction, and none should be published as one.
