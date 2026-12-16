# `qubes-manager` rich-text escaping in Backup/Restore & Template Manager dialogs and Qube Settings firewall editor fixes (non-QSB)

> **Non-QSB scope & verification summary:** All defects in `qubes-manager` (`v4.3.25-1` and upstream `main`) are `dom0` GUI spoofing or admin-initiated firewall-editor bugs below the QSB bar (`lane4`, `03-gemini`, `11-opus`). Verified offscreen against the source of `dom0`'s `v4.3.25-1` and `main` (`d7d1016`) by **`73/73` PyQt6 tests** (`15` Lane 4 + `52` hostile Gemini + `6` hostile Opus `Apply`+`OK` window tests), the full upstream CI suite (`main`: `406` pass / `6` pre-existing stub failures; `r43`: `389` pass / `6` pre-existing stub failures, identical before and after), and `pylint` with zero new messages ([Gemini review](../../verification/verified-patches/frontiers/03-gemini-hostile-review-qubes-manager.md), [Opus review & `Apply`+`OK` fix](../../verification/verified-patches/frontiers/11-opus-hostile-review-qmgr-and-advisories-32-36.md); `claude-fable-5-2` review unavailable).

In plain English: in Qubes Manager (`dom0`), error messages from a backup/restore qube or UpdateVM are rendered as formatted HTML (with clickable links) in dialog boxes, and saving *any* unrelated change in Qube Settings -> Firewall can **silently re-grant expired temporary full network access** (`action=accept expire=...`), save an unresolvable empty address that blocks all traffic, or silently widen `0.0.0.0/0`, `::/0`, host-scoped `icmp`, or temporary `drop` (`expire=`) rules into `accept`.

