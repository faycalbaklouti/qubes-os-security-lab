# Audit Summary: Q44-G-0027

- **Chunk**: `Q44-G-0027` (`r44`, class `G`, `qubes-core-qrexec/daemon/qrexec-client.c:1-435`, 435 lines)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **r43 delta**: `qrexec-client.c` is byte-for-byte identical between `r44` and `r43` (note: downstream helper `qrexec-daemon-common.c:handshake_and_go` differs in `r44` by dereferencing `cmd->cmdline` on failed local exec).

## Function Verdict Counts
- Total functions: **7**
- `clean`: **6** (`xstrdup`, `set_remote_domain`, `do_exec`, `usage`, `parse_int`, `parse_connect`)
- `lead`: **1** (`main`)
- `unreachable`: **0**
- `not-built`: **0**

## Leads Grouped by Confidence
### High (1)
- **`LEAD Q44-G-0027-01`** (`qubes-core-qrexec/daemon/qrexec-client.c:254`): In `main()`, `getopt_long`'s `default:` branch falls through from `case 'h':` to `usage(argv[0], 0)`, exiting `0` (success) and printing usage to `stdout` on any unrecognized option. Because `qubes-core-admin/qubes/vm/qubesvm.py:2318,2368` invokes `qrexec-client` without `--` and `core_features.py:155-165` accepts guest-requested `boot-mode.default-user.<mode>` values starting with `-` from TemplateVMs/StandaloneVMs, a leading-dash default user turns dom0 qrexec calls (that omit explicit `user=`) into silent exit-0 no-ops with usage text returned as stdout. Present in both `r44` and `r43`. (Low security impact / hardening bug; does not permit dom0 command execution via `-l` or VM kill via `-k`.)

### Medium (0)
- None.

### Low (0)
- None.

## Secondary Non-Cross-Boundary Observations (in `FINDINGS.md`)
- `qrexec-client.c:383-393, 423`: dom0->VM `-l` error path passes `cmd = NULL` with non-zero `prepare_ret` into `handshake_and_go()` (`qrexec-daemon-common.c:579`, `r44` only), causing a NULL-pointer dereference (`cmd->cmdline`).
- `qrexec-client.c:231`: unchecked `strdup(optarg)` for `--socket-dir`.
- `qrexec-client.c:360-365, 425-428`: `-k` ignored on VM->VM `-c` path (deprecated `qrexec-policy-exec` 5-arg flow).
- `qrexec-client.c:107` vs `:175`: usage text documents 5s default timeout while code defaults to 10s.
