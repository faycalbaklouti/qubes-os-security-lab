# Small robustness fixes in Qubes helper tools — text cleaning, disk-layout fixer, file unpacker, `qrexec` policy, U2F proxy, Split-GPG2, `rpm-oxide`, input proxy and USB proxy (no security impact demonstrated)

None of these bugs lets one qube attack another: the fixes stop a forwarded log line from losing its last character, stop the in-qube disk-layout fixer from aborting on impossibly small disks, keep `qrexec` "ask" prompts working when a policy line names a deleted disposable template, stop the U2F proxy from getting stuck or sending wrong error codes, and make a failed USB detach report failure instead of success.

| | |
|---|---|
| **Classification** | Outside the Qubes security-bulletin bar (`02-outside-threat-model-worth-fixing`), LOW. **No security impact demonstrated** for any item — the label the Fable review asked for. |
| **Repositories** | `qubes-linux-utils` (`main`, `release4.3`), `qubes-core-qrexec` (`main`, `release4.3`), `qubes-app-u2f`, `qubes-app-linux-split-gpg2`, `qubes-rpm-oxide`, `qubes-app-linux-input-proxy`, `qubes-app-linux-usb-proxy` (all `main` unless stated). |
| **How it was proven** | Per item below: unit tests on real library code under ASan/UBSan, a real binary with a small block-device shim, a real Split-GPG2 server against a real `gpg-agent`, Python entry points with a faked peer, and one live check of the input proxy in a throw-away QEMU guest running the signed Qubes 6.18.65 kernel (not dom0, no Xen). |
| **Fuzzing** | The lane reported 22,559,106 libFuzzer executions with 0 memory-safety findings in patched code, but kept **no logs or corpora**, and its own table rows add up to 24,213,133; treat those numbers as unverified statements. The Fable review re-ran shorter campaigns with logs (about 19.3 million executions); the only report was the small `unpack.c` leak described below, which LeakSanitizer finds within seconds. |
| **Reviews** | `anthropic/claude-fable-5-2` and `google/gemini-4-carbon`, **both completed**. Gemini found counterexamples that broke or showed gaps in 8 of the 12 first patch files (5 logical patch sets) and supplied replacements; Fable found the U2F timeout regression and corrected several over-statements. See the [ledger](../../verification/verified-patches/post-saturation/README.md). |
| **Fixes** | Staged under [`patches/verified/post-saturation/p5-ipc-userspace/`](../../patches/verified/post-saturation/p5-ipc-userspace/) (being assembled when this page was drafted). **The U2F `_mux()` timeout change is deliberately left out** (see below). |

## The fixes, one by one

### `qubes-linux-utils`

- **Text cleaning (`qrexec-lib/unicode.c`).** When cleaning a string for display, a multi-byte UTF-8 character that fitted *exactly* into the remaining room was dropped, so a forwarded log line could lose its last character. Fable checked the one-character change with 5,320,490 calls on exact-size heap buffers under ASan: 69,382 "exact fit dropped" cases before, 0 after, no out-of-bounds access in either, and a control that proves the test would catch a one-byte overflow. Gemini then showed that once exact fits are allowed, a caller that passes a buffer **without** a terminating NUL makes the loop read one byte too far; the fix checks the remaining room before reading the next byte and documents that the input must be NUL-terminated. The staging run reproduced the exact-fit case on unpatched `main` with libFuzzer and then ran 100,000 inputs on each branch with the fix without a finding.
- **Disk-layout fixer (`gptfixer`).** `gptfix` aborted (`Assertion 'sectors >= 6'`) on disks of 8–20 KiB, and Gemini found a second abort for a partition entry whose start is after its end. It runs only in a qube's own initramfs on its own root disk, whose size dom0 chooses, and such disks cannot boot anyway. Fable ran the real binary with its real `main()` (block-device questions answered by a small `LD_PRELOAD` shim): exit 134 before, a clean error exit after; converting a normal 20 GiB test image gave identical results before and after.
- **File unpacker (`qrexec-lib/unpack.c`).** Each time it created a top-level directory, the unpacker leaked a small string and tried to close `AT_FDCWD`. Fable saw the leak with LeakSanitizer on unpatched upstream, and the staging run reproduced it (a 2-byte direct leak from `unpack.c` within the first few fuzz inputs on unpatched `main`) and then ran 100,000 inputs on each of `main` and `release4.3` with the fix, leak checking on, without a finding. The fix comes from this project's earlier second-pass `qubes-linux-utils` patch, which has its own unit test ("new top-level directory: no leak, `AT_FDCWD` not closed") and is now being moved into the verified series.

