# Chunk Q44-G-0164 Audit Summary

- **Chunk**: `Q44-G-0164` (`r44`, class `G`, 416 lines across 4 files in `qubes-app-linux-split-gpg`)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (`PI_REASONING_LEVEL=xhigh`)

## Function Verdict Counts (`LEDGER.tsv`)
- Total functions: 7
- `clean`: 5
- `lead`: 2 (`qubes-app-linux-split-gpg/qubes.Gpg.service:<script-main>`, `qubes-app-linux-split-gpg/qubes.GpgImportKey.service:<script-main>`)
- `unreachable`: 0
- `not-built`: 0

## Leads Grouped by Confidence (`FINDINGS.md`, 3 total)
- **High (2)**:
  - `LEAD Q44-G-0164-01` (`qubes-app-linux-split-gpg/qubes.Gpg.service:32`): Parked pre-authorized `qubes.Gpg` connections bypass the `QUBES_GPG_AUTOACCEPT` timeout and defer private-key use past notification expiry (`guest -> VaultVM`, new).
  - `LEAD Q44-G-0164-02` (`qubes-app-linux-split-gpg/qubes.Gpg.service:32`): Off-by-one `-lt` timestamp check and non-monotonic wall clock bypass `QUBES_GPG_AUTOACCEPT=0` within the same second and extend auto-accept on backward clock steps (`guest -> VaultVM`, new).
- **Medium (1)**:
  - `LEAD Q44-G-0164-03` (`qubes-app-linux-split-gpg/qubes.GpgImportKey.service:2`): Unhardened `gpg2 --no-tty --import` misses `--batch`, `--disable-dirmngr`, and `--photo-viewer=/bin/true` (present in `src/gpg-server.c:72-78`), allowing VaultVM-bordered `pinentry` UI spoofing via encrypted secret keys and silent secret-key injection into VaultVM (`guest -> VaultVM`, new incomplete QSB-084 sibling hardening).
- **Low (0)**:
  - None.

## Non-Cross-Boundary / Minor Notes Recorded in `CHECKLIST.md`
- `gpg-client-wrapper:320-321`: `--enable-special-filenames` rewrites `-&*` to `/proc/self/fd/${1#-&}` without checking `^[0-9]+$`.
- `gpg-client-wrapper:244-277`: `--default-key` and `--export-options` omitted from the two-argument `shift 2` list (`--command-fd` duplicated at line 248); `--trusted-key` forwarded at line 275 (backend bug already tracked in `QubesOS/qubes-issues#11398` / PR `#125`).
- `gpg-client-wrapper:44-48` & `gpg-import-key:29,31`: `--import` does not strip trailing options before invoking `qubes-gpg-import-key` and executes before sourcing `/etc/profile.d/qubes-gpg.sh`; `gpg-import-key` leaves `$QUBES_GPG_DOMAIN` unquoted and omits `--` before `"$@"` for `/bin/cat`.
- `qubes.Gpg.service:33`: `QREXEC_SERVICE_ARGUMENT` leaks into `/etc/qubes-rpc/qubes.WaitForSession` when invoked as `qubes.Gpg+<arg>` (fails closed at `zenity || exit 1`).