| | |
|---|---|
| **Classification** | **Outside QSB bar (`02-outside-threat-model-worth-fixing`, MEDIUM admin-triggered firewall-policy fail-open for Qube Settings firewall re-grant/widening — historical `LOW` filename retained so links do not break — plus LOW Qt rich-text UI spoofing)** |
| **Sources tested** | Offscreen PyQt6 tests on upstream `qubes-manager` `v4.3.25-1` (matching `dom0`'s `qubes-manager-4.3.25-1.fc41.noarch`) and `origin/main` (`d7d1016`) against stock `qubesadmin` |
| **Verification** | `40/67` failing pre-fix -> **`73/73` passing post-fix** (`15` Lane 4 + `52` Gemini + `6` Opus real-`VMSettingsWindow` tests) on both `main` and `v4.3.25-1`; upstream CI suite unchanged (`406` / `389` pass); zero new `pylint` messages. **8 December 2026:** both `main` files were rebased onto `qubes-manager` `main` `55a87fe7ae` (one `restore.py` conflict resolved by keeping upstream's new error handling); there the upstream suite gives 422 passed and 1 skipped before and after, and 80 of 80 lab regression tests pass after (50 fail before); all four `main` and `release4.3` `qubes-manager` files were also re-authored to `faycalbaklouti <faycalbaklouti@users.noreply.github.com>` (code trees and patch-ids unchanged on `release4.3`) and passed dual `claude-fable-5-2` ([`fable-5-2-dec08-rebases-review.md`](../../verification/verified-patches/post-saturation/reviews/fable-5-2-dec08-rebases-review.md) R1–R2 / [`fable-5-2-p7-pass2-and-rebases-review.md`](../../verification/verified-patches/post-saturation/reviews/fable-5-2-p7-pass2-and-rebases-review.md) R7–R8) and `gemini-4-carbon` ([`gemini-4-carbon-post-saturation-cross-signoff-review.md`](../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-post-saturation-cross-signoff-review.md) R8–R9) verification (offscreen container tests). |
| **Hostile reviews** | [`03-gemini-hostile-review-qubes-manager.md`](../../verification/verified-patches/frontiers/03-gemini-hostile-review-qubes-manager.md) & [`11-opus-hostile-review-qmgr-and-advisories-32-36.md`](../../verification/verified-patches/frontiers/11-opus-hostile-review-qmgr-and-advisories-32-36.md) (all round-1 and round-2 `Apply`+`OK` edge cases resolved). |
| **Verified patches** | [`qubes-manager-main.patch`](../../patches/verified/frontiers/qubes-manager-main.patch), [`qubes-manager-r43.patch`](../../patches/verified/frontiers/qubes-manager-r43.patch) |

> **Corrected 12 Dec: upstream status per patch.** Which fixes on this page went upstream, which are in end-to-end tests, and why the others were not sent: [unsent patches, 12 Dec](../../docs/not-sent-accounting-2026-12-12.md#3-f-per-patch-status-for-advisories-that-share-a-repository-with-a-submission).

## Summary of verified defects & fixes

1. **Unescaped Qt rich-text rendering of VM-supplied strings (`backup.py`, `restore.py`, `qvm_template_gui.py`, `utils.py`):**
   - Error/description text from a backup source/target VM (e.g. `sys-usb`) or UpdateVM was passed into `QMessageBox` (`openExternalLinks() == True`) and HTML log views without HTML escaping, rendering `<a href=...>`, formatting tags, and numeric bidi entities (`&#x202e;`). Fixed by HTML-escaping VM strings and wrapping in explicit rich-text tags so `&lt;` and entities display literally as plain characters.
   - dom0 also decodes images in that text with Qt SVG and Qt PDF. [Advisory 83](83-MEDIUM-qubes-manager-qube-text-images-decoded-in-dom0.md) describes that. Its fix was sent as [QubesOS/qubes-manager#488](https://github.com/QubesOS/qubes-manager/pull/488), which was closed without being merged, so no release has it.
2. **Qube Settings Firewall tab state & rule-widening bugs (`firewall.py`, `settings.py`):**
   - **Temporary full access re-granted on save (`F3` & `QM-1`):** Saving *any* unrelated firewall change restarted or re-granted temporary full network access (`action=accept expire=...`) even after an earlier grant had expired — including across **Apply** followed by **OK** (or **Apply** twice) while the dialog stayed open, and shortening the spinbox duration without editing another rule was ignored. Fixed so expired deadlines are never re-granted unless re-requested.
   - **Empty address blocking all traffic (`F5`):** Saving a rule with an empty address field wrote an empty `dsthost`, which `qubes-firewall` rejects with `EAI_NONAME` / `RuleParseError`, dropping all traffic for that qube. Fixed by rejecting empty address entries in the dialog.
   - **Read-only guard for `/0`, host-scoped `icmp`, and temporary `drop` rules:** Previously, editing a qube's rules in Qube Settings rewrote `0.0.0.0/0` or `::/0` into dual-stack `accept` (because `qubesadmin.firewall.DstHost` drops `/0`), rewrote temporary `action=drop expire=...` into temporary `action=accept`, and stripped `proto=icmp` from host-scoped ICMP rules. The Firewall tab now marks rulesets containing `/0`, host-scoped `icmp`, empty hosts, or temporary `drop` rules as read-only ("modified outside") rather than silently rewriting them.

## Am I affected? & Safe workarounds

```bash
# In dom0:
rpm -q qubes-manager
qvm-firewall <vm> list
```

- **Do not click links** inside backup, restore, or template-manager error dialogs.
- **Check `qvm-firewall <vm> list` after saving in Qube Settings:** confirm `expire=` appears **only** when you intentionally requested temporary full access.
- **Important `/0` caveat for both GUI and `qvm-firewall` CLI:** Because `qubesadmin.firewall.DstHost` itself drops `/0` prefixes, `qvm-firewall <vm> add accept dst4=0.0.0.0/0` also saves plain dual-stack `action=accept`! To allow all IPv4 without IPv6 (or vice versa), split `/0` into two `/1` rules (`0.0.0.0/1` + `128.0.0.0/1` for IPv4-only, or `::/1` + `8000::/1` for IPv6-only), and verify with `qvm-firewall <vm> list`.

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 / Class A2 (`0` indirect calls across 11 C boundary functions, `0` `eval` across 24 shell scripts, `0` dynamic-code sinks across 249 Python files / 91,373 LOC; `PC_CONTROLLED = 0` pre & post)
- **What the proof shows:** In plain English: across `qrexec` policy, U2F/CTAP, USB proxy, Split-GPG2/`gpg-sign`, `fwupd`/`jcat`, `qubes-pciback.sh`, `split-ssh`, PDF/image converters, `qubes-manager`, opt-in YubiKey PAM (`bin/yk-auth`), and Salt/Ansible/AEM, untrusted cross-qube inputs cannot hijack `RIP` or trigger hidden shell/delegate code execution. `elf_cfg_check.py --assert-zero-indirect-calls` verified **`0` dynamic indirect calls/jumps** across all 11 C boundary functions (`qubes-gpg-signer`, `libjcat`, `input-proxy`, `parse_socket_ident`, `qfile-dom0-unpacker`, `tpm_pcr_extend`); `py_ast_boundary_check.py` scanned **249 Python files (`91,373` LOC)** (`0` `eval`/`exec`/`pickle`, `0` `CFUNCTYPE` callbacks); all **24 shell scripts** have **`0` `eval` calls**; and obscure-mechanism suite [Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) (`M9`/`M10`) proved immunity to Shellshock/`LD_PRELOAD`, GraphicsMagick `msl:`/`ephemeral:`/`-write`, `-oProxyCommand=`, `--checkpoint-action=`, and Qt/GTK markup links (`22/22` `pytest` + `8/8` C `pc_guard` suites pass with `PC_CONTROLLED = 0`).
- **Proof artifacts & recorded trace:** [`lane-15-qrexec-u2f-gpg2-frontiers.md`](../../verification/pc-control-proofs/proofs/lane-15-qrexec-u2f-gpg2-frontiers.md) (JSON verdict: [`lane-15-qrexec-u2f-gpg2-frontiers.json`](../../verification/pc-control-proofs/verdicts/lane-15-qrexec-u2f-gpg2-frontiers.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-15-qrexec-u2f-gpg2-frontiers/tests/run_test.py
  ```