### `qubes-core-qrexec`

- **Policy evaluation and deleted disposable templates.** If any policy rule names a disposable template that no longer exists (`@dispvm:<gone>`), "ask" evaluation for that service and caller failed with a `KeyError`, so the call was refused with a traceback in the log. It fails closed and only whoever writes dom0 policy can cause it. Fable reproduced it on unpatched upstream on both branches; after the fix, 84,000 random-policy evaluations gave the same answers with or without the stale rules (before: 4,389 `KeyError`s). Gemini found two more places that still crashed or resolved to the deleted template when a qube's `default_dispvm` pointed at a missing or non-disposable template; its replacement validates those too (152 of 152 policy tests pass). `qubesd` separately refuses to create disposables from non-disposable templates.
- **Agent reply parsing (`handle_service_refused()`).** The agent parsed an identifier from a dom0 reply with `sscanf("SOCKET%d")` without checking the result, which could close a wrong file descriptor. Only dom0 or the qube's own root-level agent can send that identifier, so no boundary is crossed. Gemini showed the first fix still accepted values such as `SOCKET4294967299` (which wraps to file descriptor 3); the replacement parses digits strictly.
- **Fuzz harnesses.** Two of the three upstream libFuzzer harnesses returned `void` and therefore never grew their corpus with clang 18; fixed. In the staging run on `main`, those two added 1 and 0 new inputs in about 19 and 14 million runs before the fix, and 57 and 766 after. Test tooling only.

### `qubes-app-u2f` (optional package)

- **In the client qube (`hidemu.py`).** A zero-length `PING` or a frame announcing more than 7,609 bytes left the emulated security key's channel stuck (`CHANNEL_BUSY`) until the proxy restarted; Gemini found that an out-of-sequence continuation frame did the same and proposed re-synchronising the channel there; Fable notes that a multi-frame message that is never finished can still wedge it. Only software inside the same qube can send these frames. The last frame's padding is now zeroed — this is tidiness, **not a leak**: the bytes were a copy of the previous frame of the same reply. Channel id 0 is no longer handed out.
- **In `sys-usb`.** Malformed CTAP2 requests got the two-byte U2F code `6a 80` as a reply on a CTAP2 stream; they now get a one-byte CTAP2 error. The reviews also asked that unsupported commands keep the CTAP 2.1 code "invalid command" (`0x01`) — the first patch had changed it to "invalid CBOR" (`0x12`) (Fable) — that error code `0x00` encode as one byte, and that CTAP1 replies keep their two-byte status words (Gemini).
- **Left out on purpose: the `_mux()` timeout change.** The first patch made `sys-usb` give up on a pending sign or register request after the first 5-second wait and send it again. A real security key does not answer until the user touches it, so in Fable's simulated-token test a touch that came after the first round was lost and the browser got `TIMEOUT`, while unpatched code delivered it. To keep touches that take longer than 5 seconds working, this hunk is not part of the staged fix. No hardware key was tested.

### Other repositories

