# Audit Summary: Q44-G-0072

- **Chunk:** `Q44-G-0072` (`r44`, class `G`, 319 lines, 6 files under `qubes-app-linux-input-proxy/qubes-rpc/`)
- **Model:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger verification:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0072 LEDGER.tsv` -> `OK Q44-G-0072 rows=15`

## Function Verdicts
- **Total functions:** 15
- **clean:** 13
- **lead:** 2
- **unreachable:** 0
- **not-built:** 0

## Leads by Confidence
- **High (0):** none
- **Medium (0):** none
- **Low (2):**
  - `Q44-G-0072-01` (`qubes-app-linux-input-proxy/qubes-rpc/input-proxy-arg:15`): Unsanitized device `PHYS`/`UNIQ` written into systemd `EnvironmentFile` `QREXEC_ARG` (opt-in `dom0 -> sys-gui-gpu` impact; duplicate of `ADV:32-MEDIUM`, unmerged in `r43`/`r44`).
  - `Q44-G-0072-02` (`qubes-app-linux-input-proxy/qubes-rpc/qubes-input-sender:15`): Unvalidated `SERVICE_RPC` splits `DEFAULT:QUBESRPC` framing in opt-in `dom0 -> sys-gui-gpu` mode, and unquoted `EVENT_FILE` reaches `qrexec-client -l` shell command (duplicate of `ADV:32-MEDIUM`, unmerged in `r43`/`r44`).

## Clean Surface Notes
- `qubes.InputKeyboard`, `qubes.InputMouse`, and `qubes.InputTablet` invoke `/usr/bin/input-proxy-receiver` by absolute path with hardcoded flags and zero argument/env expansion.
- `qubes-input-trigger` (10 functions) has no cross-boundary injection or privilege escalation; non-root `sudo` is constrained by `qubes-input-trigger.sudoers` to `event[0-9].service`, and `systemctl is-active --quiet service <unit>` (line 139) was verified benign. Local reliability quirks (exact `TAGS` match, unguarded `S_ISCHR == 0`, missing `sys.exit(1)` on missing `--action`) are recorded in `CHECKLIST.md`.
