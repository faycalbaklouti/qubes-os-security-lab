# Summary: Chunk Q43-D-0093

- **Chunk:** `Q43-D-0093` | tree `r43` | class `R43D` | 530 lines across 6 files
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`PI_PROVIDER=ai-gateway`, `PI_MODEL=gemini/gemini-4-neon`, `PI_REASONING_LEVEL=xhigh`)

## Function Verdict Counts (`LEDGER.tsv`)
- **Total functions:** 10
- **clean:** 8
- **lead:** 2 (`qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:main`, `qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:<script-main>`)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`: 3 leads total)

### High confidence (1)
- **LEAD Q43-D-0093-03** | `qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:206` | Single-call `MS_BIND` ignores `MS_NODEV|MS_NOEXEC|MS_NOSUID`, `chroot(".")` runs underneath the bind mount, and `r43` lacks mount-concurrency/`MS_PRIVATE` guards (partially distinct from `ADV:41`/`S6-01`; `MS_BIND` flag drop and `chroot(".")`-under-bind-mount also persist in `r44`).

### Medium confidence (2)
- **LEAD Q43-D-0093-01** | `qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:95` | Option injection into `shuf -e` (missing `--`, allowing `-o<path>` arbitrary file write in UpdateVM `sys-firewall`/`sys-whonix`) and unquoted word-splitting/globbing of untrusted mirror URLs (new beyond tracker Patch 08/13; identical in `r44`).
- **LEAD Q43-D-0093-02** | `qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:115` | Unconstrained `curl -L "$url"` without `--`, `--proto`, or `--proto-redir` (plus missing `--urlprotocols` on DNF4 `dnf downloadurl`, missing `--` before `"$SPEC"`, and uncontained wrapper key writes at lines 39-43) permits scheme/option injection and localhost SSRF inside UpdateVM (new for `curl`/`downloadurl`/`SPEC`; identical in `r44`).

### Low confidence (0)
- None.
