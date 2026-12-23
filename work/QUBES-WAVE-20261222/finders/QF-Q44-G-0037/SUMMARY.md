# Audit Summary: Q44-G-0037

- **Chunk:** `Q44-G-0037` (`r44`, class `G`, 347 lines)
- **Files:** `qubes-core-qrexec/libqrexec/ioall.c:1-342`; `qubes-core-qrexec/libqrexec/ioall.h:1-5`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **r43 delta:** Identical to `r43` (`diff -u` exit code 0 for both files)

## Function Verdict Counts
- Total functions/blocks: `10`
- `clean`: `8` (`set_nonblock`, `set_block`, `write_all`, `read_all`, `qubes_read_all_to_malloc`, `qubes_sendmsg_all`, `qubesd_call`, `ioall.h:<header-defs>`)
- `lead`: `1` (`qubesd_call2`)
- `unreachable`: `1` (`copy_fd_all` — compiled with `-fvisibility=hidden` into `libqrexec-utils.so`, not declared in `libqrexec-utils.h`, zero callers in `qubes-core-qrexec`)
- `not-built`: `0`

## Leads Grouped by Confidence
- **High:** `0`
- **Medium:** `0`
- **Low:** `1`
  - `LEAD Q44-G-0037-01` (`qubes-core-qrexec/libqrexec/ioall.c:325`): Unconditional double `close(sock)` and `errno` clobber to `EBADF` in `qubesd_call2()` after `qubes_read_all_to_malloc()` already closes `sock` at `ioall.c:195`. Confirmed reliability bug (`bug:low`, already tracked in `ref/tracker/work/LHF-SWEEP-C-20261217-ver/proof-for-publish/qubes-core-qrexec__qubesd_call-double-close/`), not exploitable under Qubes OS defaults because all in-tree callers (`qrexec-daemon` child and `qrexec-client`) are single-threaded without FD-opening signal handlers.

## Ledger Gate
- `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0037 LEDGER.tsv`: `OK Q44-G-0037 rows=10` (exit 0)
