# EXP-U44-ver: Independent Adversarial Verification of EXP-U44 (CTAP/U2F Proxy)

Independent verifier model: `ai-gateway/gemini/gemini-4-neon` (thinking `xhigh`; zero refusals, 100% of analysis and live runs performed by this model; audit lane `EXP-U44` ran on `anthropic/claude-opus-5-5`).

## Verdicts Table

| Finding | Verdict | Evidence Tier | Proposed `kind:priority` | Where It Should Go | Proof Folder |
|---|---|---|---|---|---|
| `EXP-U44-01` (`finding-01`): Unfiltered `ctap.ClientPin` subcommands + unbounded `stdin` read + 0-byte crash (`QubesOS/qubes-app-u2f` `c3e581b`, `qubes-ctap-2.0.8-1.fc44`) | **downgraded** (technically confirmed live; downgraded from Medium to non-security `bug:low` per maintainer ruling on `#11131` and DoS rule; `changePIN` precondition narrowed; ClientPIN part duplicates open PR `#44`) | Live bare-metal Qubes OS 4.3.2 (`KSM=0`, `Xen 4.19.6`, stock RPM `rpm -V` clean) + source (`logs/03_finding01_live.log`, `logs/06_patch_apply_check.log`) | `bug:low` | **tracker only** (ClientPIN: duplicate of https://github.com/QubesOS/qubes-app-u2f/pull/44 & `#11131`; stdin OOM / 0-byte: non-security DoS, paused 14 Dec) | `proof-for-publish/QubesOS__qubes-app-u2f__exp-u44-ver/` |
| `EXP-U44-02` (`finding-02`): Four client/parser bugs (`_modify_info` `_raw_ok` & `KeyError: 6`, `hidemu` uncaught `CtapError`, `ctap1.Register` `p1=0x00`, malformed `allow_list`) (`QubesOS/qubes-app-u2f` `c3e581b`) | **confirmed** (all 4 reproduced live; novelty corrected: 3 of 4 already exist in tracker patches `H07`/`S6`, only `Register p1=0x00` is new) | Live bare-metal Qubes OS 4.3.2 (`KSM=0`, stock RPM) + source (`logs/02_clean_and_scoping.log`, `logs/04_finding02_live.log`) | `bug:low` | **tracker only** (non-security functional/reliability bugs; paused 14 Dec) | `proof-for-publish/QubesOS__qubes-app-u2f__exp-u44-ver/` |
| `EXP-U44-03` (`finding-03`): `qubes-desktop-linux-manager` `origin/main` `364dc8a` (`a8d226d`, PR `#317`) blanket `ctap.ClientPin *` + `deny_all_policy` `+u2f.Register` typo + `ConflictFileHandler` omission (+ new `KeyError('@anyvm')` loader bug) | **confirmed** (all 3 claims confirmed; additional `KeyError('@anyvm')` bug found in `load_rules_for_usb_qube()` lines 636-642) | Live policy engine (`qubes-core-qrexec-dom0-4.3.15` on bare metal) + shipped `4.3.26` vs `origin/main` `364dc8a` source (`logs/01_env_and_f03.log`) | `bug:low` | **tracker only** (policy hardening/hygiene on unreleased `main`, tied to non-security `#11131`; paused 14 Dec) | `proof-for-publish/QubesOS__qubes-app-u2f__exp-u44-ver/` |
| `EXP-U44-04` (`finding-04`): Two simultaneous FIDO tokens hang `mux()` until Token 2 finishes and mint an unregistered orphan credential (`QubesOS/qubes-app-u2f` `c3e581b`) | **confirmed** (reproduced live; caveat noted on `swtoken.py` sleep blocking and `DEVICE_TIMEOUT` loop behavior from Advisory 50) | Live bare-metal Qubes OS 4.3.2 (`KSM=0`, stock RPM) + source (`logs/05_finding04_live.log`) | `bug:low` | **tracker only** (non-security multi-token reliability bug; paused 14 Dec) | `proof-for-publish/QubesOS__qubes-app-u2f__exp-u44-ver/` |

## Judge-Queue Decision

Zero `JUDGE-QUEUE` manifests were created. No finding qualifies as a new, verified Qubes OS security issue (`[sec:*]`):
1. `EXP-U44-01` ClientPIN subcommand filtering is a **duplicate of** open, `@piotrbartman`-approved upstream PR https://github.com/QubesOS/qubes-app-u2f/pull/44 (for https://github.com/QubesOS/qubes-issues/issues/11131), where `@andrewdavidwong` removed the `security` label ("applies only to the security of Qubes OS, whereas this is only about the security of external hardware keys") and `@marmarek` set `P: minor`.
2. `EXP-U44-01` unbounded `stdin` read (`sys.stdin.buffer.read()`) is a DoS-only bug in `sys-usb` from an already-permitted qube without cross-qube confidentiality or integrity impact (`EXP-RULES.md`: treat DoS-only as non-security).
3. `EXP-U44-02`, `EXP-U44-03`, and `EXP-U44-04` are functional, reliability, or policy-hygiene bugs (`bug:low`). Under the 14 Dec user decision, non-security submissions are paused and recorded in the tracker only.

## Independent Verification Details

Environment: bare-metal Qubes OS 4.3.2 (`perf3bm`, boot ID `3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d`, `Xen 4.19.6`, `KSM=0`, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, `qubes-desktop-linux-manager-4.3.26-1.fc41`), four fresh throwaway `fedora-44-xfce` AppVMs (`e2e-u44ver-usb`, `e2e-u44ver-a`, `e2e-u44ver-b`, `e2e-u44ver-deny`, kernel `6.18.66-2.qubes.fc41.x86_64`), and freshly downloaded official signed RPMs (`qubes-ctap-2.0.8-1.fc44.noarch` SHA-256 `ced3827d...`, `python3-fido2-2.2.1-1.fc44.noarch`, `fido2-tools-1.16.0-5.fc44.x86_64`, `rpm -V qubes-ctap` clean). All four VMs, temporary policy files, and scratch files were destroyed afterwards (`logs/07_cleanup_perf3bm.log`). Upstream `origin/main` was checked directly via `git show origin/main:...` and the public GitHub API (`qubes-app-u2f` `c3e581b080c4`, `qubes-desktop-linux-manager` `364dc8a94d3d`, `qubes-python-fido2` `66d505ea7288`). Note: `/srv/qubes-lab/repos/qubes-app-u2f` on `aws` currently has branch `fix/security-hardening` (`663a81a`, carrying the prior `H07` patch) checked out rather than `origin/main`.

### 1. `EXP-U44-01` (`finding-01`)

Reproduced on untouched stock `qubes-ctap-2.0.8-1.fc44` (`logs/03_finding01_live.log`):
- `setPIN` (`0x03`) from permitted qube `e2e-u44ver-a` succeeded silently without user touch (`F01_SET_PIN rc=0 st=0x0`, `clientPin: False -> True`), blocking `e2e-u44ver-b` with `0x36` (`PIN_REQUIRED`).
- `changePIN` (`0x04`) precondition qualification: calling `changePIN` with an unknown current PIN (`'000000'`) failed with `0x31` (`PIN_INVALID`). Calling `changePIN` succeeded silently (`st=0x0`) only when the compromised qube already knew the current PIN (`'112233'`, e.g., after setting it on an un-PINned key or observing the user enter the PIN in that qube). EXP-U44's summary omitted this precondition because it tested `changePIN` only after the attacker had set the PIN.
- 8 wrong PINs across 2 simulated replugs (`0x05`) dropped `pin_retries` `8 -> 5 (0x34) -> 2 (0x34) -> 0 (0x32 PIN_BLOCKED)`; victim `e2e-u44ver-b` with the correct PIN `445566` then received `st=0x32`.
- `sub_cmd=True` returned retries (`rc=0 out=00a2030004f4`); `sub_cmd=0x08` reached the token (`out=01`).
- 0-byte stdin crashed all 4 services (`rc=1`, empty stdout, `IndexError` at `protocol.py:168`).
- Streaming `64 MiB` on `ctap.GetInfo` stdin on KSM-free bare metal (`KSM=0`) spiked `qctap-get-info` to `MAX_VMHWM_KB=363108` (`354.6 MiB`, `MAX_VMRSS_KB=320356`, `rc=0 out=6a80`), matching EXP-U44's `363,116 kB` measurement.

Duplicate and patch-hygiene findings:
- ClientPIN subcommand filtering duplicates open approved PR `QubesOS/qubes-app-u2f#44` (which already handles `set-pin`, `change-pin`, `bool`, and unknown subcommands) and tracker `advisories/02-outside-threat-model-worth-fixing/25-LOW-qvm-template-u2f-and-defense-in-depth.md` (`H07-CAND-01`).
- 0-byte stdin duplicates tracker `H07-CAND-03` and `13-LOW-u2f-proxy-and-usb-proxy.md` (`audit/phase2/usb-u2f.md` F4).
- Unbounded stdin read duplicates `audit/tcb/historical-qsb-gap-components.md` Finding 04 (upgraded by EXP-U44 from source-only to live bare-metal `KSM=0` proof).
- EXP-U44's `finding-01` patch applies cleanly to `origin/main` `c3e581b` (`logs/06_patch_apply_check.log`), but (a) carries the disallowed `Co-authored-by: sisyphus-dev-ai` trailer, (b) conflicts on `protocol.py:165` if stacked with `finding-02`'s patch, (c) returns 2-byte APDU `6a80` on oversized CTAP2 stdin, and (d) EXP-U44's pre-fix `pytest_before_after.log` failed on `ImportError: cannot import name 'read_qrexec_request'` during collection rather than a behavioral failure (the live bare-metal Arm 1/2/3 traces provide the actual pre/post proof).

### 2. `EXP-U44-02` (`finding-02`)

All four sub-bugs reproduced live on untouched stock `qubes-ctap-2.0.8-1.fc44` (`logs/02_clean_and_scoping.log`, `logs/04_finding02_live.log`):
- `_modify_info()` with `ctap.ClientPin` denied kept `0x06=[2, 1]` on the wire (`F02_MODINFO rcmd=0x83 st=0x0 has_0x06=True val_0x06=[2, 1]`); with a token omitting `0x06`, the HID client hit `NO_REPLY_TIMEOUT` and `/var/log/qubes/qctap` logged `KeyError: 6` at `qctap_proxy.py:143`.
- Invalid CTAP2 command `0x07` over `/dev/hidraw0` hit `F02_HID_INVALID_0x07 rcmd=TIMEOUT` and logged uncaught `fido2.ctap.CtapError: CTAP error: 0x6A80 - UNKNOWN` at `hidemu.py:310`.
- Standard `python-fido2` `Ctap1.register()` (`p1=0x00`) failed with `ApduError(0x6a80)` (`ValueError: 0 is not a valid U2F_AUTH` at `ctap1.py:284`), while `p1=0x03` succeeded.
- Malformed `GetAssertion.allow_list` (`[{}]` and `[{"id": 123}]`) via `u2f.Authenticate+<valid_hash>` exited `rc=1` with `KeyError`/`TypeError` in `e2e-u44ver-usb`'s journal (`protocol.py:206, 439`) and zero token operations (`MALFORMED_ALLOW_TOKEN_OPS_BEFORE=1 AFTER=1`, fail-closed).

Duplicate correction and patch notes:
- EXP-U44 claimed none of tracker advisories 13/25/41/50 covered these four bugs. In fact, 3 of the 4 were already documented and patched in our tracker: `_modify_info()` (`_raw_ok` + `KeyError: 6`) is `H07-CAND-02` in advisory 25 (`patches/verified/core-python/h07-qubes-app-u2f-ctap-main.patch`), and both `hidemu.py` uncaught `CtapError` and malformed `GetAssertion.allow_list` are fixed in `patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-app-u2f-main.patch` (`S6`). Only `ctap1.Register.verify_p1()` rejecting `p1=0x00` is genuinely new. EXP-U44's real contribution for the other three is upgrading them from unit tests to bare-metal live proof.
- None of the four are covered by open upstream PRs `#40`–`#45`.
- EXP-U44's `finding-02` patch also carries `Co-authored-by: sisyphus-dev-ai`, omits the `if not isinstance(wrapped_resp.data, ctap2.Info): return` guard present in `H07` (so a `CtapError` reply to `GetInfo` while `ClientPin` is denied would still raise `TypeError`), and conflicts with `finding-01` on `protocol.py:165`.

### 3. `EXP-U44-03` (`finding-03`)

Verified against live shipped `qubes-desktop-linux-manager-4.3.26-1.fc41` on `perf3bm` (`rpm -V` clean), untouched `origin/main` `364dc8a` (`a8d226d`, merged 12 Dec 2026 in PR `#317`), and the live `qrexec.policy.parser.StringPolicy` engine (`qubes-core-qrexec-dom0-4.3.15`) (`logs/01_env_and_f03.log`):
- Shipped `4.3.26` does not emit `ctap.ClientPin` or `ctap.GetInfo`, and already has the `policy.RegisterArgument +u2f.Register @anyvm @anyvm deny` typo at line 269.
- `origin/main` `364dc8a` (`a8d226d`) emits `ctap.ClientPin * <vm> <sys-usb> allow` (`usb_devices.py:740-756`). Evaluated in live `StringPolicy`, this returns `AllowResolution` for `+set-pin` and `+change-pin` (invalidating `@marmarek`'s 20 Sep 2026 mitigation comment on `#11131` once `a8d226d` ships, and bypassing `qubes-app-u2f#44` unless explicit deny rules precede it).
- `ConflictFileHandler.service_names` (`usb_devices.py:361-365`) omits `ctap.GetInfo` and `ctap.ClientPin`.
- Additional verifier finding in `a8d226d` (`usb_devices.py:636-642`): `U2FPolicyHandler.load_rules_for_usb_qube()` looks up `self.qapp.domains[rule.source]` on `ctap.GetInfo` and `ctap.ClientPin` rules without skipping `@anyvm` or `Deny` rules. Reloading either its own `deny_all_policy` or PR `#44`'s recommended `+set-pin`/`+change-pin` `@anyvm` deny rules raises `KeyError('@anyvm')` and flags 2 spurious policy errors (`logs/01_env_and_f03.log`).

### 4. `EXP-U44-04` (`finding-04`)

Reproduced live on bare-metal `perf3bm` (`KSM=0`, `logs/05_finding04_live.log`):
- With Token 1 (`delay=0`) and Token 2 (`delay=6`) attached simultaneously in `e2e-u44ver-usb`, Token 1 completed `MakeCredential` in `0.002 s` (`dc419933d0743f1a0f189db5ff5b053f`), yet `qrexec-client-vm e2e-u44ver-usb u2f.Register` blocked `dt=6.23s` while Token 2 finished at `t+6.003 s` and created an orphan credential (`add0cda88f6bcd94a999ef877986af26`) that was never written to `60-registered-arguments.policy`.
- Source check (`qubesctap/sys_usb/mux.py:94-153` on `origin/main` `c3e581b`) confirms no `threading.Event` cancel signal is passed to `python-fido2` (`CTAPHID_CANCEL`), `asyncio.run()` waits in `shutdown_default_executor()`, and `fut.result()` only catches `asyncio.CancelledError` (not `OSError`/`ClientError`).
- Verifier caveats: (1) `swtoken.py`'s `time.sleep(delay)` blocks its single-threaded UHID loop and ignores `CTAPHID_CANCEL`, so missing cancellation is proven from source (`mux.py`), not from token wire logs; (2) `mux.py:110-115` not aborting on 5-second `DEVICE_TIMEOUT` must NOT be changed to abort at 5 s (tracker Advisory 50 showed that breaks real hardware touches taking >5 s); a fix should enforce `USER_TIMEOUT` (`30 s`) and send `CTAPHID_CANCEL` via `threading.Event`.

### 5. Clean Surfaces & Open-Issue Triage Spot-Check

All clean isolation claims in `EXP-U44/covered-clean.md` and triage decisions in `EXP-U44/triage.md` held under independent verification (`logs/02_clean_and_scoping.log` and live GitHub API):
- Unpermitted qube (`e2e-u44ver-deny`) was blocked on all four RPCs (`rc=126`, `Request refused`) and HID (`0x6985`), with zero token ops (`DENY_TOKEN_OPS_BEFORE=11 AFTER=11`).
- Cross-qube credential isolation and QSB-120 `allow_list` trimming held (`SCOPE_DIRECT_CRED_B rc=126`, `SCOPE_SMUGGLE_ONLY_B_VIA_A out=01`, `SCOPE_QSB120_BA_VIA_A` trimmed `allow_hashes` to `["9ec994c8a579218205e839fb37dd8350"]`, `SCOPE_U2F_KHB_VIA_KHA out=6985`).
- Cross-service command confusion and forbidden CTAP2 commands (`0x07`, `0x0a`, `0x0d`, discoverable `GetAssertion`, argless `u2f.Authenticate`) were all rejected before reaching the token.
- `QubesOS/qubes-python-fido2` (`66d505e`, `1.2.0-1`) is Debian packaging only with `gpgv` signature verification and no Qubes code patches.
- Open `C: CTAP/U2F proxy` issues (`#11302` -> PR `#45`, `#11208`/`#11162`/`#10981` -> PRs `#42`/`#43`, `#11131` -> PR `#44`, `#9001` non-security, `#8847` assigned) match live GitHub state; `faycalbaklouti` has zero prior PRs or issues on `qubes-app-u2f` or `usb_devices.py`.

## Artifacts in This Lane Directory

- `SUMMARY.md`, `verdicts.json`, `STATUS`
- `logs/01_env_and_f03.log`, `logs/02_clean_and_scoping.log`, `logs/03_finding01_live.log`, `logs/04_finding02_live.log`, `logs/05_finding04_live.log`, `logs/06_patch_apply_check.log`, `logs/07_cleanup_perf3bm.log`
- `proof-for-publish/QubesOS__qubes-app-u2f__exp-u44-ver/` (scrubbed README and traces ready for tracker publication)
