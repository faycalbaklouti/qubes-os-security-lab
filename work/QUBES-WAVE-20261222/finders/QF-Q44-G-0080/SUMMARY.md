# Audit Summary: Q44-G-0080

- **Chunk:** `Q44-G-0080` (`r44`, class `G`, 684 lines)
- **Files:**
  - `qubes-vmm-xen-stubdom-linux/helpers/add-fd.c:1-92`
  - `qubes-vmm-xen-stubdom-linux/helpers/qusb.sh:1-9`
  - `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:1-583`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **r43 parity:** All three files are byte-for-byte identical between `r43` and `r44`.

## Function Verdict Counts (`LEDGER.tsv`)
- **Total functions:** 13
- **clean:** 9 (`add-fd.c:usage`, `add-fd.c:main`, `qusb.sh:<script-main>`, `vchan-socket-proxy.c:usage`, `vchan_wr`, `set_nonblocking`, `connect_socket`, `listen_socket`, `connect_vchan`)
- **lead:** 4 (`vchan-socket-proxy.c:socket_wr`, `discard_buffers`, `data_loop`, `main`)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`: 4 leads)

### High Confidence (0)
- None.

### Medium Confidence (2)
- **`LEAD Q44-G-0080-01`** (`vchan-socket-proxy.c:345`, `data_loop`/`vchan_wr`) — `EAGAIN` from `read()` decrements `insiz` to `-1`, triggering an unbounded `%.*s` over-read under `--verbose` (enabled in `rootfs/init:212`), `(size_t)-1` `libxenvchan_write()`, `inbuf[-1]` underflow, and `~SIZE_MAX` `memmove()`. Previously tracked internally in `ADV:31-MEDIUM` (Bug 3, unsent, unfixed in `r43`/`r44`), but the stubdom seccomp-sandboxed QEMU -> unsandboxed `vchan-socket-proxy` boundary and potential `AF_UNIX` `MSG_OOB` trigger on Linux 6.18.62 were not previously evaluated.
- **`LEAD Q44-G-0080-04`** (`vchan-socket-proxy.c:286`, `discard_buffers`) — **New.** Unbounded `while (libxenvchan_data_ready(ctrl))` drain loop on disconnect allows an untrusted vchan server (a compromised stubdomain attacking the identical upstream Xen dom0 client-mode binary) to hold `srv_live == 0` while advancing `right.prod` in the shared ring, pinning the root-owned dom0 proxy at 100% CPU indefinitely.

### Low Confidence (2)
- **`LEAD Q44-G-0080-02`** (`vchan-socket-proxy.c:377`, `data_loop`/`main`) — Bidirectional `--reconnect-marker` parsing in client mode, stale `insiz`/`outsiz` carried across reconnects/sessions, FD double-close (previously in `ADV:31-MEDIUM` Bug 3, unsent, unfixed in `r43`/`r44`), plus a **new** server-mode double-reconnect session merge at line `380` when `just_connected && outsiz > 0`.
- **`LEAD Q44-G-0080-03`** (`vchan-socket-proxy.c:332`, `data_loop`/`socket_wr`/`main`) — **New.** 100%-CPU busy-spin on `O_NONBLOCK` `EAGAIN` during disconnect flush (`332-333`), unconditional `libxenvchan_wait()` hang after `insiz` drains on socket EOF (`353-356`), and fatal `SIGPIPE`/`EPIPE` handling (`126-128`), alongside uninitialized `ctrl->blocking` (`qubes-vmm-xen#224`).
