# Independent Verification Proof: `QubesOS/qubes-app-u2f` (`c3e581b`) and `QubesOS/qubes-desktop-linux-manager` (`364dc8a`)

Independent verification of audit lane `EXP-U44` performed by a separate model family (`ai-gateway/gemini/gemini-4-neon`, thinking `xhigh`) on bare-metal Qubes OS 4.3.2 (`Xen 4.19.6`, `KSM=0` in dom0).

## Environment and Versions

- **Host:** Bare-metal Qubes OS 4.3.2 (`Xen 4.19.6`, `KSM=0` in dom0).
- **dom0 packages:** `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64`, `qubes-desktop-linux-manager-4.3.26-1.fc41.noarch` (`rpm -V` clean).
- **VM packages (throwaway `fedora-44-xfce` AppVMs, kernel `6.18.66-2.qubes.fc41.x86_64`):** official signed `qubes-ctap-2.0.8-1.fc44.noarch` (`rpm -V` clean), `python3-fido2-2.2.1-1.fc44.noarch`, `fido2-tools-1.16.0-5.fc44.x86_64`.
- **Upstream commits verified:** `QubesOS/qubes-app-u2f` `origin/main` `c3e581b080c4`, `QubesOS/qubes-desktop-linux-manager` `origin/main` `364dc8a94d3d` (`a8d226d`), `QubesOS/qubes-python-fido2` `origin/main` `66d505ea7288`.
- **Role-name mapping in scrubbed traces:** throwaway qube names from the shared bare-metal host are mapped to `usb-qube`, `work-a`, `work-b`, and `unpermitted`.

## Independent Results Summary

| Finding | Verdict | Key Observed Output (Untouched Stock RPM / Live Policy Engine) |
|---|---|---|
| `EXP-U44-01` (`ctap.ClientPin` + unbounded `stdin`) | Downgraded (`bug:low`, duplicate of `qubes-app-u2f#44` / `#11131` + non-security DoS) | `F01_SET_PIN rc=0 st=0x0` (zero touch, `clientPin: False -> True`, victim gets `0x36`); `changePIN` fails `0x31` without current PIN and succeeds `0x00` with current PIN; 8 wrong PINs reach permanent `0x32`; 0-byte stdin exits `rc=1` on all 4 services; 64 MiB stdin to `ctap.GetInfo` reaches `MAX_VMHWM_KB=363108` (`354.6 MiB`, `KSM=0`). |
| `EXP-U44-02` (4 client/parser bugs) | Confirmed (`bug:low`; 3/4 already in tracker `H07`/`S6`, `p1=0x00` is new) | `_modify_info()` with `ClientPin` denied leaks `0x06=[2, 1]` and crashes `KeyError: 6` without `0x06`; invalid CTAP2 `0x07` hits `TIMEOUT` with uncaught `CtapError: 0x6A80`; `Ctap1.register()` (`p1=0x00`) returns `ApduError(0x6a80)`; malformed `allow_list` exits `rc=1` (`KeyError`/`TypeError`, `0` token ops). |
| `EXP-U44-03` (`qubes-desktop-linux-manager` `a8d226d`) | Confirmed (`bug:low`, plus new `KeyError('@anyvm')` loader bug) | Live `StringPolicy` evaluates `a8d226d`'s `ctap.ClientPin *` as `AllowResolution` for `+set-pin` and `+change-pin`; `ConflictFileHandler` omits `ctap.GetInfo`/`ctap.ClientPin`; `deny_all_policy` has `+u2f.Register` typo; `load_rules_for_usb_qube()` lines 636-642 triggers `KeyError` on `@anyvm` deny rules. |
| `EXP-U44-04` (two tokens in `mux.py`) | Confirmed (`bug:low`) | Token 1 finished `MakeCredential` in `0.002 s` (`dc419933...`), `u2f.Register` blocked `dt=6.23s`, and Token 2 created an unregistered orphan credential (`add0cda8...`) absent from `60-registered-arguments.policy`. |
| Clean surfaces (`covered-clean.md`) | Confirmed clean | `unpermitted` refused (`rc=126`, HID `0x6985`, `0` token ops); cross-qube scoping and QSB-120 `allow_list` trimming held; forbidden CTAP2 (`0x07`/`0x0a`/`0x0d`) and cross-service confusion rejected before reaching the token. |

## Untested Scope

- Physical USB FIDO2 hardware keys and browser X11 UI flows were not exercised; tests used a full-crypto software CTAP2.1/U2F authenticator over Linux `/dev/uhid` inside `usb-qube`.
- Patched RPM rebuilds were not re-executed because EXP-U44's patches are not being queued upstream (ClientPIN duplicates open approved PR `QubesOS/qubes-app-u2f#44`; remaining findings are non-security `tracker-only`); patch application hygiene was verified via `git apply --check` against `origin/main` `c3e581b`.

## Files

- `traces/01_env_and_f03.log`
- `traces/02_clean_and_scoping.log`
- `traces/03_finding01_live.log`
- `traces/04_finding02_live.log`
- `traces/05_finding04_live.log`