- **Split-GPG2 (`GENKEY`).** A key-generation command repeating `--timestamp=` 60 times grew past the line limit after rewriting and triggered an internal assertion that dropped the connection. It needs the non-default `allow_keygen = yes`, and nothing reached `gpg-agent` even before the fix; now the client gets a clean `ERR … Command filtered`. Fable ran the real server against a real `gpg-agent` 2.4.5.
- **`rpm-oxide`.** A C prototype mismatch made gcc warn (`-Wenum-int-mismatch`) on Fedora 41 and 44, and a clean-up path that only exists on non-Linux systems could panic; Gemini found that this non-Linux block did not even compile and fixed it. The right test command is `cargo test --workspace --all-features` — the command the lane quoted does not build the `rpmcanon` binary. Build hygiene only; Qubes ships Linux builds.
- **Input proxy (receiver in dom0).** The receiver's filter let 48 unused event codes through (bits 16–63 of the relative-axis and LED bitmaps) from `sys-usb`. The Linux kernel ignores such codes. Fable checked this live in a throw-away QEMU guest running the signed Qubes 6.18.65 kernel with a real `/dev/uinput`: the events the kernel delivered were identical with and without the patch, and no out-of-range event was delivered. Publishable wording: *the filter accepted 48 unused event codes; the kernel ignores them; no security impact demonstrated.*
- **USB proxy (`dash` exit status).** In `qubes.USBDetach` and `usb-import`, the shell construct `if ! x=$(grep …); then status=$?` always sets `status` to 0 under POSIX `sh`, so detaching a missing port reported success (exit 0 instead of 1 or 2) and the "wait until attached" loop could succeed on an empty bus id. Fixed with `x=$(grep …) || { status=$?; …; }` and an empty-id check, verified under `dash` by Gemini. The same construct is also in upstream `release4.3` (and in this project's earlier `release4.3` patch) and needs the same change there.

## Not fixed in this round (recorded so nobody re-reports them as new)

Fable confirmed that two `qubesdb-daemon` issues from the earlier second pass still reproduce on the published verified stack on `main` and `release4.3`: an empty-path removal reads one byte before the path string (inside the same message structure; no observable effect), and an "OK" reply carrying data leaves that data to be parsed as the next message (the peer gains nothing it could not send directly). The earlier fix applies to `main`; `release4.3` needs a backport.

## Am I affected?

All items are code bugs in current upstream branches; there is nothing to configure. One optional read-only check, inside a qube that uses USB pass-through (paths as installed by the upstream package):

```bash
grep -n 'if ! port_status=' /etc/qubes-rpc/qubes.USBDetach /usr/lib/qubes/usb-import 2>/dev/null
```

Any output means the detach exit-status bug is present.

## Workaround and verification

No workaround is needed. After updating, the check above should print nothing. The reviewers' tests can be re-run in the lab (`verify-fable-p5/tests/`, `verify-carbon-p5/suite*`).

## Limits — what was not done

- No test on a live Qubes system, apart from the input-proxy check in a QEMU guest (not dom0, no Xen, simulated sender).
- No hardware FIDO key, no real browser for the CTAP error codes, no physical block device for `gptfix`, no non-Linux build of `rpm-oxide`.
- The lane kept no logs; its fuzzing totals cannot be checked.
- The staged U2F and `qrexec` patches were still being assembled when this page was drafted; check that they contain the reviewers' corrections listed above, that the `_mux()` hunk is absent, and that the two `mypy` errors and two `pylint` messages the Fable review found in the first U2F patch are gone.
- For Split-GPG, Split-GPG2 and the USB proxy, the lane's "rebased" patches and the self-contained series from the live-and-stack lane are alternatives: applying both fails. The staged series must pick one per repository.

Related earlier work: [Advisory 41](41-MEDIUM-OPTIN-yubikey-pam-firewall-ipv6-rdnss-qfile-unpacker-qrexec-and-u2f.md) (opt-in YubiKey PAM, `qfile-unpacker`, `qrexec` and `u2f` fixes).

Internal tracking IDs used in the review files: `P5-01` UTF-8 cleaning, `P5-02` `gptfix`, `P5-03`–`P5-05` `qrexec`, `P5-06`/`P5-07` U2F, `P5-08` Split-GPG2, `P5-09` `rpm-oxide`, `P5-10` input proxy; the USB-proxy `dash` fix and the unpacker leak come from the reviews and the earlier second pass.
