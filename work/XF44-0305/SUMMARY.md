# Summary — XF44-0305 (`X44-0305`)

- **Chunk:** `X44-0305`
- **Tree:** `r44` (`xen/drivers/char/serial.c:1-547`, 547 lines)
- **Setup class:** `D0`
- **Final class:** `D0` (`0` class changes; no function moved to `G`)

## Counts

| Metric | Count |
|---|---:|
| Functions reviewed | 23 |
| `clean` | 1 (`serial_puts`) |
| `lead` | 0 |
| `unreachable` | 22 |
| `not-built` | 0 |
| Class changes | 0 |

## Reachability & Audit Notes

- Under Qubes OS defaults (`console=none`, no `com1=`/`com2=`/`dbgp=`, `CONFIG_XSM` off, `CONFIG_VERBOSE_DEBUG` off, `CONFIG_EARLY_PRINTK` off), `sercon_handle` stays `-1` and no UART driver registers in `com[]`.
- `serial_puts` is entered via `console_serial_puts` (`xen/drivers/char/console.c:529`) on guest-triggered rate-limited `printk`/`guest_printk`, but returns immediately at `if ( handle == -1 ) return;` (`serial.c:203-204`) before touching `s`, `nr`, or `com[]`; per xenwave rules it remains `D0` and is recorded `clean` in `LEDGER.tsv`.
- The other 22 functions are `unreachable` from untrusted guests under Qubes defaults (9 `__init` boot-only, 12 runtime dom0/hardware/fatal-crash only, and 1 ARM-only `serial_vuart_info` with zero x86 callers).
- Full bug-class pass (a-l) across all 547 lines found 0 security leads and 0 dom0 memory-safety `code-note` leads.
- `ledger_check.py X44-0305 LEDGER.tsv`: `OK X44-0305 rows=23`.

## Model Record (from session transcript)

- **Source review, reachability check, ledger, and documentation:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant messages in session `01a29760-8e1d-79ee-9a55-37af5702b4df`, no refusal fallbacks).
