# Audit Summary — Chunk Q44-G-0064

- **Chunk:** `Q44-G-0064` (`r44`, class `G`, `qubes-linux-utils`)
- **Files audited (435 lines total, identical to `r43`):**
  - `qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:1-347` (19 functions)
  - `qubes-linux-utils/imgconverter/qubesimgconverter/imggen.py:1-88` (2 functions)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)

## Function Verdict Counts

| Metric | Count |
|---|---:|
| Total functions | 21 |
| `clean` | 18 |
| `lead` | 3 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads Grouped by Confidence

### High confidence (1)
- **LEAD Q44-G-0064-01** (`qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:273`, `Image.get_from_vm`, **NEW**): Via default-allowed `@anyvm -> dom0` `qubes.SyncAppMenus`, `Image.get_from_vm()` fails to terminate/wait on the `qrexec-client` subprocess when `get_from_stream()` raises on malformed headers, leaking live dom0 `qrexec-client` processes and Xen vchan grant pages/event channels that persist after `qvm-sync-appmenus` exits; it also leaves `p.stdin.write()` outside `try/finally`, leaves `p.stderr` (`PIPE`) unread/unclosed (deadlocking `p.wait()` on >64 KiB guest stderr via blocking `write_all(2, ...)` in `libqrexec/remote.c:116`), and sets no I/O timeout. Present identically in `r43`.

### Medium confidence (0)
- None.

### Low confidence (2)
- **LEAD Q44-G-0064-02** (`qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:304`, `Image.get_through_dvm`, duplicate of tracker `ADV:33` / `H06-NQ-03`, unfixed upstream in `r44`/`r43`): Unconditionally splits `filename` on the first `:` without checking `os.path.exists()` or validating `filetype`, causing CLI local file-path confusion on paths containing `:` and newline injection into the DispVM `qubes.GetImageRGBA` request header (no cross-qube leak under default fresh `@dispvm`).
- **LEAD Q44-G-0064-03** (`qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:61`, `Image.save`, partially noted in tracker `w2-5`, unfixed in `r44`/`r43`): Passes untrusted AppVM destination filenames directly to `gm convert`, allowing peer-qube-supplied suffixes/prefixes (e.g., `.launch`, `.show`, `.win`, `.ilbm`, `.pdf`) to trigger GraphicsMagick `delegates.mgk` output encoders in the victim AppVM (not in dom0 `receive.py`, which uses `.png`) and skipping `p.wait()` on `BrokenPipeError`. Static verification of `libGraphicsMagick-Q16.so.3` (1.3.42) refuted `|` pipe-coder RCE and `SystemCommand` shell injection.

## Cross-Component Note (Outside Function Verdicts)
- Module constant `ICON_MAXSIZE = 2048` (`qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:46`) exceeds Xorg's `MAX_BIG_REQUEST_SIZE` (`4,194,303` 4-byte units) when passed unmodified by `qubes-gui-daemon/window-icon-updater/icon-receiver:307-331` (`4,194,312` units), terminating `icon-receiver` for all qubes (previously documented as `F4` in `ref/tracker/audit/phase1/gui-daemon.md`, still unfixed in `r44`/`r43`).
