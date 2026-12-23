# Summary: Q44-G-0165

- **Chunk:** `Q44-G-0165` (`r44`, class `G`, `qubes-app-linux-split-gpg` v2.0.89: `src/gpg-client.c:1-123`, `src/gpg-common.c:1-567`, 690 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`thinking=xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0165 LEDGER.tsv` -> `OK Q44-G-0165 rows=11` (exit 0)

## Function Counts
- Total functions: `11`
- `clean`: `10`
- `lead`: `1` (`parse_options`, covering 2 distinct leads in `FINDINGS.md`)
- `unreachable`: `0`
- `not-built`: `0`

## Leads by Confidence

### High (`2`)
- `Q44-G-0165-01` (`qubes-app-linux-split-gpg/src/gpg-common.c:366`, `gpg-common.h:209`): `--trusted-key` is allowed by `parse_options`, enabling an authorized client AppVM to permanently mark a VaultVM keyring key as ultimately trusted in `trustdb.gpg` for all clients (already reported in `ADV:07`, `qubes-issues#11398`, and open PR `QubesOS/qubes-app-linux-split-gpg#125`; unfixed in `r44`).
- `Q44-G-0165-02` (`qubes-app-linux-split-gpg/src/gpg-common.c:404`, `gpg-common.h:208`): `--trust-model` is allowed without value validation in `parse_options`, enabling an authorized client AppVM to permanently rewrite the trust model in VaultVM's `trustdb.gpg` (`classic`/`pgp`) or create and populate `~/.gnupg/tofu.db` (`tofu`/`tofu+pgp`) (noted in tracker `ADV:07`, not covered by open PR `#125`; unfixed in `r44`).

### Medium (`0`)
- None.

### Low (`0`)
- None.

## Minor Non-Security Notes
- `gpg-common.c:209-214` (`validate_utf8_char`): `case 0xF4` omits `total_size = 4`, fail-closed rejecting valid U+100000..U+10FFFF arguments (identical sibling in `qubes-gui-daemon/gui-daemon/xside.c:3430`).
- `gpg-client.c:53-54` (`main`): if fd `0` is closed before launch, `open()` returns `0` and `dup2(0, 0)` + `close(0)` closes stdin (intra-VM only).
- `gpg-common.c:517-520` (`prepare_pipes_and_run`): parent leaves up to 4 `/dev/null` placeholder FDs from `dup_over_fd` open until the short-lived request process exits.
