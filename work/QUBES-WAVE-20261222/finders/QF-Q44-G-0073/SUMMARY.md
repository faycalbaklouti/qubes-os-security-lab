# Audit Summary - Chunk Q44-G-0073

- **Chunk:** `Q44-G-0073` (`tree: r44`, `class: G`, `priority: G06 input-proxy`)
- **Files audited (649 lines):**
  - `qubes-app-linux-input-proxy/src/common.c:1-27`
  - `qubes-app-linux-input-proxy/src/common.h:1-2`
  - `qubes-app-linux-input-proxy/src/input-proxy-receiver.c:1-620`
- **Model run:** `ai-gateway / gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Verdict Counts

| Category | Count |
|---|---|
| Total functions | 15 |
| `clean` | 15 |
| `lead` | 0 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

## Non-Security / Local Observations (Already Tracked)

No cross-boundary security defects were found under Qubes OS defaults. Non-security dom0-local and defense-in-depth bugs noted in `CHECKLIST.md` and `FINDINGS.md` (all previously catalogued in `ref/tracker` under `ADV:32` and existing tracker patches):
- `input-proxy-receiver.c:545,618`: non-default CLI `-n`/`--name` assigns `optarg` and later calls `free(opt.name)` (dom0-local invalid free; default qrexec RPC services do not pass `--name`).
- `input-proxy-receiver.c:486,578`: `parse_options` `memset(opt, 0, sizeof(*opt))` zeroes `opt.log_level = 1` set in `main`.
- `input-proxy-receiver.c:492`: `getopt_long` short-option string `"mktn:v:p:qv"` lists `v:` before `v` and includes unhandled `p:`.
- `input-proxy-receiver.c:497,509,510,516`: `memset(..., 0xff, ...)` sets unused trailing bits `16..63` in `relbit`/`ledbit` (harmlessly dropped by Linux kernel `REL_MAX`/`LED_MAX` checks).
- `input-proxy-receiver.c:250,616`: benign single-threaded double-close of uinput `fd` if `send_bits()` fails in `register_device()`.
- `input-proxy-receiver.c:142,255`: unchecked `calloc(1, 128)` and `strdup("Forwarded input device")` (OOM-only).
- `input-proxy-receiver.c:206`: 2 bytes of uninitialized padding in `struct uinput_abs_setup` passed only into dom0 kernel via `UI_ABS_SETUP` (no cross-domain disclosure).
- `common.c:16` vs `common.h:1`: `const` qualifier mismatch on `write_all` (`common.c` does not include `common.h`), plus no `EINTR` retry.
