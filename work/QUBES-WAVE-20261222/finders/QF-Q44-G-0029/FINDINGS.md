No leads

All bug-class sweeps (`a`-`i`) for `qubes-core-qrexec/daemon/qrexec-daemon-common.h:1-156` came back clean:

- **a. C memory & integer safety:** Header contains only declarations (12 prototypes, 2 `extern`s, 1 stack-local struct) with no executable code or macros; all signatures match `qrexec-daemon-common.c` under `-Werror -Wstrict-prototypes`, `int cmdline_size` is caller-bounded to `MAX_QREXEC_CMD_LEN` (65535), and `struct handshake_params` is never serialized across domains.
- **b. Shared memory & double-fetch:** No wire protocol structs, shared-memory ring structures, or grant operations are defined here.
- **c. Path, filename & filesystem safety:** No filesystem operations; `socket_dir` is dom0-local CLI state.
- **d. Protocol framing & escaping:** No framing, parsing, or escaping definitions.
- **e. Command & option injection:** Declarations only; no process/command execution or environment handling.
- **f. Policy, authorization & state machine:** No policy logic; `struct handshake_params` union fields (`prepare_ret` / `data_protocol_version`) are used in non-overlapping phases by both callers. (The stale doc comment at lines 84-86 describes `qrexec-daemon-common.c` behavior, which is audited separately in `Q44-G-0028`.)
- **g. Network & firewall:** No networking or firewall code.
- **h. Error paths & resource exhaustion:** Every function prototype carries `__attribute__((warn_unused_result))`; no allocation or FD-lifecycle logic exists in the header.
- **i. Historical QSB & duplicate check:** `r44` and `r43` are byte-identical; historical qrexec QSBs and tracked `qrexec-daemon-common.c` findings (`QREXEC-02`) do not affect this header.
