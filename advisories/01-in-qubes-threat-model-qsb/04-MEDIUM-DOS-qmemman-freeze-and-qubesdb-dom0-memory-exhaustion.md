# Dom0 Denial of Service: Any Compromised Qube Can Freeze `qmemman` or Exhaust `qubesdb-daemon` Memory

- **Severity:** MEDIUM — **DoS-Only** *(Borderline under Qubes XSA policy, which notes it generally does not classify pure DoS as a confidentiality/integrity QSB; kept visible because any unprivileged qube in a default Qubes OS 4.3 installation triggers it with zero user interaction.)*
- **Affected packages (verified live on Qubes OS 4.3.2 + `security-testing`):** `qubes-core-dom0-4.3.53-1.fc41.noarch` and `qubes-db-dom0-4.3.3-1.fc41.x86_64`
- **Adversarial verification:** `qmemman` freeze confirmed by `anthropic/claude-fable-5-2`; unbounded `qubesdb-daemon` dom0 memory growth newly discovered and verified by `google/gemini-4-carbon`.
- **Live `dom0` trace & replay:** [`.txt`](../../traces/04-qmemman-310-digit-dom0-freeze.txt) · [`.cast`](../../traces/04-qmemman-310-digit-dom0-freeze.cast)
- **Verified patch (`qmemman`):** [`patches/qubes-core-admin.patch`](../../patches/qubes-core-admin.patch)

## What Goes Wrong in Plain English
1. **Freezing Qubes's memory manager (`qubes/qmemman/algo.py:42-56`):** Every qube with dynamic memory balancing owns its XenStore `memory/meminfo` key. `sanitize_and_parse_meminfo()` checks `.isdigit()` with no length limit. Writing 310 digits makes `dom.mem_used * CACHE_FACTOR` raise `OverflowError: int too large to convert to float` on every memory balance cycle, blocking Qubes from rebalancing memory or starting new qubes until the offending qube is shut down.
2. **Unbounded `dom0` memory growth in `qubesdb-daemon` (`daemon/db-cmds.c:734-737` -> `db-core.c:92-161`):** Discovered during Gemini 4 Carbon's deep C audit — untrusted guests can send `QDB_CMD_WRITE` messages over vchan to create unlimited 63-byte keys with 3,071-byte values in their `dom0` `qubesdb-daemon` process with no cap on total entry count or heap bytes, allowing a compromised qube to grow `dom0` memory until `dom0` runs out of RAM.

## Immediate Protection & Fix
- `qubes-core-admin.patch` caps `sanitize_and_parse_meminfo()` at 16 ASCII digits (verified 7/7 pytest pass + mutation proof).
- For immediate mitigation before patching, set `qvm-prefs <untrusted-vm> maxmem 0` on high-risk qubes. See [`advisories/WORKAROUNDS.md`](../WORKAROUNDS.md).
